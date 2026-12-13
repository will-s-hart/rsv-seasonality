import csv
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from demographic_sources import file_digest
from export_pilot_fit_observations import fit_observations, write_observations
from export_pilot_target_exposure import exposure_csv, exposure_record
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_prediction_exposure import verify_prediction_exposure
from verify_pilot_predictor_inputs import verify_predictor_inputs


class PredictorInputTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.bundle = Path(directory.name)
        self.rows = staged_rows()
        self.target = "hhs5"
        weekly = write_bundle(self.bundle, self.rows)
        self.exposures = {}
        for target in (self.target, "hhs1"):
            path = self.bundle / f"{target}-exposure.csv"
            path.write_bytes(exposure_csv(self.bundle, target))
            self.exposures[target] = path
        self.inventory = {
            "unresolved": {"climate": {"weekly_panel_sha256": file_digest(weekly)}},
            "pilot_prediction_exposure": {"sha256": {
                target: file_digest(path) for target, path in self.exposures.items()
            }},
        }
        self.screens = {"training": "min_100_tests", "tuning": "baseline"}
        self.paths = {purpose: self.bundle / f"{purpose}.csv" for purpose in self.screens}
        self.exports = {
            purpose: fit_observations(self.bundle, self.target, purpose, screen=screen)
            for purpose, screen in self.screens.items()
        }
        for purpose in self.paths:
            self.write_fit(purpose, self.exports[purpose])

    def write_fit(self, purpose, rows):
        with self.paths[purpose].open("w", encoding="utf-8", newline="") as stream:
            write_observations(stream, rows)

    def verify(self, exposure=None):
        return verify_predictor_inputs(
            self.bundle, self.target, exposure or self.exposures[self.target],
            self.paths, self.screens, self.inventory,
        )

    def test_verifies_each_role_with_its_requested_screen(self):
        receipt = self.verify()
        self.assertEqual(receipt, {
            "target": self.target,
            "weekly_sha256": self.inventory["unresolved"]["climate"]["weekly_panel_sha256"],
            "prediction_exposure_sha256": file_digest(self.exposures[self.target]),
            "training": {"screen": "min_100_tests", "sha256": file_digest(self.paths["training"])},
            "tuning": {"screen": "baseline", "sha256": file_digest(self.paths["tuning"])},
        })
        self.assertEqual(len(self.exports["training"]), 414)
        self.assertEqual(len(self.exports["tuning"]), 156)
        self.screens["training"] = "baseline"
        with self.assertRaisesRegex(ValueError, "training: SHA-256 mismatch"):
            self.verify()

    def test_rejects_a_retained_holdout_or_target_calibration_row_in_either_role(self):
        for location, period in (("JP-01", "holdout"), ("hhs5", "train")):
            row = next(row for row in self.rows
                       if row["location_id"] == location and row["strict_period"] == period)
            misplaced = {**exposure_record(row), "count": row["count"]}
            for purpose in self.paths:
                with self.subTest(purpose=purpose, location=location, period=period):
                    self.write_fit(purpose, [*self.exports[purpose], misplaced])
                    with self.assertRaisesRegex(ValueError, f"{purpose}: SHA-256 mismatch"):
                        self.verify()
                    self.write_fit(purpose, self.exports[purpose])

    def test_rejects_tuning_with_changed_values_or_training_rows(self):
        changed = [{**self.exports["tuning"][0], "count": "1"}, *self.exports["tuning"][1:]]
        for rows in (changed, self.exports["training"]):
            with self.subTest(rows=len(rows)):
                self.write_fit("tuning", rows)
                with self.assertRaisesRegex(ValueError, "tuning: SHA-256 mismatch"):
                    self.verify()

    def test_rejects_other_folds_exposure_and_unreleased_columns(self):
        with self.assertRaisesRegex(ValueError, "target exposure: SHA-256 mismatch"):
            self.verify(self.exposures["hhs1"])
        path = self.exposures[self.target]
        with path.open(encoding="utf-8", newline="") as stream:
            reader = csv.DictReader(stream)
            fields = [*reader.fieldnames, "count"]
            rows = [{**row, "count": "0"} for row in reader]
        with path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=fields, lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
        with self.assertRaisesRegex(ValueError, "target exposure: SHA-256 mismatch"):
            self.verify()

    def test_rejects_a_reissued_staging_manifest_even_if_exports_match(self):
        held = next(row for row in self.rows if row["strict_period"] == "holdout")
        held["count"] = "1"
        write_bundle(self.bundle, self.rows)
        for purpose, screen in self.screens.items():
            self.assertEqual(
                fit_observations(self.bundle, self.target, purpose, screen=screen),
                self.exports[purpose],
            )
        with self.assertRaisesRegex(ValueError, "weekly.csv SHA-256 does not match the pinned pilot"):
            self.verify()

    def test_prediction_receipt_requires_the_verified_role_screens_and_hashes(self):
        inputs = self.verify()
        prediction = self.bundle / "prediction.csv"
        prediction.write_bytes(b"native_week,predicted_mean\n2019-01-06,2.5\n")
        run = self.bundle / "prediction.toml"
        fields = {
            "commit": "a" * 40,
            "target": self.target,
            "weekly_sha256": inputs["weekly_sha256"],
            "prediction_exposure_sha256": inputs["prediction_exposure_sha256"],
            "prediction_sha256": file_digest(prediction),
            "training_screen": self.screens["training"],
            "training_observations_sha256": file_digest(self.paths["training"]),
            "tuning_screen": self.screens["tuning"],
            "tuning_observations_sha256": file_digest(self.paths["tuning"]),
        }

        def write_run(values):
            run.write_text("".join(f"{key} = {json.dumps(value)}\n" for key, value in values.items()),
                           encoding="utf-8")

        def verify_delivery(**kwargs):
            return verify_prediction_exposure(
                self.target, self.exposures[self.target], prediction, run, file_digest(run), self.inventory,
                **kwargs,
            )

        write_run(fields)
        self.assertEqual(verify_delivery(fitting_inputs=inputs), {
            **fields, "prediction_run_sha256": file_digest(run),
        })

        for role, other in (("training", "tuning"), ("tuning", "training")):
            for suffix in ("screen", "observations_sha256"):
                field = f"{role}_{suffix}"
                with self.subTest(field=field):
                    # The exposure and prediction still match, but the record claims the other role's input.
                    write_run({**fields, field: fields[f"{other}_{suffix}"]})
                    verify_delivery()
                    with self.assertRaisesRegex(ValueError, f"{field} disagrees"):
                        verify_delivery(fitting_inputs=inputs)

        write_run({key: value for key, value in fields.items() if key != "tuning_observations_sha256"})
        with self.assertRaisesRegex(ValueError, "tuning_observations_sha256 disagrees"):
            verify_delivery(fitting_inputs=inputs)


if __name__ == "__main__":
    unittest.main()
