import unittest

from check_rsvnet_minnesota_rate_denominators import (
    ADULTS, AGE_BANDS, count_interval, partition_interval,
)


class RateDenominatorTests(unittest.TestCase):
    def test_zero_is_nonnegative(self):
        self.assertEqual(count_interval(0, 2_000_000), (0, 1))

    def test_exact_half_tenth_allows_both_tie_directions(self):
        self.assertEqual(count_interval(1, 2_000_000), (1, 3))
        self.assertEqual(count_interval(2, 2_000_000), (3, 5))

    def test_both_sides_of_rounding_boundary(self):
        self.assertEqual(count_interval(39, 415_598), (17, 16))
        self.assertEqual(count_interval(38, 415_598), (16, 16))

    def test_nested_age_groups_must_share_a_weekly_total(self):
        bounds = dict.fromkeys(AGE_BANDS, (1, 10))
        bounds["75-84 years"] = (3, 3)
        bounds["≥85 years"] = (2, 2)
        self.assertEqual(partition_interval(bounds, "≥75 years"), (5, 5))
        self.assertEqual(partition_interval(bounds, ADULTS), (10, 10))
        bounds["≥75 years"] = (3, 4)
        self.assertGreater(*partition_interval(bounds, ADULTS))
