"""Check the distinction between unavailable cells and printed zeroes and totals."""

import unittest

from check_canada_rvdss_quebec_assays import checked_inspq_counts, parse_counts


class QuebecAssayCounts(unittest.TestCase):
    def test_unavailable_and_numeric_zero_remain_distinct(self):
        self.assertEqual(parse_counts("-"), (None, None))
        self.assertEqual(parse_counts("0/0"), (0, 0))
        with self.assertRaisesRegex(ValueError, "detections exceed tests"):
            parse_counts("1/0")

    def test_inspq_group_and_province_reconciliation(self):
        methods = ["-", "0/0", "1/2"] * 6 + ["-", "0/0", "6/12"]
        totals = ["1/2"] * 6 + ["6/12"]
        groups, checked_totals = checked_inspq_counts(methods, totals)
        self.assertEqual(groups[0], [(None, None), (0, 0), (1, 2)])
        self.assertEqual(checked_totals[-1], (6, 12))

        with self.assertRaisesRegex(ValueError, "printed group total"):
            checked_inspq_counts(methods, ["1/3", *totals[1:]])
        with self.assertRaisesRegex(ValueError, "printed province counts"):
            checked_inspq_counts([*methods[:-1], "5/12"], [*totals[:-1], "5/12"])


if __name__ == "__main__":
    unittest.main()
