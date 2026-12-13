import csv
from hashlib import sha256
import json
import math
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_pilot_profile_score_provenance import LAWS, PROFILE_FIELDS
from export_pilot_fit_observations import fit_observations
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_japan_profile_scores import REPORT_FIELDS, verify_japan_profile_scores
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


class JapanProfileScoreTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.bundle = self.directory / "panel"
        self.bundle.mkdir()
        rows = staged_rows()
        next(row for row in rows if row["location_id"] == "JP-01" and row["strict_period"] == "train")["count"] = "4"
        self.weekly_pin = self.digest(write_bundle(self.bundle, rows))
        observations = fit_observations(self.bundle, "none", "training", screen="baseline")
        keys = [("none", *(row[field] for field in INTERVAL_FIELDS)) for row in observations]
        self.write_csv("training-keys.csv", CSV_FIELDS, keys)

        profiles = []
        self.report_rows = []
        for key, row in zip(keys, observations):
            count = int(row["count"])
            score = math.log(math.comb(count + 14, count) * (15 / 22) ** 15 * (7 / 22) ** count)
            self.report_rows.append([*key, row["denominator"], row["count"], 7, score])
        self.member = "weak-1-binomial-reports.csv"
        for path in ("weak", "country"):
            for law in LAWS:
                profiles.append((path, 1, law, 0.0, 0.0, -5, "Inf" if law == "binomial" else 90, "true", 0))
                self.write_csv(f"{path}-1-{law}-reports.csv", REPORT_FIELDS, self.report_rows)
        self.write_csv("profiles.csv", PROFILE_FIELDS, profiles)

    @staticmethod
    def digest(path):
        return sha256(path.read_bytes()).hexdigest()

    def write_csv(self, name, header, rows):
        with (self.directory / name).open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(header)
            writer.writerows(rows)

    def write_run(self, shape=15):
        run = self.directory / "run.toml"
        settings = {
            "commit": "fixture", "target": "none", "screen": "baseline", "training_only": True,
            "synthetic": False, "weekly_sha256": self.weekly_pin, "japan_nb2_shape": shape,
        }
        with run.open("w", encoding="utf-8") as stream:
            for name, value in settings.items():
                stream.write(f"{name} = {json.dumps(value)}\n")
            stream.write("\n[output_sha256]\n")
            for path in sorted(self.directory.glob("*.csv")):
                stream.write(f'{json.dumps(path.name)} = "{self.digest(path)}"\n')
        return self.digest(run)

    def verify(self, run_sha, weekly_pin=None):
        expected_weekly = self.weekly_pin if weekly_pin is None else weekly_pin
        return verify_japan_profile_scores(self.bundle, self.directory, run_sha, expected_weekly)

    def test_reconciles_both_selected_pairs_for_the_same_japan_law(self):
        result = self.verify(self.write_run())
        self.assertEqual(result["japan_nb2_shape"], 15)
        self.assertEqual(result["japan_exposure_by_location"], {
            "JP-01": {"weeks": 207, "sentinel_site_weeks": 10350},
            "JP-47": {"weeks": 207, "sentinel_site_weeks": 10350},
        })
        self.assertEqual(len(result["selected_pairs"]), 2)
        pair = result["selected_pairs"][0]
        self.assertEqual(pair["beta_binomial_fit_minus_binomial_fit"], {"JP-01": 0, "JP-47": 0})
        expected = math.fsum(row[-1] for row in self.report_rows if row[1] == "JP-01")
        self.assertAlmostEqual(pair["fits"]["binomial"]["japan_scores_by_location"]["JP-01"], expected)
        self.assertLess(pair["fits"]["binomial"]["maximum_absolute_log_mass_error"], 1e-11)

    def test_rejects_rebound_counts_exposure_dates_and_scores(self):
        for field, value, error in (
            ("count", 5, "count or site denominator"),
            ("denominator", 51, "count or site denominator"),
            ("week_start", "2013-01-08", "unexpected training interval"),
            ("log_mass", -200, "disagrees with the NB2 value"),
        ):
            with self.subTest(field=field):
                row = self.report_rows[0].copy()
                row[REPORT_FIELDS.index(field)] = value
                self.write_csv(self.member, REPORT_FIELDS, [row, *self.report_rows[1:]])
                with self.assertRaisesRegex(ValueError, error):
                    self.verify(self.write_run())

    def test_rejects_invalid_run_or_rebound_shape(self):
        run_sha = self.write_run()
        with self.assertRaisesRegex(ValueError, "run.toml: SHA-256 mismatch"):
            self.verify("0" * 64)
        with self.assertRaisesRegex(ValueError, "weekly SHA-256 does not match the release pin"):
            self.verify(run_sha, "0" * 64)
        with self.assertRaisesRegex(ValueError, "finite and positive"):
            self.verify(self.write_run(shape=0))
        with self.assertRaisesRegex(ValueError, "disagrees with the NB2 value"):
            self.verify(self.write_run(shape=16))
