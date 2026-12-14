from contextlib import redirect_stderr, redirect_stdout
import csv
from dataclasses import replace
from fractions import Fraction
from io import StringIO
import json
import math
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import tomllib
import unittest
from unittest.mock import patch

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_evaluation_observations import evaluation_observations_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from test_verify_pilot_evaluation_log_masses import write_rows
from verify_pilot_evaluation_log_masses import INPUT_FIELDS
from verify_pilot_evaluation_score_totals import SCORE_FIELDS
from verify_pilot_independent_score_delivery import PredictionScoreInputs, verify_independent_score_delivery
import verify_pilot_paired_numerical_scores as paired_scores
from verify_pilot_training_keys import INTERVAL_FIELDS


class VerifyPilotIndependentScoreDeliveryTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.inventory = load_manifest()
        self.target = "hhs5"
        self.screen = "baseline"
        self.bundle = root / "bundle"
        self.bundle.mkdir()
        rows = staged_rows()
        for row in rows:
            if row["location_id"] == self.target and row["week_start"] == "2019-01-13":
                row.update(count="3", denominator="55")
            if row["location_id"] == self.target and row["week_start"] == "2018-12-30":
                row.update(denominator="65", source_outlier="1")
        self.weekly = file_digest(write_bundle(self.bundle, rows))
        self.inventory["unresolved"]["climate"]["weekly_panel_sha256"] = self.weekly
        self.exposure = root / "prediction-exposure.csv"
        self.exposure.write_text("illustrative outcome-free exposure\n", encoding="utf-8")
        exposure_pin = file_digest(self.exposure)
        self.inventory["pilot_prediction_exposure"]["sha256"][self.target] = exposure_pin
        self.evaluation = root / "evaluation-exposure.json"
        self.evaluation.write_text(json.dumps({
            "weekly_sha256": self.weekly,
            "folds": {self.target: {
                "roles": {"evaluation": {"screens": {"baseline": {
                    "eligible_keys": [[self.target, start] for start in ("2018-12-23", "2018-12-30", "2019-01-13")],
                }}}},
                "evaluation_exposure_by_location": {self.target: {
                    "denominator_kind": "reported_tests", "baseline_weeks": 3, "baseline_denominator": 170,
                }},
            }},
        }), encoding="utf-8")
        evaluation_pin = file_digest(self.evaluation)
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = evaluation_pin
        self.observations = root / "evaluation-observations.csv"
        self.observations.write_bytes(evaluation_observations_csv(
            self.bundle, self.evaluation, self.target, self.screen, self.inventory,
        ))

        self.deliveries = {}
        dates = ("2018-12-23,2018-12-29", "2018-12-30,2019-01-05", "2019-01-13,2019-01-19")
        for role, intervals, mean in (
            ("baseline", dates, 2.5), ("comparison", reversed(dates), 3.0),
        ):
            prediction = root / f"{role}-prediction.csv"
            prediction.write_text("week_start,predicted_mean\n" + "".join(
                f"{interval.split(',')[0]},{mean}\n" for interval in dates
            ), encoding="utf-8")
            keys = root / f"{role}-keys.csv"
            keys.write_text(
                "target,location_id,week_start,week_end\n"
                + "".join(f"{self.target},{self.target},{interval}\n" for interval in intervals),
                encoding="utf-8",
            )
            producer = root / f"{role}-producer.toml"
            scorer = root / f"{role}-score.toml"
            producer_pin = self.write_record(producer, {
                "commit": "a" * 40, "model": role, "target": self.target, "weekly_sha256": self.weekly,
                "prediction_exposure_sha256": exposure_pin, "prediction_sha256": file_digest(prediction),
            })
            scorer_pin = self.write_record(scorer, {
                "commit": "b" * 40, "role": role, "screen": self.screen, "target": self.target,
                "weekly_sha256": self.weekly, "evaluation_exposure_sha256": evaluation_pin,
                "evaluation_keys_sha256": file_digest(keys), "prediction_sha256": file_digest(prediction),
                "prediction_run_sha256": producer_pin,
                "evaluation_observations_sha256": file_digest(self.observations),
            })
            self.deliveries[role] = PredictionScoreInputs(prediction, producer, producer_pin, keys, scorer, scorer_pin)

    @staticmethod
    def write_record(path, fields):
        path.write_text("".join(f"{name} = {json.dumps(value)}\n" for name, value in fields.items()), encoding="utf-8")
        return file_digest(path)

    def update_record(self, role, member, **updates):
        delivery = self.deliveries[role]
        path = getattr(delivery, member)
        fields = tomllib.loads(path.read_text(encoding="utf-8"))
        pin = self.write_record(path, {**fields, **updates})
        self.deliveries[role] = replace(delivery, **{f"{member}_sha256": pin})

    def verify(self):
        return verify_independent_score_delivery(
            self.target, self.screen, self.exposure, self.evaluation, self.deliveries, self.inventory,
            evaluation_bundle=self.bundle, evaluation_observations=self.observations,
        )

    def test_verifies_two_predictions_against_one_calendar(self):
        receipt = self.verify()
        self.assertEqual(receipt["calendar"]["evaluation_weeks"], 3)
        self.assertEqual(receipt["evaluation_observations_sha256"], file_digest(self.observations))
        for role, delivery in self.deliveries.items():
            self.assertEqual(receipt["predictions"][role]["prediction_sha256"], file_digest(delivery.prediction))
            self.assertEqual(receipt["predictions"][role]["prediction_run_sha256"], delivery.producer_run_sha256)
            self.assertEqual(receipt["score_runs"][role]["run_sha256"], delivery.score_run_sha256)
            self.assertEqual(receipt["score_runs"][role]["evaluation_keys_sha256"], file_digest(delivery.keys))

    def test_rejects_scorer_with_the_other_prediction(self):
        self.update_record("baseline", "score_run", prediction_sha256=file_digest(self.deliveries["comparison"].prediction))
        with self.assertRaisesRegex(ValueError, "baseline-score.toml: prediction_sha256 disagrees"):
            self.verify()

    def test_matching_prediction_bytes_still_require_the_correct_producer_record(self):
        baseline = self.deliveries["baseline"]
        comparison = self.deliveries["comparison"]
        comparison.prediction.write_bytes(baseline.prediction.read_bytes())
        shared_prediction_pin = file_digest(comparison.prediction)
        self.update_record("comparison", "producer_run", prediction_sha256=shared_prediction_pin)
        comparison = self.deliveries["comparison"]
        self.update_record("comparison", "score_run", prediction_sha256=shared_prediction_pin,
                           prediction_run_sha256=comparison.producer_run_sha256)
        receipt = self.verify()
        self.assertEqual(receipt["predictions"]["comparison"]["prediction_sha256"], shared_prediction_pin)
        self.update_record("comparison", "score_run", prediction_run_sha256=baseline.producer_run_sha256)
        with self.assertRaisesRegex(ValueError, "comparison-score.toml: prediction_run_sha256 disagrees"):
            self.verify()

    def test_rejects_the_same_producer_record_even_under_a_second_filename(self):
        baseline = self.deliveries["baseline"]
        comparison = self.deliveries["comparison"]
        comparison.prediction.write_bytes(baseline.prediction.read_bytes())
        comparison.producer_run.write_bytes(baseline.producer_run.read_bytes())
        self.deliveries["comparison"] = replace(comparison, producer_run_sha256=baseline.producer_run_sha256)
        self.update_record("comparison", "score_run", prediction_sha256=file_digest(baseline.prediction),
                           prediction_run_sha256=baseline.producer_run_sha256)
        with self.assertRaisesRegex(ValueError, "distinct producer run SHA-256 digests"):
            self.verify()

    def test_rejects_two_scorers_that_name_different_observations(self):
        self.update_record("comparison", "score_run", evaluation_observations_sha256="0" * 64)
        with self.assertRaisesRegex(ValueError, "comparison-score.toml: evaluation_observations_sha256 disagrees"):
            self.verify()

    def test_rejects_changed_observations_even_when_both_scorers_are_repinned(self):
        original = self.observations.read_bytes()
        for changed in (b",55,4\n", b",56,3\n"):
            with self.subTest(changed=changed):
                altered = original.replace(b",55,3\n", changed)
                self.assertNotEqual(altered, original)
                self.observations.write_bytes(altered)
                for role in self.deliveries:
                    self.update_record(role, "score_run", evaluation_observations_sha256=file_digest(self.observations))
                with self.assertRaisesRegex(ValueError, "rows disagree with the released evaluation observations"):
                    self.verify()

    def test_rejects_a_producer_from_a_different_fold(self):
        self.update_record("comparison", "producer_run", target="hhs1")
        with self.assertRaisesRegex(ValueError, "comparison-producer.toml: target disagrees"):
            self.verify()

    def test_rejects_a_changed_common_interval_even_when_the_scorer_names_its_digest(self):
        keys = self.deliveries["comparison"].keys
        with keys.open("a", encoding="utf-8") as output:
            output.write("hhs5,hhs5,2019-01-20,2019-01-26\n")
        self.update_record("comparison", "score_run", evaluation_keys_sha256=file_digest(keys))
        with self.assertRaisesRegex(ValueError, "comparison-keys.csv: 0 missing and 1 unexpected"):
            self.verify()

    def test_rejects_an_unpinned_producer_record(self):
        delivery = self.deliveries["comparison"]
        self.deliveries["comparison"] = replace(delivery, producer_run_sha256="0" * 64)
        with self.assertRaisesRegex(ValueError, "comparison-producer.toml: SHA-256 mismatch"):
            self.verify()

    def test_combined_receipt_requires_valid_weekly_masses_from_both_scorers(self):
        with self.observations.open(encoding="utf-8", newline="") as stream:
            observations = list(csv.DictReader(stream))
        arguments = [
            "verify_pilot_paired_numerical_scores.py",
            "--target", self.target, "--screen", self.screen,
            "--prediction-exposure", str(self.exposure), "--evaluation-exposure", str(self.evaluation),
            "--evaluation-bundle", str(self.bundle), "--evaluation-observations", str(self.observations),
        ]
        score_files, score_rows = {}, {}
        for role, probability in (("baseline", Fraction(1, 8)), ("comparison", Fraction(1, 4))):
            delivery = self.deliveries[role]
            parameters = self.bundle.parent / f"{role}-inputs.csv"
            scores = self.bundle.parent / f"{role}-scores.csv"
            parameter_rows, supplied_scores = [], []
            for row in observations:
                key = (self.target, *(row[field] for field in INTERVAL_FIELDS))
                count, trials = int(row["count"]), int(row["denominator"])
                mass = math.comb(trials, count) * probability**count * (1 - probability)**(trials - count)
                parameter_rows.append((*key, "binomial", "", "", float(probability), ""))
                supplied_scores.append((*key, math.log(mass)))
            write_rows(parameters, INPUT_FIELDS, parameter_rows)
            write_rows(scores, SCORE_FIELDS, reversed(supplied_scores))
            score_files[role], score_rows[role] = scores, supplied_scores
            self.update_record(role, "score_run", evaluation_score_inputs_sha256=file_digest(parameters),
                               evaluation_scores_sha256=file_digest(scores))
            arguments.extend([
                f"--{role}-prediction", str(delivery.prediction),
                f"--{role}-producer-run", str(delivery.producer_run),
                f"--{role}-producer-run-sha256", delivery.producer_run_sha256,
                f"--{role}-keys", str(delivery.keys), f"--{role}-score-run", str(delivery.score_run),
                f"--{role}-score-inputs", str(parameters), f"--{role}-scores", str(scores),
            ])

        def invoke(*options):
            argv = [*arguments, *options]
            for role, delivery in self.deliveries.items():
                argv.extend([f"--{role}-score-run-sha256", delivery.score_run_sha256])
            stdout, stderr = StringIO(), StringIO()
            with (patch.object(sys, "argv", argv), patch.object(paired_scores, "load_manifest", return_value=self.inventory),
                  redirect_stdout(stdout), redirect_stderr(stderr)):
                try:
                    paired_scores.main()
                except SystemExit as error:
                    return error.code, stdout.getvalue(), stderr.getvalue()
            return 0, stdout.getvalue(), stderr.getvalue()

        status, stdout, stderr = invoke()
        self.assertEqual((status, stderr), (0, ""))
        receipt = json.loads(stdout)
        self.assertEqual(receipt["delivery"], self.verify())
        location = receipt["totals"]["by_location"][self.target]
        self.assertEqual((location["weeks"], location["common_denominator"]), (3, 170))
        status, stdout, stderr = invoke("--by-evaluation-year")
        self.assertEqual((status, stderr), (0, ""))
        annual_receipt = json.loads(stdout)
        years = annual_receipt["totals"].pop("by_location_and_year")[self.target]
        self.assertEqual(annual_receipt, receipt)
        self.assertEqual([(year, block["weeks"], block["common_denominator"]) for year, block in years.items()],
                         [("2018", 1, 50), ("2019", 2, 120)])
        for role, rows in score_rows.items():
            self.assertEqual(receipt["log_masses"][role]["run_sha256"], self.deliveries[role].score_run_sha256)
            self.assertAlmostEqual(location[f"{role}_log_mass"], math.fsum(row[-1] for row in rows))
            self.assertAlmostEqual(years["2018"][f"{role}_log_mass"], rows[0][-1])
            self.assertAlmostEqual(years["2019"][f"{role}_log_mass"], math.fsum(row[-1] for row in rows[1:]))
            with self.subTest(role=role):
                first, *other = rows
                scores = score_files[role]
                write_rows(scores, SCORE_FIELDS, [(*first[:-1], first[-1] - 1), *other])
                self.update_record(role, "score_run", evaluation_scores_sha256=file_digest(scores))
                status, stdout, stderr = invoke("--by-evaluation-year")
                self.assertEqual((status, stdout), (1, ""))
                self.assertIn(f"{role} log masses:", stderr)
                self.assertIn("emitted log mass disagrees", stderr)
                write_rows(scores, SCORE_FIELDS, rows)
                self.update_record(role, "score_run", evaluation_scores_sha256=file_digest(scores))

    def test_evaluation_year_gap_keeps_impossible_week_semantics(self):
        observations = self.observations.read_text(encoding="utf-8")
        keys = [(self.target, *(row[field] for field in INTERVAL_FIELDS))
                for row in csv.DictReader(StringIO(observations))]
        masses = {
            "baseline": dict(zip(keys, (-math.inf, -math.inf, -4))),
            "comparison": dict(zip(keys, (-3, -4, -math.inf))),
        }
        groups = paired_scores.summarize_score_years(self.verify()["calendar"], observations, masses)[self.target]
        self.assertEqual(groups["2018"]["comparison_minus_baseline"], "+Inf")
        self.assertEqual(groups["2019"]["baseline_log_mass"], "-Inf")
        self.assertEqual(groups["2019"]["comparison_log_mass"], "-Inf")
        self.assertIsNone(groups["2019"]["comparison_minus_baseline"])


if __name__ == "__main__":
    unittest.main()
