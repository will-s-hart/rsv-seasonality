from decimal import Decimal
from itertools import product
import unittest

from check_nrevss_hhs_pcr_weekly_bounds import count_bounds, interior_test_sums


class PCRWeeklyBoundsTest(unittest.TestCase):
    def test_integer_bounds_match_exhaustive_count_assignments(self):
        sums = [3, 4, 5]
        compatible = [
            series for series in product(range(6), repeat=5)
            if [sum(series[index:index + 3]) for index in range(3)] == sums
        ]
        expected = [(min(column), max(column)) for column in zip(*compatible)]
        self.assertEqual(count_bounds(sums), expected)

    def test_uses_only_centered_labels_with_integer_sum_compatibility(self):
        labels = list(map(Decimal, ["11.5", "0.7", "4.3", "7.5"]))
        self.assertEqual(interior_test_sums(labels), [2, 13])
        labels[2] = Decimal("4.5")
        with self.assertRaisesRegex(ValueError, "three integer counts"):
            interior_test_sums(labels)

    def test_rejects_inconsistent_nonnegative_counts(self):
        with self.assertRaisesRegex(ValueError, "nonnegative weekly counts"):
            count_bounds([0, 5, 0])


if __name__ == "__main__":
    unittest.main()
