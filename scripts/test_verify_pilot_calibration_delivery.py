import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_fit_observations import fit_observations, write_observations
from export_pilot_target_exposure import exposure_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_calibration_delivery import verify_calibration_delivery


class CalibrationDeliveryTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.bundle = root / "panel"
        self.bundle.mkdir()
        self.target = "hhs5"
        self.screen = "baseline"
        self.weekly_pin = file_digest(write_bundle(self.bundle, staged_rows()))
        self.exposure = root / "exposure.csv"
        self.exposure.write_bytes(exposure_csv(self.bundle, self.target))
        self.inventory = load_manifest()
        self.inventory["unresolved"]["climate"]["weekly_panel_sha256"] = self.weekly_pin
        self.inventory["pilot_prediction_exposure"]["sha256"][self.target] = file_digest(self.exposure)
        self.prediction = root / "fixed.csv"
        self.prediction.write_text("fixed synthetic signal\n", encoding="utf-8")
        self.producer = root / "producer.toml"
        self.calibration = root / "calibration.toml"
        self.observations = root / "calibration.csv"
        self.held = fit_observations(self.bundle, self.target, "calibration", screen=self.screen)
        self.write_observations(self.held)
        self.pins = {}
        self.write_producer()
        self.write_calibration()

    def write_observations(self, rows):
        with self.observations.open("w", encoding="utf-8", newline="") as stream:
            write_observations(stream, rows)

    @staticmethod
    def write_toml(path, values):
        path.write_text("".join(f"{field} = {json.dumps(value)}\n" for field, value in values.items()),
                        encoding="utf-8")
        return file_digest(path)

    def prediction_inputs(self):
        return {
            "target": self.target,
            "weekly_sha256": self.weekly_pin,
            "prediction_sha256": file_digest(self.prediction),
            "prediction_exposure_sha256": file_digest(self.exposure),
        }

    def write_producer(self):
        self.pins["producer"] = self.write_toml(self.producer, {**self.prediction_inputs(), "commit": "a" * 40})

    def write_calibration(self, **updates):
        self.pins["calibration"] = self.write_toml(self.calibration, {
            **self.prediction_inputs(), "commit": "b" * 40, "role": "calibration", "screen": self.screen,
            "prediction_run_sha256": self.pins["producer"],
            "calibration_observations_sha256": file_digest(self.observations), **updates,
        })

    def verify(self, target=None):
        return verify_calibration_delivery(
            self.bundle, self.target if target is None else target, self.screen,
            self.prediction, self.exposure, self.producer, self.observations, self.calibration, self.pins, self.inventory,
        )

    def test_binds_the_actual_calibration_to_one_held_target_and_fixed_prediction(self):
        receipt = self.verify()
        self.assertEqual(receipt["prediction"]["prediction_sha256"], file_digest(self.prediction))
        self.assertEqual(receipt["calibration"]["observations_sha256"], file_digest(self.observations))
        self.assertEqual(receipt["calibration"]["eligible_training_by_location"], {
            self.target: {
                "weeks": 208, "denominator": sum(int(row["denominator"]) for row in self.held), "unit": "pcr_tests",
            }
        })

    def test_rejects_held_evaluation_rows_and_rebound_counts(self):
        for field, change in (("week_end", "2018-01-12"), ("count", "1")):
            with self.subTest(field=field):
                self.write_observations([{**self.held[0], field: change}, *self.held[1:]])
                self.write_calibration()
                with self.assertRaisesRegex(ValueError, "pinned held-location calibration export"):
                    self.verify()

    def test_rejects_retained_training_observations_with_calibration_labels(self):
        retained = fit_observations(self.bundle, self.target, "training", screen=self.screen)
        self.write_observations(retained)
        self.write_calibration()
        with self.assertRaisesRegex(ValueError, "pinned held-location calibration export"):
            self.verify()

    def test_rejects_a_different_prediction_and_a_blind_role(self):
        self.prediction.write_text("different fixed signal\n", encoding="utf-8")
        self.write_producer()
        with self.assertRaisesRegex(ValueError, "prediction_sha256 disagrees"):
            self.verify()
        self.write_calibration(role="blind")
        with self.assertRaisesRegex(ValueError, "role disagrees"):
            self.verify()
        with self.assertRaisesRegex(ValueError, "geographic target"):
            self.verify(target="none")


if __name__ == "__main__":
    unittest.main()
