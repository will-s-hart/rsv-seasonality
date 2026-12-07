from datetime import date
import unittest

from check_japan_paired_reporting_vintages import PairedWeek, SUMMARY_COLUMNS, summarize


class PairedVintageTests(unittest.TestCase):
    def test_rate_bounds_pair_counts_with_exposure_from_the_same_vintage(self):
        common = ("47", "2019-W01", date(2018, 12, 31), date(2019, 1, 6),
                  date(2019, 1, 10), date(2019, 1, 15), "holdout", "assigned", False)
        weeks = [PairedWeek(*common, 145, 32, 33, 145, 34)]
        result = dict(zip(SUMMARY_COLUMNS, next(summarize(weeks))))
        self.assertAlmostEqual(result["archived_rate_min_per_100"], 14500 / 33)
        self.assertAlmostEqual(result["archived_rate_max_per_100"], 14500 / 32)
        self.assertAlmostEqual(result["archived_cases_final_sites_per_100"], 14500 / 34)
        self.assertAlmostEqual(result["final_rate_per_100"], 14500 / 34)
        self.assertEqual(result["changed_notification_weeks"], 0)
        self.assertEqual(result["final_sites_outside_archive_interval_weeks"], 1)
        self.assertEqual(result["late_posting_weeks"], 0)


if __name__ == "__main__":
    unittest.main()
