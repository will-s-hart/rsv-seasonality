import csv
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from verify_pilot_evaluation_keys import verify_evaluation_keys
from verify_pilot_evaluation_score_totals import ROLES, SCORE_FIELDS, verify_score_totals
from verify_pilot_fixed_prediction import verify_score_runs
from verify_pilot_training_keys import CSV_FIELDS


class EvaluationScoreTotalsTests(unittest.TestCase):
    def setUp(self):
        run = TemporaryDirectory()
        self.addCleanup(run.cleanup)
        directory = Path(run.name)
        self.inventory = load_manifest()
        weekly = self.inventory["unresolved"]["climate"]["weekly_panel_sha256"]
        self.target = "hhs5"
        self.screen = "baseline"
        self.exposure = directory / "exposure.json"
        self.intervals = (("2018-12-23", "2018-12-29"), ("2018-12-30", "2019-01-05"))
        self.exposure.write_text(json.dumps({
            "weekly_sha256": weekly,
            "folds": {self.target: {
                "roles": {"evaluation": {"screens": {self.screen: {
                    "eligible_keys": [[self.target, start] for start, _ in self.intervals],
                }}}},
                "evaluation_exposure_by_location": {self.target: {
                    "denominator_kind": "reported_tests", "baseline_weeks": 2, "baseline_denominator": 42,
                }},
            }},
        }), encoding="utf-8")
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = file_digest(self.exposure)
        self.keys = {role: directory / f"{role}-keys.csv" for role in ROLES}
        self.runs = {role: directory / f"{role}.toml" for role in ROLES}
        self.scores = {role: directory / f"{role}-scores.csv" for role in ROLES}
        self.delivery = directory / "paired-delivery.json"
        self.rows = [(self.target, self.target, start, end) for start, end in self.intervals]
        for path in self.keys.values():
            self.write_csv(path, CSV_FIELDS, self.rows)
        self.write_csv(self.scores["baseline"], SCORE_FIELDS, [(*self.rows[0], -2), (*self.rows[1], -4)])
        self.write_csv(self.scores["comparison"], SCORE_FIELDS, [(*self.rows[1], -3), (*self.rows[0], -1)])
        self.rebuild_receipt()

    @staticmethod
    def write_csv(path, fields, rows):
        with path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(fields)
            writer.writerows(rows)

    def rebuild_receipt(self, independent=False):
        calendar = verify_evaluation_keys(self.exposure, self.keys["baseline"], self.keys["comparison"],
                                          self.target, self.screen, self.inventory)
        prediction_pin = "a" * 64
        pins = {}
        for role, run in self.runs.items():
            fields = {field: calendar[field] for field in
                      ("target", "screen", "weekly_sha256", "evaluation_exposure_sha256")}
            fields.update({
                "role": role, "commit": "b" * 40, "prediction_sha256": prediction_pin,
                "evaluation_keys_sha256": file_digest(self.keys[role]),
                "evaluation_scores_sha256": file_digest(self.scores[role]),
            })
            run.write_text("".join(f"{key} = {json.dumps(value)}\n" for key, value in fields.items()),
                           encoding="utf-8")
            pins[role] = file_digest(run)
        scores = verify_score_runs(calendar, "c" * 64, prediction_pin, self.runs, pins, self.inventory)
        result = {"score_runs": scores["score_runs"]} if independent else {"scores": scores}
        self.delivery.write_text(json.dumps({"calendar": calendar, **result}), encoding="utf-8")
        self.delivery_pin = file_digest(self.delivery)

    def verify(self, *, by_evaluation_year=False):
        return verify_score_totals(self.delivery, self.delivery_pin, self.exposure,
                                   self.keys, self.runs, self.scores, self.inventory,
                                   by_evaluation_year=by_evaluation_year)

    def test_reconciles_both_delivery_shapes_and_pairs_reordered_rows(self):
        for independent in (False, True):
            self.rebuild_receipt(independent=independent)
            result = self.verify()
            self.assertEqual(result["evaluation_weeks"], 2)
            self.assertNotIn("by_location_and_year", result)
            self.assertEqual(result["by_location"][self.target], {
                "denominator_kind": "reported_tests", "baseline_weeks": 2, "baseline_denominator": 42,
                "common_weeks": 2, "common_denominator": 42, "weeks": 2,
                "baseline_log_mass": -6, "comparison_log_mass": -4, "comparison_minus_baseline": 2,
            })

    def test_subtotals_screened_common_weeks_by_midpoint_year(self):
        self.screen = "unflagged"
        exposure = json.loads(self.exposure.read_text(encoding="utf-8"))
        fold = exposure["folds"][self.target]
        baseline_keys = fold["roles"]["evaluation"]["screens"]["baseline"]["eligible_keys"]
        fold["common_evaluation_keys"] = {self.screen: baseline_keys.copy()}
        baseline_keys.append([self.target, "2019-01-06"])
        fold["evaluation_exposure_by_location"][self.target].update(
            baseline_weeks=3, baseline_denominator=61,
            screens={self.screen: {"shared_weeks": 2, "shared_denominator": 42}},
        )
        self.exposure.write_text(json.dumps(exposure), encoding="utf-8")
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = file_digest(self.exposure)
        self.rebuild_receipt(independent=True)

        result = self.verify(by_evaluation_year=True)
        self.assertEqual(result["by_location"], self.verify()["by_location"])
        self.assertEqual(result["by_location_and_year"], {
            self.target: {
                "2018": {"weeks": 1, "baseline_log_mass": -2, "comparison_log_mass": -1,
                         "comparison_minus_baseline": 1},
                "2019": {"weeks": 1, "baseline_log_mass": -4, "comparison_log_mass": -3,
                         "comparison_minus_baseline": 1},
            },
        })

    def test_rejects_repinned_unexpected_missing_and_duplicate_intervals(self):
        first, second = self.rows
        for rows, error in (
            ([(*first, -2)], "missing"),
            ([(*first, -2), (*first, -4)], "duplicate"),
            ([(*first, -2), (*second[:-1], "2019-01-20", -4)], "unexpected"),
        ):
            self.write_csv(self.scores["baseline"], SCORE_FIELDS, rows)
            self.rebuild_receipt()
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                self.verify()

    def test_rejects_invalid_masses_even_with_rebuilt_delivery(self):
        for invalid in ("NaN", "+Inf", "0.01", "1e-999", "-1e999", "unscored"):
            self.write_csv(self.scores["baseline"], SCORE_FIELDS,
                           [(*self.rows[0], invalid), (*self.rows[1], -4)])
            self.rebuild_receipt()
            with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, "log probability mass"):
                self.verify()

    def test_records_impossible_observations_as_extended_real_scores(self):
        for baseline, comparison, gap in (("-Inf", -1, "+Inf"), (-2, "-Inf", "-Inf"), ("-Inf", "-Inf", None)):
            for role, first_mass in zip(ROLES, (baseline, comparison), strict=True):
                self.write_csv(self.scores[role], SCORE_FIELDS, [(*self.rows[0], first_mass), (*self.rows[1], -4)])
            self.rebuild_receipt()
            result = self.verify(by_evaluation_year=True)
            self.assertEqual(result["by_location"][self.target]["comparison_minus_baseline"], gap)
            self.assertEqual(result["by_location_and_year"][self.target]["2018"], {
                "weeks": 1, "baseline_log_mass": baseline, "comparison_log_mass": comparison,
                "comparison_minus_baseline": gap,
            })
            self.assertEqual(result["by_location_and_year"][self.target]["2019"]["comparison_minus_baseline"], 0)
            json.dumps(result, allow_nan=False)

    def test_rejects_substituted_score_run_or_delivery_bytes(self):
        for path in (self.scores["baseline"], self.runs["baseline"], self.delivery):
            original = path.read_bytes()
            path.write_bytes(original + b"\n")
            with self.subTest(path=path.name), self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
                self.verify()
            path.write_bytes(original)
        self.scores["baseline"], self.scores["comparison"] = self.scores["comparison"], self.scores["baseline"]
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            self.verify()


if __name__ == "__main__":
    unittest.main()
