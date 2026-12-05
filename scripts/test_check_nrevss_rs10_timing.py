from datetime import date, timedelta
import unittest

from check_nrevss_rs10_timing import centered_timing


class CenteredTimingTests(unittest.TestCase):
    def setUp(self):
        self.first = date(2020, 1, 4)
        self.week = timedelta(days=7)
        self.series = [1, 1, 1, 1, 1, 3, 9, 20, 30, 40, 38, 25, 10, 3, 1, 1, 1, 1, 1]
        self.last = self.first + (len(self.series) - 1) * self.week

    def observations(self, scale=1):
        return {self.first + i * self.week: scale * n for i, n in enumerate(self.series)}

    def test_onset_is_second_qualifying_increase_and_offset_is_last_exceedance(self):
        expected = date(2020, 2, 1), date(2020, 3, 7), date(2020, 4, 11)
        self.assertEqual(centered_timing(self.observations(), self.first, self.last), expected)
        self.assertEqual(centered_timing(self.observations(7), self.first, self.last), expected)

    def test_within_season_window_ignores_adjacent_detections(self):
        observations = self.observations()
        observations[self.first - self.week] = 300
        observations[self.last + self.week] = 300
        self.assertEqual(centered_timing(observations, self.first, self.last),
                         centered_timing(self.observations(), self.first, self.last))

    def test_flat_series_has_no_onset(self):
        observations = dict.fromkeys(self.observations(), 1)
        with self.assertRaisesRegex(ValueError, "no two consecutive qualifying slopes"):
            centered_timing(observations, self.first, self.last)


if __name__ == "__main__":
    unittest.main()
