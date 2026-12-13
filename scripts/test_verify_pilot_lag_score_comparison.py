import unittest

from check_pilot_profile_score_provenance import LAWS
from verify_pilot_lag_score_comparison import (
    REQUIRED_COMMON_FIELDS,
    compare_selected_scores,
    matched_settings,
)


def run_record(lag):
    return {
        **dict.fromkeys(REQUIRED_COMMON_FIELDS, "shared fixture setting"),
        "commit": f"fixture-lag-{lag}", "lag_days": lag, "target": "none",
        "screen": "baseline", "design": "mixed", "history_max": 0.02,
        "training_only": True, "synthetic": False, "tracked_changes": False,
        "output_sha256": {"profiles.csv": f"fixture-lag-{lag}-profiles"},
    }


def pair(path, index, coordinate, rms, reasons, scores, flagged=False):
    return {
        "path": path,
        "index": index,
        "selection_reasons": reasons,
        "fits": {
            law: {
                "coordinate": coordinate,
                "signed_rms_from_binomial_origin": rms,
                "scores_by_location": scores,
                "exact_loglikelihood": sum(scores.values()),
                "concentration": "inf" if law == "binomial" else 12,
                "converged": not (flagged and law == "binomial"),
                "gradient_maximum": 0.001 if flagged and law == "binomial" else 1e-6,
                "reports_sha256": "fixture-reports",
                "weekly_sha256": "fixture-weekly",
            }
            for law in LAWS
        },
    }


class LagScoreComparisonTests(unittest.TestCase):
    def test_different_record_commits_and_lag_geometry_can_share_input_settings(self):
        zero, seven = run_record(0), run_record(7)
        zero["weak_direction"] = [0, 0, 1]
        seven["weak_direction"] = [0, 1, 0]
        self.assertEqual(matched_settings(zero, seven), sorted(REQUIRED_COMMON_FIELDS))

    def test_rejects_different_fixed_settings(self):
        for field in ("script_sha256", "propagation_end", "weather_mean", "seed", "immunity_time_days"):
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, f"unmatched lag settings: {field}"):
                matched_settings(run_record(0), {**run_record(7), field: "replacement"})

    def test_rejects_missing_settings_and_reordered_lags(self):
        seven = run_record(7)
        del seven["optimizer"]
        with self.assertRaisesRegex(ValueError, "missing settings: optimizer"):
            matched_settings(run_record(0), seven)
        with self.assertRaisesRegex(ValueError, "expected lag_days=0"):
            matched_settings(run_record(7), run_record(0))

    def test_compares_diagnostic_roles_across_distinct_indices_and_coordinates(self):
        maxima = [f"maximum_saved_{law}_score" for law in LAWS]
        zero = {"lag_days": 0, "selected_pairs": [
            pair("weak", 2, 1.2, 0, ["signed_rms_from_binomial_origin=0"], {"JP-01": -9, "hhs1": -13}),
            pair("country", 1, 0, -0.04, ["coordinate=0"], {"JP-01": -12, "hhs1": -15}),
            pair("country", 3, 0.2, 0, maxima, {"JP-01": -9, "hhs1": -13}),
        ]}
        seven = {"lag_days": 7, "selected_pairs": [
            pair("weak", 3, 1.4, 0, ["signed_rms_from_binomial_origin=0"], {"JP-01": -11, "hhs1": -12}),
            pair("country", 2, 0, -0.06, ["coordinate=0"], {"JP-01": -15, "hhs1": -14}, flagged=True),
            pair("country", 4, 0.3, 0, maxima, {"JP-01": -11, "hhs1": -12}),
        ]}
        comparison = compare_selected_scores(zero, seven)
        origin = comparison["weak_axis_origin"]["beta_binomial"]
        self.assertEqual([origin[key]["coordinate"] for key in ("lag_zero", "lag_seven")], [1.2, 1.4])
        self.assertEqual(origin["lag_seven_minus_zero"]["scores_by_location"], {"JP-01": -2, "hhs1": 1})
        self.assertEqual(origin["lag_seven_minus_zero"]["total"], -1)
        equality = comparison["country_equality"]["binomial"]
        self.assertEqual(equality["lag_seven"]["index"], 2)
        self.assertFalse(equality["lag_seven"]["converged"])
        self.assertEqual(equality["lag_seven_minus_zero"]["total"], -2)
        self.assertEqual(comparison["country_grid_maximum"]["binomial"]["lag_seven"]["index"], 4)
