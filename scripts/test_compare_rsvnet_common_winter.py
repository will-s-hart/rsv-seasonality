import csv
from datetime import timedelta
from decimal import Decimal
from io import StringIO
import unittest

from compare_rsvnet_common_winter import (
    AGE_GROUPS, FIRST_END, LAST_END, SITE_REGIONS, SOURCE_FILTERS, WEEK_ENDS,
    compare_pair, compare_winter, read_observed_rates,
)


class CommonWinterTests(unittest.TestCase):
    def test_exact_peaks_all_ties_and_edge(self):
        admissions = dict.fromkeys(WEEK_ENDS, [Decimal("0")])
        admissions[FIRST_END] = [Decimal("2.100")]
        admissions[WEEK_ENDS[7]] = [Decimal("2.10")]
        pcr = dict.fromkeys(WEEK_ENDS, (0, 10, 0))
        pcr[WEEK_ENDS[2]] = 1, 3, 1
        pcr[WEEK_ENDS[4]] = 2, 6, 0
        pcr[WEEK_ENDS[5]] = 333, 1000, 0

        result = compare_pair(admissions, pcr)

        self.assertEqual(result["status"], "boundary_limited")
        self.assertEqual(result["rsvnet_peak_weeks"], [FIRST_END, WEEK_ENDS[7]])
        self.assertEqual(result["rsvnet_edge_peaks"], [FIRST_END])
        self.assertEqual(result["pcr_peak_weeks"], [WEEK_ENDS[2], WEEK_ENDS[4]])
        self.assertEqual(result["pcr_flagged_weeks"], [WEEK_ENDS[2]])
        self.assertEqual(result["earliest_peak_difference_weeks"], -2)
        self.assertEqual(result["min_peak_difference_weeks"], -4)
        self.assertEqual(result["max_peak_difference_weeks"], 5)

    def test_missing_duplicate_invalid_and_flat_series_remain_distinct(self):
        admissions = dict.fromkeys(WEEK_ENDS, [Decimal(0)])
        pcr = dict.fromkeys(WEEK_ENDS, (0, 10, 0))
        flat = compare_pair(admissions, pcr)
        self.assertEqual(flat["status"], "flat_series")
        self.assertEqual(flat["issues"], [])
        self.assertEqual(flat["rsvnet_peak_weeks"], [])
        self.assertEqual(flat["pcr_peak_weeks"], [])

        del admissions[WEEK_ENDS[0]]
        admissions[WEEK_ENDS[1]] = [None]
        admissions[WEEK_ENDS[2]] = [Decimal(0), Decimal(0)]
        del pcr[WEEK_ENDS[3]]
        pcr[WEEK_ENDS[4]] = (1, 0, 0)
        result = compare_pair(admissions, pcr)
        self.assertEqual(result["status"], "unavailable")
        self.assertEqual([(issue["week_end"], issue["reason"]) for issue in result["issues"]], list(zip(
            WEEK_ENDS[:5], ("missing_rate", "invalid_rate", "duplicate_rate", "missing_pair", "invalid_pair"))))

    def test_prespecified_site_age_and_calendar_filter(self):
        source = StringIO(newline="")
        writer = csv.DictWriter(source, fieldnames=(*SOURCE_FILTERS, "site_name", "state", "age_category",
                                                   "date", "estimate"))
        writer.writeheader()
        expected_ends = [FIRST_END - timedelta(weeks=1), *WEEK_ENDS, LAST_END + timedelta(weeks=1)]
        for site in SITE_REGIONS:
            for age in AGE_GROUPS:
                for end in reversed(expected_ends):
                    row = {**SOURCE_FILTERS, "site_name": site, "state": site, "age_category": age,
                           "date": end.isoformat(), "estimate": "999" if end not in WEEK_ENDS else "0"}
                    if end == WEEK_ENDS[8]:
                        row["estimate"] = "0.7"
                    if site == "MI" and age == AGE_GROUPS[0] and end == WEEK_ENDS[6]:
                        row["estimate"] = "Inf"
                    writer.writerow(row)
                    writer.writerow({**row, "estimate": "999", "rate_type": "Adjusted"})

        pcr = dict.fromkeys(WEEK_ENDS, (0, 9, 0))
        pcr[WEEK_ENDS[9]] = 2, 9, 0
        groups = {("PCR", 1): pcr, ("PCR", 5): pcr}
        pairs = compare_winter(read_observed_rates(source.getvalue().encode()), groups)
        self.assertEqual(len(WEEK_ENDS), 29)
        self.assertEqual(len(pairs), 12)
        self.assertEqual(sum(pair["primary_age"] for pair in pairs), 3)
        self.assertEqual([(pair["site"], pair["hhs_region"], pair["status"]) for pair in pairs if pair["issues"]],
                         [("MI", 5, "unavailable")])
        self.assertEqual({pair["earliest_peak_difference_weeks"] for pair in pairs if not pair["issues"]}, {-1})


if __name__ == "__main__":
    unittest.main()
