import csv
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_pilot_training_profile_inputs import check_profile_inputs
from export_pilot_fit_observations import fit_observations, write_observations
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


class ProfileInputTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.bundle = root / "panel"
        self.directory = root / "profile"
        (self.bundle / "demography").mkdir(parents=True)
        self.directory.mkdir()

        weekly = write_bundle(self.bundle, staged_rows())
        self.weather = root / "weather_daily.csv"
        self.weather.write_text("fixture weather\n", encoding="utf-8")
        self.daily = {}
        for location in ("JP-01", "JP-47", "hhs1", "hhs5"):
            daily = self.bundle / "demography" / f"{location}.csv"
            daily.write_text(f"{location} fixture demography\n", encoding="utf-8")
            self.daily[location] = self.digest(daily)
        self.inventory = {
            "unresolved": {"climate": {
                "weekly_panel_sha256": self.digest(weekly),
                "sha256": {"weather_daily.csv": self.digest(self.weather)},
            }},
            "pilot_demography": {"sha256": self.daily},
        }
        self.observation_path = self.directory / "training-observations.csv"
        self.keys_path = self.directory / "training-keys.csv"
        self.observation_rows = self.write_fold("none")

    def write_fold(self, target):
        observations = fit_observations(self.bundle, target, "training", screen="baseline")
        self.write_observation_rows(observations)
        with self.keys_path.open("w", newline="", encoding="utf-8") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(CSV_FIELDS)
            writer.writerows((target, *(row[field] for field in INTERVAL_FIELDS)) for row in observations)
        return observations

    @staticmethod
    def digest(path):
        return sha256(path.read_bytes()).hexdigest()

    def write_observation_rows(self, rows):
        with self.observation_path.open("w", newline="", encoding="utf-8") as stream:
            write_observations(stream, rows)

    def write_run(self, demography=None, *, target="none"):
        climate = self.inventory["unresolved"]["climate"]
        settings = {
            "commit": "fixture", "target": target, "screen": "baseline",
            "training_only": True, "synthetic": False,
            "weekly_sha256": climate["weekly_panel_sha256"],
            "weather_sha256": climate["sha256"]["weather_daily.csv"],
        }
        tables = {
            "demography_sha256": self.daily if demography is None else demography,
            "output_sha256": {p.name: self.digest(p) for p in (self.keys_path, self.observation_path)},
        }
        run = self.directory / "run.toml"
        content = [f"{key} = {json.dumps(value)}\n" for key, value in settings.items()]
        for table, values in tables.items():
            content.append(f"\n[{table}]\n")
            content.extend(f"{json.dumps(key)} = {json.dumps(value)}\n" for key, value in values.items())
        run.write_text("".join(content), encoding="utf-8")
        return self.digest(run)

    def check(self, run_sha, *, target="none"):
        return check_profile_inputs(self.bundle, self.weather, self.directory, run_sha, self.inventory, target=target)

    def test_reconciles_the_screened_training_observations_and_input_hashes(self):
        run_sha = self.write_run()
        result = self.check(run_sha)
        self.assertEqual(result["run_sha256"], run_sha)
        self.assertEqual(result["weather_sha256"], self.digest(self.weather))
        self.assertEqual(result["demography_sha256"], self.daily)
        self.assertEqual(result["training_observations_sha256"], self.digest(self.observation_path))
        self.assertEqual(result["training_observations_by_location"], {
            "JP-01": 207, "JP-47": 207, "hhs1": 208, "hhs5": 208,
        })
        self.assertEqual(result["training_key_receipt"]["training_weeks_by_target"], {"none": 830})

    def test_verifies_only_the_explicitly_requested_retained_fold(self):
        observations = self.write_fold("JP-01")
        retained = {location: pin for location, pin in self.daily.items() if location != "JP-01"}
        run_sha = self.write_run(retained, target="JP-01")
        (self.bundle / "demography" / "JP-01.csv").unlink()
        receipt = self.check(run_sha, target="JP-01")
        self.assertEqual(receipt["training_key_receipt"]["training_weeks_by_target"], {"JP-01": 623})
        self.assertEqual(receipt["demography_sha256"], retained)
        with self.assertRaisesRegex(ValueError, "expected a measured training profile for target none"):
            self.check(run_sha)
        with self.assertRaisesRegex(ValueError, "flat release pins"):
            self.check(self.write_run(target="JP-01"), target="JP-01")

        held = next(row for row in self.observation_rows if row["location_id"] == "JP-01")
        self.write_observation_rows([held, *observations])
        with self.assertRaisesRegex(ValueError, "rows do not match the pinned training export"):
            self.check(self.write_run(retained, target="JP-01"), target="JP-01")

    def test_rejects_rebound_observation_changes_with_identical_training_keys(self):
        for field in ("count", "denominator", "denominator_kind", "first_model_day", "last_model_day"):
            with self.subTest(field=field):
                changed = [{**self.observation_rows[0], field: "1"}, *self.observation_rows[1:]]
                self.write_observation_rows(changed)
                with self.assertRaisesRegex(ValueError, "rows do not match the pinned training export"):
                    self.check(self.write_run())

    def test_rejects_rebound_demography_substitution_and_missing_location(self):
        daily = self.bundle / "demography" / "hhs5.csv"
        daily.write_text("alternative demography\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "flat release pins"):
            self.check(self.write_run({**self.daily, "hhs5": self.digest(daily)}))
        with self.assertRaisesRegex(ValueError, "flat release pins"):
            self.check(self.write_run({k: v for k, v in self.daily.items() if k != "hhs5"}))
        with self.assertRaisesRegex(ValueError, "demography/hhs5.csv: SHA-256 mismatch"):
            self.check(self.write_run())

    def test_rejects_weather_and_training_member_substitutions(self):
        run_sha = self.write_run()
        with self.assertRaisesRegex(ValueError, "run.toml: SHA-256 mismatch"):
            self.check("0" * 64)
        before = self.weather.read_bytes()
        self.weather.write_bytes(before + b"changed")
        with self.assertRaisesRegex(ValueError, "weather_daily.csv: SHA-256 mismatch"):
            self.check(run_sha)
        self.weather.write_bytes(before)
        self.observation_path.write_bytes(self.observation_path.read_bytes() + b"changed")
        with self.assertRaisesRegex(ValueError, "training-observations.csv: SHA-256 mismatch"):
            self.check(run_sha)
