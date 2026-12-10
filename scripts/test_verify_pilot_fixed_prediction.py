import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from verify_pilot_fixed_prediction import verify_fixed_prediction


class VerifyPilotFixedPredictionTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.prediction = root / "fixed-prediction.csv"
        self.prediction.write_bytes(b"native_week,predicted_mean\n2019-01-06,2.5\n")
        self.calendar = root / "paired-calendar.json"
        self.runs = {role: root / f"{role}.toml" for role in ("baseline", "comparison")}
        self.inventory = load_manifest()
        self.panel_sha = self.inventory["unresolved"]["climate"]["weekly_panel_sha256"]
        self.exposure_sha = self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"]
        self.calendar_contents = {
            "target": "hhs5", "screen": "unflagged", "weekly_sha256": self.panel_sha,
            "evaluation_exposure_sha256": self.exposure_sha,
            "evaluation_keys_sha256": {"baseline": "1" * 64, "comparison": "2" * 64},
        }
        self.pins = {"prediction": file_digest(self.prediction)}
        self.write_calendar()
        for role in self.runs:
            self.write_run(role)

    def write_calendar(self):
        self.calendar.write_text(json.dumps(self.calendar_contents), encoding="utf-8")
        self.pins["calendar"] = file_digest(self.calendar)

    def write_run(self, side, **overrides):
        fields = {
            "role": side, "commit": "a" * 40,
            "target": self.calendar_contents["target"],
            "screen": self.calendar_contents["screen"],
            "weekly_sha256": self.panel_sha,
            "evaluation_exposure_sha256": self.exposure_sha,
            "prediction_sha256": self.pins["prediction"],
            "evaluation_keys_sha256": self.calendar_contents["evaluation_keys_sha256"][side],
            **overrides,
        }
        self.runs[side].write_text(
            "".join(f"{key} = {json.dumps(value)}\n" for key, value in fields.items()),
            encoding="utf-8",
        )
        self.pins[side] = file_digest(self.runs[side])

    def verify(self):
        return verify_fixed_prediction(self.calendar, self.prediction, self.runs, self.pins, self.inventory)

    def test_binds_different_key_file_bytes_and_scorer_commits_to_one_prediction(self):
        self.write_run("comparison", commit="b" * 40, method="fixture")
        receipt = self.verify()
        self.assertEqual(receipt["prediction_sha256"], self.pins["prediction"])
        self.assertEqual(receipt["calendar_receipt_sha256"], self.pins["calendar"])
        self.assertEqual(receipt["screen"], "unflagged")
        for role, commit in (("baseline", "a" * 40), ("comparison", "b" * 40)):
            self.assertEqual(receipt["score_runs"][role], {
                "commit": commit,
                "run_sha256": self.pins[role],
                "evaluation_keys_sha256": self.calendar_contents["evaluation_keys_sha256"][role],
            })

    def test_rejects_a_reissued_run_with_the_same_calendar_and_another_prediction(self):
        self.write_run("comparison", prediction_sha256="3" * 64)
        with self.assertRaisesRegex(ValueError, "comparison.toml: prediction_sha256 disagrees"):
            self.verify()

    def test_rejects_run_bindings_for_a_different_fold_screen_role_or_key_file(self):
        for field, value in {
            "target": "hhs1", "screen": "baseline", "role": "baseline",
            "evaluation_keys_sha256": self.calendar_contents["evaluation_keys_sha256"]["baseline"],
        }.items():
            with self.subTest(field=field):
                self.write_run("comparison", **{field: value})
                with self.assertRaisesRegex(ValueError, f"comparison.toml: {field} disagrees"):
                    self.verify()

    def test_rejects_a_reissued_calendar_with_the_wrong_exposure_receipt(self):
        self.calendar_contents["evaluation_exposure_sha256"] = "3" * 64
        self.write_calendar()
        with self.assertRaisesRegex(ValueError, "exposure receipt disagrees with the analysis manifest"):
            self.verify()

    def test_rejects_changed_pinned_bytes_and_emits_no_partial_receipt(self):
        command = [
            sys.executable, "-B", str(Path(__file__).with_name("verify_pilot_fixed_prediction.py")),
            str(self.calendar), str(self.prediction), *(str(path) for path in self.runs.values()),
            "--calendar-sha256", self.pins["calendar"], "--prediction-sha256", self.pins["prediction"],
            "--baseline-run-sha256", self.pins["baseline"], "--comparison-run-sha256", self.pins["comparison"],
        ]
        for path in (self.calendar, self.prediction, *self.runs.values()):
            with self.subTest(path=path.name):
                original = path.read_bytes()
                path.write_bytes(original + b"\n")
                result = subprocess.run(command, capture_output=True, text=True, check=False)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")
                self.assertIn(f"{path.name}: SHA-256 mismatch", result.stderr)
                path.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
