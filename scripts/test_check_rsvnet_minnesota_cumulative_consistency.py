import unittest

from check_rsvnet_minnesota_cumulative_consistency import population_interval, recover_weekly_counts
from check_rsvnet_minnesota_rate_denominators import ADULTS, AGE_BANDS, AGE_PARTITIONS


class MinnesotaRsvnetCumulativeConsistencyTest(unittest.TestCase):
    def test_weekly_leaf_counts_determine_the_nested_totals(self):
        bounds = {age: ((0, 100) if age in AGE_PARTITIONS else (2, 2)) for age in AGE_BANDS}
        counts = recover_weekly_counts(bounds)
        self.assertEqual(counts[ADULTS], 14)
        self.assertEqual(counts["≥65 years"], 6)
        self.assertEqual(counts["≥75 years"], 4)
        with self.assertRaisesRegex(ValueError, "weekly sum is incompatible"):
            recover_weekly_counts({**bounds, ADULTS: (15, 16)})
        with self.assertRaisesRegex(ValueError, "expected a unique weekly count"):
            recover_weekly_counts({**bounds, "≥85 years": (1, 2)})

    def test_inverse_rounding_preserves_both_half_tenth_endpoints(self):
        self.assertEqual(population_interval(3, 38), (77923, 80000))
        self.assertEqual(population_interval(1, 2), (400000, 666666))
        self.assertEqual(population_interval(0, 1), (1, 0))
        self.assertEqual(population_interval(1, 0), (2000000, float("inf")))


if __name__ == "__main__":
    unittest.main()
