import math
import unittest

from verify_pilot_opening_score_comparison import REQUIRED_COMMON_FIELDS, matched_settings, opening_penalties


def run_record(ceiling):
    return {
        **dict.fromkeys(REQUIRED_COMMON_FIELDS, "shared fixture setting"),
        "commit": f"fixture-{ceiling}", "lag_days": 0, "target": "JP-01",
        "screen": "baseline", "design": "mixed", "history_max": ceiling,
        "pcr_background": "reported_tests", "training_only": True, "synthetic": False, "tracked_changes": False,
        "local_lower_bounds": [0.0, 0.05, -18.0, -20.0],
        "local_upper_bounds": [2.0, 0.95, math.log(ceiling), 0.0],
        "binomial_origin": [0.35, 0.15, 0.28 + ceiling],
        "output_sha256": {"profiles.csv": f"fixture-{ceiling}-profiles"},
    }


def pair(index, coordinate, reasons, binomial_scores, beta_scores, *, flagged=False):
    return {
        "index": index,
        "selection_reasons": reasons,
        "fits": {
            law: {
                "coordinate": coordinate, "exact_loglikelihood": sum(scores.values()),
                "scores_by_location": scores, "concentration": "inf" if law == "binomial" else 15,
                "converged": not (flagged and law == "binomial"),
                "gradient_maximum": 1e-3 if flagged and law == "binomial" else 1e-6,
                "reports_sha256": "fixture-reports", "weekly_sha256": "fixture-weekly",
            }
            for law, scores in (("binomial", binomial_scores), ("beta_binomial", beta_scores))
        },
    }


def scored_country_pairs():
    return [
        pair(1, 0, ["coordinate=0"], {"JP-47": -13, "hhs1": -8, "hhs5": -21},
             {"JP-47": -10, "hhs1": -7, "hhs5": -14}, flagged=True),
        pair(3, 0.1, ["maximum_saved_binomial_score"], {"JP-47": -9, "hhs1": -7, "hhs5": -16},
             {"JP-47": -10, "hhs1": -7, "hhs5": -12}),
        pair(4, 0.2, ["maximum_saved_beta_binomial_score"], {"JP-47": -10, "hhs1": -6, "hhs5": -18},
             {"JP-47": -9, "hhs1": -8, "hhs5": -10}),
    ]


class OpeningScoreComparisonTests(unittest.TestCase):
    def setUp(self):
        self.wide = run_record(0.02)
        self.narrow = run_record(0.005)

    def check_settings(self):
        return matched_settings(self.wide, self.narrow, "JP-01", "baseline", 0)

    def test_records_can_refit_a_different_grid_origin_at_each_ceiling(self):
        shared = self.check_settings()
        self.assertIn("source_sha256", shared)
        self.assertIn("lag_days", shared)
        self.assertNotIn("binomial_origin", shared)
        self.assertNotIn("history_max", shared)

    def test_rejects_changes_in_fixed_settings(self):
        for field in ("seed", "weather_mean", "propagation_end", "source_sha256", "japan_nb2_shape",
                      "japan_site_adjustment", "demography_sha256"):
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, f"unmatched opening settings: {field}"):
                narrow = {**self.narrow, field: "replacement"}
                matched_settings(self.wide, narrow, "JP-01", "baseline", 0)

    def test_rejects_wrong_ceiling_and_unrelated_upper_bound_changes(self):
        self.narrow["local_upper_bounds"][2] = math.log(0.02)
        with self.assertRaisesRegex(ValueError, "opening upper bound disagrees"):
            self.check_settings()
        self.narrow["local_upper_bounds"][2] = math.log(0.005)
        self.narrow["local_upper_bounds"][3] = 0.1
        with self.assertRaisesRegex(ValueError, "non-opening local_upper_bounds"):
            self.check_settings()
        self.narrow["local_upper_bounds"][3] = 0.0
        self.narrow["local_lower_bounds"][3] = -19.0
        with self.assertRaisesRegex(ValueError, "unmatched opening settings: local_lower_bounds"):
            self.check_settings()

    def test_rejects_wrong_fold_screen_or_lag_even_if_both_records_agree(self):
        for field, replacement in (("target", "none"), ("screen", "min_100_tests"), ("lag_days", 7),
                                   ("tracked_changes", True), ("pcr_background", "other")):
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, "expected clean mixed training"):
                matched_settings({**self.wide, field: replacement}, {**self.narrow, field: replacement},
                                 "JP-01", "baseline", 0)

    def test_rejects_missing_required_settings(self):
        del self.narrow["source_sha256"]
        with self.assertRaisesRegex(ValueError, "missing settings: source_sha256"):
            self.check_settings()

    def test_reports_law_specific_maxima_and_the_regional_reduction(self):
        penalties = opening_penalties({"selected_pairs": scored_country_pairs()})
        binomial, beta = (penalties["laws"][law] for law in ("binomial", "beta_binomial"))
        self.assertEqual(binomial["maxima"][0]["index"], 3)
        self.assertEqual(beta["maxima"][0]["index"], 4)
        self.assertEqual([binomial["penalty"], beta["penalty"]], [10, 4])
        self.assertEqual(penalties["binomial_minus_beta_binomial_penalty"], 6)
        self.assertEqual(penalties["binomial_minus_beta_binomial_by_location"],
                         {"JP-47": 3, "hhs1": 2, "hhs5": 1})
        self.assertFalse(binomial["equality"]["converged"])
        self.assertEqual(binomial["equality"]["gradient_maximum"], 1e-3)

    def test_preserves_tied_maxima_without_assigning_one_regional_reduction(self):
        pairs = scored_country_pairs()
        pairs.append(pair(5, 0.3, ["maximum_saved_beta_binomial_score"],
                          {"JP-47": -10, "hhs1": -6, "hhs5": -18},
                          {"JP-47": -8, "hhs1": -8, "hhs5": -11}))
        penalties = opening_penalties({"selected_pairs": pairs})
        self.assertEqual([fit["index"] for fit in penalties["laws"]["beta_binomial"]["maxima"]], [4, 5])
        self.assertEqual(penalties["binomial_minus_beta_binomial_penalty"], 6)
        self.assertIsNone(penalties["binomial_minus_beta_binomial_by_location"])

    def test_rejects_a_disagreement_between_saved_penalty_and_location_sum(self):
        pairs = scored_country_pairs()
        pairs[1]["fits"]["binomial"]["exact_loglikelihood"] += 0.5
        with self.assertRaisesRegex(ValueError, "regional penalties do not sum"):
            opening_penalties({"selected_pairs": pairs})
