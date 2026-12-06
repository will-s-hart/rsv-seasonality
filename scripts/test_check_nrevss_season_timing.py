import unittest
from datetime import date

from check_nrevss_season_timing import season_timing, surveillance_weeks


class SeasonTimingTests(unittest.TestCase):
    def test_uses_exact_threshold_and_ignores_isolated_weeks_for_boundaries(self):
        counts = [(positives, 100, 0) for positives in (8, 2, 3, 3, 2, 4, 5, 2, 6)]
        counts[3] = (9, 300, 1)
        self.assertEqual(season_timing(counts), (2, 0, 6))

    def test_reports_an_undefined_epidemic(self):
        with self.assertRaisesRegex(ValueError, "No pair"):
            season_timing([(3, 100, 0), (2, 100, 0), (3, 100, 0)])

    def test_2019_season_includes_weeks_through_june_2020(self):
        weeks = surveillance_weeks(2019)
        self.assertEqual((len(weeks), weeks[0], weeks[-1]), (
            52, date(2019, 7, 6), date(2020, 6, 27),
        ))


if __name__ == "__main__":
    unittest.main()
