import unittest

from check_japan_preliminary_sentinel_sites import parse_pair, site_bounds


class PreliminarySiteBoundsTests(unittest.TestCase):
    def test_rates_can_omit_trailing_zeros(self):
        self.assertEqual(parse_pair("42", "0.3", "row"), (42, 30))
        self.assertEqual(parse_pair("420", "3", "row"), (420, 300))
        self.assertEqual(parse_pair("420", "3.00", "row"), (420, 300))
        self.assertIsNone(parse_pair("-", "-", "row"))

    def test_dash_and_unpublished_values_do_not_become_zero(self):
        for count, rate in [("-", "0.00"), ("0", ""), ("1", "0.025")]:
            with self.subTest(count=count, rate=rate):
                with self.assertRaises(ValueError):
                    parse_pair(count, rate, "row")

    def test_exact_half_hundredth_allows_either_rounding(self):
        self.assertEqual(site_bounds([(25, 62)], "row"), (40, 40))
        self.assertEqual(site_bounds([(25, 63)], "row"), (40, 40))

    def test_joint_constraints_resolve_single_site_count(self):
        self.assertEqual(site_bounds([(43, 30)], "row"), (141, 145))
        self.assertEqual(site_bounds([(43, 30), (203, 142), (231, 162)], "row"), (143, 143))

    def test_zero_rate_can_limit_minimum(self):
        self.assertEqual(site_bounds([(1, 0), (41, 20)], "row"), (200, 210))

    def test_rejects_incompatible_or_unbounded_ranges(self):
        for pairs in ([(25, 63), (26, 10)], [(1, 0)]):
            with self.subTest(pairs=pairs):
                with self.assertRaisesRegex(ValueError, "finite nonempty"):
                    site_bounds(pairs, "row")


if __name__ == "__main__":
    unittest.main()
