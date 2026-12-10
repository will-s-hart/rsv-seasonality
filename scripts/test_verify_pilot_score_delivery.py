import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from verify_pilot_score_delivery import verify_score_delivery


class VerifyPilotScoreDeliveryTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.inventory = load_manifest()
        self.target = "hhs5"
        self.screen = "baseline"
        self.weekly_pin = self.inventory["unresolved"]["climate"]["weekly_panel_sha256"]
        self.exposure = root / "prediction-exposure.csv"
        self.exposure.write_text("illustrative outcome-free exposure\n", encoding="utf-8")
        self.exposure_pin = file_digest(self.exposure)
        self.inventory["pilot_prediction_exposure"]["sha256"][self.target] = self.exposure_pin

        self.evaluation = root / "evaluation-exposure.json"
        self.evaluation.write_text(json.dumps({
            "weekly_sha256": self.weekly_pin,
            "folds": {self.target: {
                "roles": {"evaluation": {"screens": {"baseline": {
                    "eligible_keys": [[self.target, "2019-01-06"], [self.target, "2019-01-13"]],
                }}}},
                "evaluation_exposure_by_location": {self.target: {
                    "denominator_kind": "reported_tests", "baseline_weeks": 2, "baseline_denominator": 42,
                }},
            }},
        }), encoding="utf-8")
        self.evaluation_pin = file_digest(self.evaluation)
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = self.evaluation_pin

        self.prediction = root / "prediction.csv"
        self.prediction.write_text("week_start,predicted_mean\n2019-01-06,2.5\n2019-01-13,2.7\n",
                                   encoding="utf-8")
        self.prediction_pin = file_digest(self.prediction)
        self.pins = {}
        self.producer = root / "producer.toml"
        self.write_producer()
        self.keys = {}
        self.runs = {}
        for role, intervals in (
                ("baseline", ("2019-01-06,2019-01-12", "2019-01-13,2019-01-19")),
                ("comparison", ("2019-01-13,2019-01-19", "2019-01-06,2019-01-12"))):
            self.keys[role] = root / f"{role}.csv"
            self.keys[role].write_text(
                "target,location_id,week_start,week_end\n"
                + "".join(f"{self.target},{self.target},{dates}\n" for dates in intervals),
                encoding="utf-8",
            )
            self.runs[role] = root / f"{role}.toml"
            self.pins[role] = self.write_toml(self.runs[role], {
                "role": role, "commit": "a" * 40, "target": self.target, "screen": self.screen,
                "weekly_sha256": self.weekly_pin, "evaluation_exposure_sha256": self.evaluation_pin,
                "prediction_sha256": self.prediction_pin, "evaluation_keys_sha256": file_digest(self.keys[role]),
            })

    @staticmethod
    def write_toml(path, fields):
        path.write_text("".join(f"{name} = {json.dumps(value)}\n" for name, value in fields.items()),
                        encoding="utf-8")
        return file_digest(path)

    def write_producer(self, **adjustments):
        self.pins["producer"] = self.write_toml(self.producer, {
            "commit": "b" * 40, "target": self.target, "weekly_sha256": self.weekly_pin,
            "prediction_exposure_sha256": self.exposure_pin, "prediction_sha256": self.prediction_pin,
            **adjustments,
        })

    def verify(self):
        return verify_score_delivery(
            self.target, self.screen, self.prediction, self.exposure, self.producer,
            self.evaluation, self.keys, self.runs, self.pins, self.inventory,
        )

    def test_binds_verified_producer_to_both_score_runs(self):
        receipt = self.verify()
        self.assertEqual(receipt["prediction"]["prediction_run_sha256"], self.pins["producer"])
        self.assertEqual(receipt["scores"]["prediction_sha256"], self.prediction_pin)
        self.assertEqual(receipt["calendar"]["evaluation_weeks"], 2)
        for role, keys in self.keys.items():
            self.assertEqual(receipt["scores"]["score_runs"][role]["evaluation_keys_sha256"],
                             file_digest(keys))

    def test_rejects_producer_of_another_fold_even_if_both_scorers_name_its_prediction(self):
        self.write_producer(
            target="hhs1",
            prediction_exposure_sha256=self.inventory["pilot_prediction_exposure"]["sha256"]["hhs1"],
        )
        with self.assertRaisesRegex(ValueError, "producer.toml: target disagrees"):
            self.verify()


if __name__ == "__main__":
    unittest.main()
