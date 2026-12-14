from datetime import date, timedelta
from decimal import Decimal
from itertools import product
import unittest

from audit_nrevss_pcr_dashboard_vintage_overlap import chart_counts, compare


class DashboardVintageOverlapTests(unittest.TestCase):
    def setUp(self):
        self.days = [date(2019, 10, 19) + timedelta(weeks=i) for i in range(7)]

    def check_against_enumeration(self, earlier_days, later_days, earlier_total, later_total):
        def candidates(days, sum_of_three):
            for start in product(range(sum_of_three + 1), repeat=3):
                if sum(start) == sum_of_three:
                    yield {day: start[i % 3] for i, day in enumerate(days)}

        earlier_label = (Decimal(earlier_total) / 3).quantize(Decimal("0.1"))
        later_label = (Decimal(later_total) / 3).quantize(Decimal("0.1"))
        earlier = chart_counts(dict.fromkeys(earlier_days, (earlier_label, None)), False)
        later = chart_counts(dict.fromkeys(later_days, (later_label, None)), False)
        shared = sorted(set(earlier_days) & set(later_days))
        mismatch_sets = [
            [day for day in shared if left[day] != right[day]]
            for left, right in product(candidates(earlier_days, earlier_total),
                                       candidates(later_days, later_total))
        ]
        result = compare(earlier, later)
        self.assertEqual(result["minimum_different_weeks"], min(map(len, mismatch_sets)))
        possible_first = max(mismatches[0] for mismatches in mismatch_sets) if all(mismatch_sets) else None
        expected_first = possible_first.isoformat() if possible_first else None
        self.assertEqual(result["latest_guaranteed_date_of_first_difference"], expected_first)

    def test_alignment_on_a_shifted_window_matches_exhaustive_comparison(self):
        for earlier_total, later_total in ((3, 3), (3, 5), (0, 2), (4, 1)):
            with self.subTest(earlier_total=earlier_total, later_total=later_total):
                self.check_against_enumeration(self.days[:-1], self.days[1:], earlier_total, later_total)

    def test_right_edge_tightens_the_correct_weekly_phase(self):
        labels = dict.fromkeys(self.days[:6], (Decimal(2), None))
        labels[self.days[5]] = (Decimal("1.5"), None)
        bounds = chart_counts(labels, True)
        self.assertEqual(bounds.interval(self.days[0]), [3, 3])
        self.assertEqual(bounds.interval(self.days[5]), [0, 3])
        self.assertEqual(chart_counts(labels, False).interval(self.days[5]), [0, 6])

    def test_incompatible_right_edge_fails(self):
        labels = dict.fromkeys(self.days[:6], (Decimal(2), None))
        labels[self.days[5]] = (Decimal("3.5"), None)
        with self.assertRaisesRegex(ValueError, "incompatible with the interior sums"):
            chart_counts(labels, True)


if __name__ == "__main__":
    unittest.main()
