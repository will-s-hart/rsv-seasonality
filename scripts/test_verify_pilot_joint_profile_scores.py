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
from verify_pilot_japan_profile_scores import REPORT_FIELDS
from verify_pilot_joint_profile_scores import verify_joint_profile_scores
from verify_pilot_pcr_profile_scores import SCORE_FIELDS
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


class JointProfileScoreTests(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.directory = Path(scratch.name)
        self.bundle = self.directory / "panel"
        self.bundle.mkdir()
        self.weekly_pin = self.digest(write_bundle(self.bundle, staged_rows()))

    @staticmethod
    def digest(path):
        return sha256(path.read_bytes()).hexdigest()

    def write_csv(self, name, header, rows):
        with (self.directory / name).open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(header)
            writer.writerows(rows)

    def write_fit(self, prefix, law, target, observations, bad_report_field=None):
        reports, weekly = [], []
        for row in observations:
            key = (target, *(row[field] for field in INTERVAL_FIELDS))
            denominator, count = int(row["denominator"]), int(row["count"])
            if row["denominator_kind"] == "paediatric_sentinel_sites":
                mean = 6
                mass = math.comb(count + 2, count) * (1 / 3) ** 3 * (2 / 3) ** count
            else:
                mean = denominator
                if law == "binomial":
                    mass = math.comb(denominator, count) * (1 / 2) ** denominator
                else:
                    # Beta-binomial with shapes (1, 1) is uniform on 0 through n.
                    mass = 1 / (denominator + 1)
                weekly.append([*key, denominator, count, 0.5, math.log(mass)])
            reports.append([*key, denominator, count, mean, math.log(mass)])

        exact = math.fsum(row[-1] for row in reports)
        if bad_report_field is not None:
            first_pcr = next(row for row in reports if row[1] == "hhs1")
            first_pcr[REPORT_FIELDS.index(bad_report_field)] += 1
        self.write_csv(f"{prefix}-weekly.csv", SCORE_FIELDS, weekly)
        self.write_csv(f"{prefix}-reports.csv", REPORT_FIELDS, reports)
        return exact

    def write_run(self, *, bad_report_field=None, total_shift=0, background="reported_tests",
                  target="none", paths=("weak", "country")):
        observations = fit_observations(self.bundle, target, "training", screen="baseline")
        keys = [(target, *(row[field] for field in INTERVAL_FIELDS)) for row in observations]
        self.write_csv("training-keys.csv", CSV_FIELDS, keys)
        profiles = []
        for path in paths:
            for law in LAWS:
                reference = path == "weak" and law == "binomial"
                total = self.write_fit(
                    f"{path}-1-{law}", law, target, observations, bad_report_field if reference else None,
                )
                profiles.append((path, 1, law, 0, 0, total + (total_shift if reference else 0),
                                 "Inf" if law == "binomial" else 2, "false" if reference else "true", 0.001))
        self.write_csv("profiles.csv", PROFILE_FIELDS, profiles)
        settings = {
            "commit": "fixture", "screen": "baseline", "target": target, "lag_days": 0,
            "pcr_background": background, "history_max": 0.02, "synthetic": False,
            "tracked_changes": False, "weekly_sha256": self.weekly_pin, "weather_sha256": "0" * 64,
            "training_only": True, "japan_nb2_shape": 3,
        }
        run = self.directory / "run.toml"
        with run.open("w", encoding="utf-8") as stream:
            for name, value in settings.items():
                stream.write(f"{name} = {json.dumps(value)}\n")
            stream.write("\n[output_sha256]\n")
            for path in sorted(self.directory.glob("*.csv")):
                stream.write(f'{json.dumps(path.name)} = "{self.digest(path)}"\n')
        return self.digest(run)

    def verify(self, run_sha, **settings):
        return verify_joint_profile_scores(self.bundle, self.directory, run_sha, self.weekly_pin, **settings)

    def test_reconciles_both_laws_and_preserves_the_flag(self):
        receipt = self.verify(self.write_run())
        fit = receipt["selected_pairs"][0]["fits"]["binomial"]
        self.assertEqual(set(fit["scores_by_location"]), {"JP-01", "JP-47", "hhs1", "hhs5"})
        self.assertLess(fit["absolute_total_error"], 1e-10)
        self.assertFalse(fit["converged"])
        self.assertEqual(fit["gradient_maximum"], 0.001)

    def test_reconciles_the_direct_profile_when_hokkaido_is_excluded(self):
        paths = ("country",)
        run_sha = self.write_run(target="JP-01", paths=paths)
        receipt = self.verify(run_sha, target="JP-01", paths=paths)
        self.assertEqual(receipt["target"], "JP-01")
        self.assertEqual([pair["path"] for pair in receipt["selected_pairs"]], ["country"])
        fit = receipt["selected_pairs"][0]["fits"]["binomial"]
        self.assertEqual(set(fit["scores_by_location"]), {"JP-47", "hhs1", "hhs5"})
        self.assertLess(fit["absolute_total_error"], 1e-10)
        with self.assertRaisesRegex(ValueError, "expected target none"):
            self.verify(run_sha, paths=paths)
        with self.assertRaisesRegex(ValueError, "expected one weak reference"):
            self.verify(run_sha, target="JP-01")

    def test_rejects_a_rebound_profile_total(self):
        with self.assertRaisesRegex(ValueError, "joint log score disagrees"):
            self.verify(self.write_run(total_shift=0.5))

    def test_rejects_rebound_pcr_report_fields(self):
        for field, error in (("count", "PCR projection disagree"), ("log_mass", "PCR projection disagree"),
                             ("expected_reports", "probability disagrees")):
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, error):
                self.verify(self.write_run(bad_report_field=field))

    def test_rejects_another_background_convention(self):
        with self.assertRaisesRegex(ValueError, "expected the reported-test background"):
            self.verify(self.write_run(background="seasonal"))
