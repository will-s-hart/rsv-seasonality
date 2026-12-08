import unittest

from check_nrevss_historical_outliers import three_sigma_flags


class HistoricalOutlierTests(unittest.TestCase):
    def test_three_sample_standard_deviations_is_not_a_breach(self):
        values = [0] * 9 + [1, 10]
        self.assertEqual(three_sigma_flags(values), [0] * 11)
        self.assertEqual(three_sigma_flags(values, sample=False), [0] * 10 + [1])

    def test_two_sided_rule_catches_below_average_outlier(self):
        values = [10] * 11 + [0]
        self.assertEqual(three_sigma_flags(values), [0] * 11 + [1])
        self.assertEqual(three_sigma_flags(values, two_sided=False), [0] * 12)

    def test_constant_counts_have_no_breach(self):
        self.assertEqual(three_sigma_flags([10] * 12), [0] * 12)


if __name__ == "__main__":
    unittest.main()
