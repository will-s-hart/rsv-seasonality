import unittest
from unittest.mock import patch

from compare_pilot_pcr_score_laws import BETA_BINOMIAL, BINOMIAL, score_change, score_matrix


class PCRScoreLawsTests(unittest.TestCase):
    def test_decomposition_keeps_both_orders_and_their_average(self):
        change = score_change({
            BINOMIAL: {BINOMIAL: 10, BETA_BINOMIAL: 6},
            BETA_BINOMIAL: {BINOMIAL: 8, BETA_BINOMIAL: 7},
        })
        self.assertEqual(change["law_first"], {"law": -4, "predictions": 1})
        self.assertEqual(change["predictions_first"], {"law": -1, "predictions": -2})
        self.assertEqual(change["average"], {"law": -2.5, "predictions": -0.5})
        for order in ("law_first", "predictions_first", "average"):
            self.assertEqual(sum(change[order].values()), change["beta_binomial_minus_binomial"])

    @patch("compare_pilot_pcr_score_laws.off_diagonal_scores")
    def test_scores_cross_only_the_us_law_with_the_same_finite_concentration(self, cross):
        cross.side_effect = [{"hhs1": -5, "hhs5": -6}, {"hhs1": -7, "hhs5": -8}]
        fits = {
            BINOMIAL: {"scores_by_location": {"hhs1": -12, "hhs5": -14, "JP-01": -24}},
            BETA_BINOMIAL: {"scores_by_location": {"hhs1": -9, "hhs5": -10, "JP-01": -21}},
        }
        result = score_matrix(None, fits, 40)
        self.assertEqual([call.args[1:] for call in cross.call_args_list], [
            (fits[BINOMIAL], 40), (fits[BETA_BINOMIAL], float("inf")),
        ])
        self.assertEqual(result["JP-01"], {
            BINOMIAL: {BINOMIAL: -24, BETA_BINOMIAL: -24},
            BETA_BINOMIAL: {BINOMIAL: -21, BETA_BINOMIAL: -21},
        })
        self.assertEqual(result["hhs5"], {
            BINOMIAL: {BINOMIAL: -14, BETA_BINOMIAL: -6},
            BETA_BINOMIAL: {BINOMIAL: -8, BETA_BINOMIAL: -10},
        })
