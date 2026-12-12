import math
import unittest

from audit_pilot_japan_site_offset_scores import fit_reporting_level, score


class PilotJapanReportingLevelTest(unittest.TestCase):
    def test_equal_means_fit_the_average_count(self):
        weeks = [(3, 10.0), (5, 10.0), (7, 10.0)]
        level = fit_reporting_level(weeks, 15.0, -2.0, 2.0)
        self.assertAlmostEqual(level, math.log(0.5), places=14)
        for nearby in (-0.001, 0.001):
            self.assertGreater(score(weeks, 15.0, level), score(weeks, 15.0, level + nearby))

    def test_constant_site_multiplier_is_absorbed_by_refitting_the_level(self):
        weeks = [(1, 2.0), (12, 8.0), (72, 32.0)]
        shifted = [(count, 1.25 * mean) for count, mean in weeks]
        baseline_level = fit_reporting_level(weeks, 15.0, -2.0, 2.0)
        shifted_level = fit_reporting_level(shifted, 15.0, -2.0, 2.0)
        self.assertAlmostEqual(shifted_level + math.log(1.25), baseline_level, places=14)
        self.assertAlmostEqual(score(shifted, 15.0, shifted_level), score(weeks, 15.0, baseline_level), places=12)

    def test_optimum_keeps_the_recorded_reporting_bounds(self):
        self.assertEqual(fit_reporting_level([(0, 10.0)], 15.0, -2.0, 2.0), -2.0)
        self.assertEqual(fit_reporting_level([(100, 10.0)], 15.0, -2.0, 2.0), 2.0)


if __name__ == "__main__":
    unittest.main()
