from decimal import Decimal
import unittest

from reconstruct_nrevss_pcr_dashboard_weeks import reconstruct, two_week_end_matches


class DashboardReconstructionTests(unittest.TestCase):
    pairs = ((7, 1), (11, 2), (5, 4), (13, 3), (17, 8), (9, 0), (19, 2), (3, 1), (8, 5))

    def display(self, window):
        unit = Decimal("0.0000001")
        test_mean = sum(Decimal(n) for n, _ in window) / len(window)
        rate_mean = sum(100 * Decimal(y) / n for n, y in window) / len(window)
        return test_mean.quantize(unit), rate_mean.quantize(unit)

    def rows(self):
        interior = [self.display(self.pairs[i:i + 3]) for i in range(len(self.pairs) - 2)]
        return [self.display(self.pairs[:2]), *interior, self.display(self.pairs[-2:])]

    def test_unique_integer_series_from_centered_tables(self):
        solutions, pooled_matches = reconstruct(self.rows())
        self.assertEqual(solutions, [self.pairs])
        self.assertEqual(pooled_matches, 0)

    def test_endpoint_excluded_from_inversion_but_available_for_validation(self):
        rows = self.rows()
        self.assertEqual(two_week_end_matches(rows, self.pairs),
                         {"tests_match": True, "percent_positive_matches": True})
        rows[-1] = Decimal("4.75"), Decimal("50")
        self.assertEqual(reconstruct(rows)[0], [self.pairs])
        self.assertEqual(two_week_end_matches(rows, self.pairs),
                         {"tests_match": False, "percent_positive_matches": False})

    def test_changed_interior_percentage_can_rule_out_all_solutions(self):
        rows = self.rows()
        tested, positivity = rows[2]
        rows[2] = tested, positivity + Decimal("0.00001")
        self.assertEqual(reconstruct(rows)[0], [])

    def test_interior_half_integer_mean_cannot_come_from_three_integer_counts(self):
        rows = self.rows()
        rows[1] = Decimal("7.5"), rows[1][1]
        with self.assertRaisesRegex(ValueError, "incompatible with three"):
            reconstruct(rows)
