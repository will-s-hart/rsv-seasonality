from datetime import date, timedelta
import unittest

from audit_nrevss_pcr_cutoff_disagreement import compare_weekly_tests
from check_nrevss_hhs_pcr_weekly_bounds import count_bounds


class CutoffDisagreementTests(unittest.TestCase):
    def setUp(self):
        self.days = [date(2019, 11, 2) + timedelta(weeks=i) for i in range(5)]
        self.bounds = count_bounds([3, 3, 3])

    def test_joint_offsets_can_force_differences_within_each_weekly_bound(self):
        result = compare_weekly_tests(self.days, self.bounds, dict.fromkeys(self.days, 2))
        self.assertEqual(result["individually_incompatible_weeks"], [])
        self.assertEqual(result["minimum_different_weeks"], 3)
        self.assertTrue(result["chart_can_be_at_most_comparison_on_all_weeks"])
        self.assertFalse(result["chart_can_be_at_least_comparison_on_all_weeks"])

    def test_sparse_comparison_can_target_one_or_two_phases(self):
        reference = {self.days[1]: 1, self.days[4]: 1, self.days[2]: 2}
        result = compare_weekly_tests(self.days, self.bounds, reference)
        self.assertEqual(result["common_weeks"], 3)
        self.assertEqual(result["minimum_different_weeks"], 0)
        self.assertEqual(result["one_minimum_witness_offsets"], (0, 1, 2))
        result = compare_weekly_tests(self.days, self.bounds, {self.days[4]: 2})
        self.assertEqual(result["minimum_different_weeks"], 0)
        self.assertEqual(result["one_minimum_witness_offsets"], (0, 2, 1))

    def test_comparison_can_require_a_difference_in_each_direction(self):
        reference = dict(zip(self.days, [1, 0, 1, 3, 0], strict=True))
        result = compare_weekly_tests(self.days, self.bounds, reference)
        self.assertEqual(result["minimum_different_weeks"], 2)
        self.assertFalse(result["chart_can_be_at_most_comparison_on_all_weeks"])
        self.assertFalse(result["chart_can_be_at_least_comparison_on_all_weeks"])


if __name__ == "__main__":
    unittest.main()
