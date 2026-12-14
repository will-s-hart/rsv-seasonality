import copy
import csv
import json
import math
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

from audit_pilot_fold_screen_support import audit_fold_screen_support, receipt_json
from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_evaluation_observations import evaluation_observations_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from test_verify_pilot_evaluation_log_masses import write_rows
from verify_pilot_evaluation_log_masses import INPUT_FIELDS
from verify_pilot_evaluation_score_totals import SCORE_FIELDS
from verify_pilot_independent_score_delivery import PredictionScoreInputs
from verify_pilot_japan_profile_scores import SITE_DENOMINATOR
from verify_pilot_paired_numerical_scores import NumericalScoreInputs, verify_paired_numerical_scores
from verify_pilot_temporal_score_access import verify_temporal_score_access
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


def toml_lines(record, section=()):
    if section:
        yield f"[{'.'.join(section)}]\n"
    for key, value in record.items():
        if isinstance(value, str):
            yield f"{key} = {json.dumps(value)}\n"
    for key, value in record.items():
        if isinstance(value, dict):
            yield from toml_lines(value, (*section, key))


def write_toml(path, record):
    path.write_text("".join(toml_lines(record)), encoding="utf-8")
    return file_digest(path)


def synthetic_pair(root):
    inventory = load_manifest()
    target, screen = "none", "baseline"
    weekly_pin = file_digest(write_bundle(root, staged_rows()))
    inventory["unresolved"]["climate"]["weekly_panel_sha256"] = weekly_pin
    exposure = root / "prediction-exposure.csv"
    exposure.write_text("synthetic outcome-free exposure\n", encoding="utf-8")
    exposure_pin = file_digest(exposure)
    inventory["pilot_prediction_exposure"]["sha256"][target] = exposure_pin
    evaluation = root / "evaluation-exposure.json"
    evaluation.write_text(receipt_json(audit_fold_screen_support(root, include_evaluation_exposure=True)), encoding="utf-8")
    evaluation_pin = file_digest(evaluation)
    inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = evaluation_pin
    observations = root / "evaluation-observations.csv"
    observations.write_bytes(evaluation_observations_csv(root, evaluation, target, screen, inventory))
    with observations.open(encoding="utf-8", newline="") as stream:
        rows = list(csv.DictReader(stream))

    keys = root / "keys.csv"
    write_rows(keys, CSV_FIELDS, [(target, *(row[column] for column in INTERVAL_FIELDS)) for row in rows])
    members = {}
    for role, mean, probability in (("baseline", 3, 0.1), ("comparison", 4, 0.2)):
        prediction = root / f"{role}-prediction.csv"
        prediction.write_text(f"mean,probability\n{mean},{probability}\n", encoding="utf-8")
        producer, scorer = (root / f"{role}-{kind}.toml" for kind in ("produce", "score"))
        parameters, scores = (root / f"{role}-{kind}.csv" for kind in ("distribution", "mass"))
        parameter_rows, score_rows = [], []
        for row in rows:
            key = (target, *(row[column] for column in INTERVAL_FIELDS))
            if row["denominator_kind"] == SITE_DENOMINATOR:
                parameter_rows.append((*key, "nb2", mean, 10, "", ""))
                score_rows.append((*key, -10 * math.log1p(mean / 10)))
            else:
                parameter_rows.append((*key, "binomial", "", "", probability, ""))
                score_rows.append((*key, int(row["denominator"]) * math.log1p(-probability)))
        write_rows(parameters, INPUT_FIELDS, parameter_rows)
        write_rows(scores, SCORE_FIELDS, score_rows)
        recorded = {
            "commit": "a" * 40, "target": target, "weekly_sha256": weekly_pin,
            "prediction_sha256": file_digest(prediction),
        }
        producer_pin = write_toml(producer, {**recorded, "prediction_exposure_sha256": exposure_pin})
        scorer_pin = write_toml(scorer, {
            **recorded, "role": role, "screen": screen, "prediction_run_sha256": producer_pin,
            "evaluation_keys_sha256": file_digest(keys), "evaluation_exposure_sha256": evaluation_pin,
            "evaluation_observations_sha256": file_digest(observations),
            "evaluation_score_inputs_sha256": file_digest(parameters), "evaluation_scores_sha256": file_digest(scores),
        })
        members[role] = NumericalScoreInputs(
            PredictionScoreInputs(prediction, producer, producer_pin, keys, scorer, scorer_pin), parameters, scores,
        )
    return verify_paired_numerical_scores(
        target, screen, exposure, evaluation, members, inventory,
        evaluation_bundle=root, evaluation_observations=observations,
    )


def recorded_event(time):
    return {"at_utc": f"2026-12-20T{time}Z", "actor": "Synthetic reviewer"}


class VerifyPilotTemporalScoreAccessTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        temporary = TemporaryDirectory()
        cls.addClassCleanup(temporary.cleanup)
        cls.root = Path(temporary.name)
        cls.paired = synthetic_pair(cls.root)
        cls.paired_file = cls.root / "paired.json"
        cls.paired_file.write_text(json.dumps(cls.paired, indent=2) + "\n", encoding="utf-8")
        cls.paired_pin = file_digest(cls.paired_file)
        cls.freeze_file = cls.root / "freeze.md"
        cls.freeze_file.write_text("Synthetic freeze for a paired all-location comparison.\n", encoding="utf-8")
        cls.freeze_pin = file_digest(cls.freeze_file)

    def setUp(self):
        delivery = self.paired["delivery"]
        self.access_file = self.root / "access.toml"
        self.access = {
            "target": "none", "screen": "baseline", "paired_receipt_sha256": self.paired_pin,
            "freeze_settings_sha256": self.freeze_pin,
            "evaluation_observations_sha256": delivery["evaluation_observations_sha256"],
            "prior_evaluation_access": "Synthetic source QA preceded the freeze.",
            "freeze": recorded_event("10:00:00"), "observation_export": recorded_event("11:20:00"),
        }
        for role, minute in (("baseline", 10), ("comparison", 15)):
            prediction, masses = delivery["predictions"][role], self.paired["log_masses"][role]
            self.access[role] = {
                "prediction_sha256": prediction["prediction_sha256"],
                "prediction_run_sha256": prediction["prediction_run_sha256"],
                "evaluation_score_inputs_sha256": masses["evaluation_score_inputs_sha256"],
                "evaluation_scores_sha256": masses["evaluation_scores_sha256"],
                "score_run_sha256": delivery["score_runs"][role]["run_sha256"],
                "prediction_publication": recorded_event(f"11:{minute}:00"),
                "distribution_pin": recorded_event(f"11:{minute}:00"),
                "first_evaluation_access": recorded_event(f"11:{minute + 20}:00"),
                "score_completion": recorded_event(f"11:{minute + 30}:00"),
            }

    def verify(self, **override):
        access_pin = write_toml(self.access_file, self.access)
        pins = {"access_pin": access_pin, "paired_pin": self.paired_pin, "freeze_pin": self.freeze_pin, **override}
        return verify_temporal_score_access(self.access_file, self.paired_file, self.freeze_file, **pins)

    def test_binds_the_actual_numerical_receipt_and_both_roles(self):
        receipt = self.verify()
        self.assertEqual(self.paired["delivery"]["calendar"]["evaluation_weeks"], 414)
        self.assertEqual(receipt["paired_receipt_sha256"], self.paired_pin)
        self.assertEqual(receipt["freeze_settings_sha256"], self.freeze_pin)
        for role in ("baseline", "comparison"):
            self.assertEqual(receipt["roles"][role], self.access[role])

    def test_rejects_late_or_ambiguous_distribution_pins(self):
        for time in ("11:31:00", "11:30:00"):
            with self.subTest(distribution_pin=time):
                self.access["comparison"]["distribution_pin"] = recorded_event(time)
                with self.assertRaisesRegex(ValueError, "comparison: distribution pin must precede.*baseline"):
                    self.verify()

    def test_rejects_an_invalid_event_order(self):
        original = copy.deepcopy(self.access)
        for role, event, time, message in (
            ("baseline", "prediction_publication", "09:59:59", "follow the freeze"),
            ("baseline", "prediction_publication", "11:20:00", "precede observation export"),
            ("baseline", "distribution_pin", "11:09:59", "precedes prediction publication"),
            ("baseline", "first_evaluation_access", "11:19:59", "then first access"),
            ("baseline", "score_completion", "11:29:59", "then score completion"),
        ):
            with self.subTest(event=event, time=time):
                self.access[role][event] = recorded_event(time)
                with self.assertRaisesRegex(ValueError, message):
                    self.verify()
                self.access = copy.deepcopy(original)

    def test_rejects_missing_or_invalid_utc_evidence(self):
        self.access["baseline"]["first_evaluation_access"]["at_utc"] = "2026-12-20T11:30:00"
        with self.assertRaisesRegex(ValueError, "timestamp ending in Z"):
            self.verify()
        self.access["baseline"]["first_evaluation_access"] = {"at_utc": "2026-12-20T11:30:00Z"}
        with self.assertRaisesRegex(ValueError, "expected a nonempty actor"):
            self.verify()

    def test_rejects_edited_records_and_cross_role_claims(self):
        for label in ("access_pin", "paired_pin", "freeze_pin"):
            with self.subTest(pin=label), self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
                self.verify(**{label: "0" * 64})

        for field in (
            "prediction_sha256", "prediction_run_sha256", "evaluation_score_inputs_sha256",
            "evaluation_scores_sha256", "score_run_sha256",
        ):
            original = self.access["comparison"][field]
            with self.subTest(field=field):
                self.access["comparison"][field] = self.access["baseline"][field]
                with self.assertRaisesRegex(ValueError, f"comparison: {field} disagrees"):
                    self.verify()
                self.access["comparison"][field] = original

        self.access["evaluation_observations_sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "access record: evaluation_observations_sha256 disagrees"):
            self.verify()

    def invoke_cli(self):
        access_pin = write_toml(self.access_file, self.access)
        verifier = Path(__file__).with_name("verify_pilot_temporal_score_access.py")
        return subprocess.run([
            sys.executable, "-B", str(verifier), str(self.access_file), str(self.paired_file), str(self.freeze_file),
            "--access-sha256", access_pin, "--paired-sha256", self.paired_pin, "--freeze-sha256", self.freeze_pin,
        ], capture_output=True, text=True)

    def test_cli_emits_the_valid_declared_order(self):
        result = self.invoke_cli()
        self.assertEqual((result.returncode, result.stderr), (0, ""))
        self.assertEqual(json.loads(result.stdout), self.verify())

    def test_cli_does_not_issue_a_receipt_on_declared_early_access(self):
        self.access["baseline"]["first_evaluation_access"] = recorded_event("11:19:59")
        result = self.invoke_cli()
        self.assertEqual((result.returncode, result.stdout), (1, ""))
        self.assertIn("baseline: expected observation export", result.stderr)


if __name__ == "__main__":
    unittest.main()
