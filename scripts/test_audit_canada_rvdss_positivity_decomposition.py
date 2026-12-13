from fractions import Fraction
import unittest

from audit_canada_rvdss_positivity_decomposition import REMAINDER, TOTAL, decompose, pool_groups, weekly_groups


class CanadianPositivityDecompositionTests(unittest.TestCase):
    def test_share_and_positivity_effects_add_to_pooled_change(self):
        before = weekly_groups((40, 100), {"reported": (10, 40)})
        after = weekly_groups((25, 100), {"reported": (15, 60)})
        terms = decompose(before, after)
        self.assertEqual(terms["reporting_label", "reported"], (Fraction(1, 20), 0, Fraction(1, 20)))
        self.assertEqual(terms[TOTAL], (Fraction(-1, 40), Fraction(-1, 8), Fraction(-3, 20)))
        self.assertEqual(decompose(after, before)[TOTAL], tuple(-term for term in terms[TOTAL]))

    def test_zero_test_week_remainder_can_be_pooled(self):
        zero = weekly_groups((10, 40), {"reported": (10, 40)})
        positive = weekly_groups((14, 40), {"reported": (10, 30)})
        self.assertEqual(zero[REMAINDER], (0, 0))
        self.assertEqual(pool_groups([zero, positive])[REMAINDER], (4, 10))

    def test_incompatible_weekly_remainders_fail(self):
        for selected in ((11, 20), (1, 40), (10, 41)):
            with self.subTest(selected=selected), self.assertRaisesRegex(ValueError, "exceed the provincial"):
                weekly_groups((10, 40), {"reported": selected})
