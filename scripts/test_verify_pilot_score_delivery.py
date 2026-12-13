import csv
from io import StringIO
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_evaluation_observations import evaluation_observations_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_score_delivery import verify_score_delivery


class VerifyPilotScoreDeliveryTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.inventory = load_manifest()
        self.target = "hhs5"
        self.screen = "baseline"
        self.bundle = root / "bundle"
        self.bundle.mkdir()
        rows = staged_rows()
        for row in rows:
            if row["location_id"] == self.target and row["week_start"] == "2019-01-13":
                row.update(count="3", denominator="55", source_outlier="1")
        self.weekly_pin = file_digest(write_bundle(self.bundle, rows))
        self.inventory["unresolved"]["climate"]["weekly_panel_sha256"] = self.weekly_pin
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
                "common_evaluation_keys": {"unflagged": [[self.target, "2019-01-06"]]},
                "evaluation_exposure_by_location": {self.target: {
                    "denominator_kind": "reported_tests", "baseline_weeks": 2, "baseline_denominator": 105,
                }},
            }},
        }), encoding="utf-8")
        self.evaluation_pin = file_digest(self.evaluation)
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = self.evaluation_pin
        self.observations = root / "evaluation-observations.csv"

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
            self.write_score_run(role)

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

    def write_score_run(self, role, **adjustments):
        self.pins[role] = self.write_toml(self.runs[role], {
            "role": role, "commit": "a" * 40, "target": self.target, "screen": self.screen,
            "weekly_sha256": self.weekly_pin, "evaluation_exposure_sha256": self.evaluation_pin,
            "prediction_sha256": self.prediction_pin, "evaluation_keys_sha256": file_digest(self.keys[role]),
            **adjustments,
        })

    def export(self, screen="baseline"):
        return evaluation_observations_csv(self.bundle, self.evaluation, self.target, screen, self.inventory)

    def verify(self, **options):
        return verify_score_delivery(
            self.target, self.screen, self.prediction, self.exposure, self.producer,
            self.evaluation, self.keys, self.runs, self.pins, self.inventory, **options,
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

    def test_exports_only_the_pinned_common_evaluation_observations(self):
        baseline = list(csv.DictReader(StringIO(self.export().decode("utf-8"))))
        self.assertEqual(
            [(row["week_start"], row["count"], row["denominator"]) for row in baseline],
            [("2019-01-06", "0", "50"), ("2019-01-13", "3", "55")],
        )
        self.assertEqual(list(csv.DictReader(StringIO(self.export("unflagged").decode("utf-8")))), baseline[:1])
        self.assertTrue(all(row["strict_period"] == "holdout" for row in baseline))

    def test_binds_both_independently_pinned_runs_to_the_verified_observations(self):
        self.observations.write_bytes(self.export())
        observation_pin = file_digest(self.observations)
        self.write_score_run("baseline", evaluation_observations_sha256=observation_pin)
        options = {"evaluation_bundle": self.bundle, "evaluation_observations": self.observations}
        with self.assertRaisesRegex(ValueError, "comparison.toml: evaluation_observations_sha256 disagrees"):
            self.verify(**options)
        self.write_score_run("comparison", evaluation_observations_sha256=observation_pin)
        receipt = self.verify(**options)
        self.assertEqual(receipt["scores"]["evaluation_observations_sha256"], observation_pin)
        with self.assertRaisesRegex(ValueError, "supply both"):
            self.verify(evaluation_bundle=self.bundle)

    def test_rejects_changed_outcome_or_exposure_even_when_both_runs_are_repinned(self):
        original = self.export()
        for changed in (b",55,4\n", b",56,3\n"):
            with self.subTest(changed=changed):
                rebound = original.replace(b",55,3\n", changed)
                self.assertNotEqual(rebound, original)
                self.observations.write_bytes(rebound)
                for role in self.runs:
                    self.write_score_run(role, evaluation_observations_sha256=file_digest(self.observations))
                with self.assertRaisesRegex(ValueError, "rows disagree with the released evaluation observations"):
                    self.verify(evaluation_bundle=self.bundle, evaluation_observations=self.observations)

    def test_rejects_a_reissued_panel_or_an_unpinned_calendar(self):
        write_bundle(self.bundle, staged_rows())
        with self.assertRaisesRegex(ValueError, "does not match the pinned pilot"):
            self.export()
        self.evaluation.write_bytes(self.evaluation.read_bytes() + b"\n")
        with self.assertRaisesRegex(ValueError, "receipt SHA-256 mismatch"):
            self.export()


if __name__ == "__main__":
    unittest.main()
