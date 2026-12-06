from datetime import date
from fractions import Fraction
import unittest

from summarize_nrevss_holiday_volume import WEEK, differences, holiday_windows, window_counts


class HolidayVolumeTests(unittest.TestCase):
    def test_windows_follow_reporting_saturdays_at_calendar_edges(self):
        windows = holiday_windows()
        self.assertEqual(len(windows["thanksgiving"]), 7)
        self.assertEqual(windows["thanksgiving"][-1][1], (date(2019, 11, 30),))
        self.assertEqual(len(windows["year_end"]), 6)
        self.assertEqual(windows["year_end"][1][1], (date(2014, 12, 27), date(2015, 1, 3)))
        self.assertEqual(windows["year_end"][-1][2], (date(2019, 1, 12), date(2019, 1, 19)))

    def test_absence_zero_and_flag_have_distinct_effects(self):
        day = date(2019, 11, 30)
        days = (day - WEEK, day, day + WEEK)
        rows = dict(zip(days, [(20, 100, 0), (20, 80, 1), (0, 100, 0)]))
        groups = {
            ("PCR", 1): rows,
            ("PCR", 2): {key: value for key, value in rows.items() if key != day},
            ("PCR", 5): {**rows, day: (0, 0, 0)},
        }
        window = [tuple((week_end,) for week_end in days)]
        complete, absent, zero = window_counts(groups, "PCR", (1, 2, 5), window)
        self.assertEqual((len(complete), absent, zero), (1, 1, 1))
        self.assertEqual(differences(complete, "total_tests", "both"), ([-20], []))
        self.assertEqual(differences(complete, "negative_tests", "both"), ([Fraction(-100, 3)], []))
        self.assertEqual(differences(complete, "negative_tests", "before"), ([-25], []))

    def test_zero_negative_reference_is_ineligible_for_that_measure(self):
        windows = [([(100, 100, 0)], [(40, 80, 0)], [(100, 100, 0)])]
        self.assertEqual(differences(windows, "negative_tests", "both"), ([], []))
        self.assertEqual(differences(windows, "total_tests", "both"), ([-20], [-20]))


if __name__ == "__main__":
    unittest.main()
