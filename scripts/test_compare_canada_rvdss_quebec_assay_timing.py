from datetime import date, timedelta
from unittest import TestCase

from compare_canada_rvdss_quebec_assay_timing import FIELDS, compare_window


class QuebecAssayTimingTests(TestCase):
    def test_common_support_and_missing_saturdays(self):
        first = date(2016, 1, 2)
        dates = tuple(first + timedelta(weeks=offset) for offset in range(8))
        provincial = {day: ((2, 4), (4, 8)) for day in dates}
        provincial[dates[3]] = ((None, None), (6, 10))
        federal = {day: (4, 8) for day in dates}
        del federal[dates[4]]
        federal[dates[6]] = (5, 10)

        rows = [dict(zip(FIELDS, row, strict=True)) for row in compare_window(dates, provincial, federal)]
        for support, week_count, centres in (
            ("shared_original", 6, {dates[1], dates[6]}),
            ("exact_federal_match", 5, {dates[1]}),
            ("inspq_only", 7, {dates[1], dates[5], dates[6]}),
        ):
            for stream, pair in (("rt_pcr", (6, 12)), ("all_assays", (12, 24))):
                pooled = [row for row in rows
                          if row["support"] == support and row["stream"] == stream and row["window_weeks"] == 3]
                self.assertEqual({row["peak_centre"] for row in pooled}, centres)
                for row in pooled:
                    self.assertEqual(row["eligible_weeks"], week_count)
                    self.assertEqual(row["eligible_centres"], len(centres))
                    self.assertEqual((row["peak_positives"], row["peak_tests"]), pair)
