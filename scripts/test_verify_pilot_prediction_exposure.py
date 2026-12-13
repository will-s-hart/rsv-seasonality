import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from demographic_sources import file_digest
from verify_pilot_prediction_exposure import verify_prediction_exposure


class VerifyPilotPredictionExposureTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.exposure = root / "target-exposure.csv"
        self.exposure.write_bytes(b"location_id,denominator\nhhs5,200\n")
        self.other_exposure = root / "other-exposure.csv"
        self.other_exposure.write_bytes(b"location_id,denominator\nhhs1,200\n")
        self.prediction = root / "prediction.csv"
        self.prediction.write_bytes(b"native_week,predicted_mean\n2019-01-06,2.5\n")
        self.run = root / "prediction.toml"
        self.fields = {
            "commit": "a" * 40,
            "target": "hhs5",
            "weekly_sha256": "1" * 64,
            "prediction_exposure_sha256": file_digest(self.exposure),
            "prediction_sha256": file_digest(self.prediction),
        }
        self.inventory = {
            "unresolved": {"climate": {"weekly_panel_sha256": self.fields["weekly_sha256"]}},
            "pilot_prediction_exposure": {"sha256": {
                "hhs5": file_digest(self.exposure), "hhs1": file_digest(self.other_exposure),
            }},
        }
        self.write_run()

    def write_run(self, **overrides):
        fields = {**self.fields, **overrides}
        self.run.write_text("".join(f"{key} = {json.dumps(value)}\n" for key, value in fields.items()),
                            encoding="utf-8")
        self.run_pin = file_digest(self.run)

    def verify(self, target="hhs5"):
        return verify_prediction_exposure(
            target, self.exposure, self.prediction, self.run, self.run_pin, self.inventory,
        )

    def test_binds_prediction_to_release_exposure(self):
        self.assertEqual(self.verify(), {**self.fields, "prediction_run_sha256": self.run_pin})

    def test_rejects_a_valid_record_for_another_fold(self):
        with self.assertRaisesRegex(ValueError, "target disagrees"):
            self.verify(target="hhs1")

    def test_rejects_a_record_reissued_with_another_folds_exposure(self):
        self.exposure.write_bytes(self.other_exposure.read_bytes())
        self.write_run(prediction_exposure_sha256=file_digest(self.exposure))
        with self.assertRaisesRegex(ValueError, "prediction_exposure_sha256 disagrees"):
            self.verify()

    def test_rejects_wrong_panel_or_missing_commit(self):
        self.write_run(weekly_sha256="2" * 64)
        with self.assertRaisesRegex(ValueError, "weekly_sha256 disagrees"):
            self.verify()
        self.write_run(commit="")
        with self.assertRaisesRegex(ValueError, "expected a full Git commit"):
            self.verify()

    def test_rejects_changed_exposure_prediction_or_run_bytes(self):
        for path in (self.exposure, self.prediction, self.run):
            with self.subTest(path=path.name):
                original = path.read_bytes()
                path.write_bytes(original + b"\n")
                with self.assertRaisesRegex(ValueError, f"{path.name}: SHA-256 mismatch"):
                    self.verify()
                path.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
