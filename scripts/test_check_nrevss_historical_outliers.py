from datetime import date
import unittest
from unittest.mock import patch

from check_nrevss_historical_outliers import TRAINING_FIELDS, pilot_training_rows, three_sigma_flags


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

    def test_pilot_training_references_clip_cutoff_and_keep_native_keys(self):
        cutoff = date(2016, 12, 31)

        def parse(source, *, week_ends, require_positive_pcr_tests):
            self.assertEqual((min(week_ends), max(week_ends)), (date(2012, 7, 7), cutoff))
            self.assertFalse(require_positive_pcr_tests)
            counts = {day: (80 if day == cutoff else 10, 100, 0) for day in week_ends}
            return {("PCR", 1): counts, ("PCR", 5): counts}, dict.fromkeys(week_ends, "week"), None

        with patch("check_nrevss_historical_outliers.surveillance.parse_nrevss", side_effect=parse):
            rows = [dict(zip(TRAINING_FIELDS, row, strict=True)) for row in pilot_training_rows([])]

        self.assertEqual(len(rows), 416)
        self.assertEqual(rows[0]["week_start"], date(2013, 1, 6))
        self.assertEqual((rows[0]["cutoff_reference_weeks"], rows[0]["training_reference_weeks"]), (52, 25))
        last = [row for row in rows if row["week_end"] == cutoff]
        self.assertEqual([row["hhs_region"] for row in last], [1, 5])
        for row in last:
            self.assertEqual((row["cutoff_reference_weeks"], row["training_reference_weeks"]), (26, 26))
            self.assertEqual((row["source_flag"], row["cutoff_tests_flag"], row["cutoff_detections_flag"]), (0, 0, 1))


if __name__ == "__main__":
    unittest.main()
