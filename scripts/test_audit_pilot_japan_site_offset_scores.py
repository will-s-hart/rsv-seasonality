import math
import unittest

from audit_pilot_japan_site_offset_scores import compare_fit, fit_reporting_level, score
from verify_pilot_japan_profile_scores import REPORT_FIELDS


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

    def test_saved_reports_keep_the_all_location_target_and_replay_the_archived_counts(self):
        keys = [(location, "2013-01-07", "2013-01-13") for location in ("JP-01", "JP-47")]
        expected = {key: {"denominator_kind": "paediatric_sentinel_sites", "denominator": "5", "count": "10"}
                    for key in keys}
        stored_mass = score([(10, 10.0)], 15.0, 0.0)
        content = ("\n".join([",".join(REPORT_FIELDS),
                              *(f"none,{','.join(key)},5,10,10,{stored_mass}" for key in keys)]) + "\n").encode()
        offsets = dict.fromkeys(keys, 1.0)
        levels = dict.fromkeys(("JP-01", "JP-47"), -2.0)
        stored_total = stored_mass * len(keys)
        original, error = compare_fit(content, "reports.csv", expected, offsets, 15.0,
                                      levels, -4.0, 0.0, stored_total)
        self.assertLess(error, 1e-12)
        self.assertAlmostEqual(original["JP-01"]["refit_offset_minus_saved_baseline"], 0, places=12)
        archived = {keys[0]: (20, 1.0), keys[1]: (10, 1.0)}
        comparison, _ = compare_fit(content, "reports.csv", expected, offsets, 15.0,
                                    levels, -4.0, 0.0, stored_total, archived=archived)
        self.assertAlmostEqual(comparison["JP-01"]["archived_pair_log_level_change"], math.log(2), places=12)
        self.assertAlmostEqual(comparison["JP-47"]["archived_pair_log_level_change"], 0, places=12)
        with self.assertRaisesRegex(ValueError, "unexpected training interval"):
            compare_fit(content.replace(b"none,", b"JP-47,"), "reports.csv", expected, offsets, 15.0,
                        levels, -4.0, 0.0, stored_total)


if __name__ == "__main__":
    unittest.main()
