import unittest

from profile_synthetic_us_opening_concentration import LocalFit, concentration_grid, select_concentration


class SharedConcentrationTests(unittest.TestCase):
    def test_selects_compromise_from_pooled_training(self):
        fits = {
            None: {"north": LocalFit(0, 0, -40), "midwest": LocalFit(5, 0, -40)},
            20: {"north": LocalFit(1, 0, -10), "midwest": LocalFit(6, 0, -30)},
            350: {"north": LocalFit(2, 0, -14), "midwest": LocalFit(7, 0, -14)},
            1000: {"north": LocalFit(3, 0, -30), "midwest": LocalFit(8, 0, -10)},
        }
        self.assertEqual(select_concentration(fits), 350)

    def test_prefers_binomial_limit_when_numerically_tied(self):
        fits = {
            None: {"north": LocalFit(0, 0, -40), "midwest": LocalFit(5, 0, -40)},
            1e6: {"north": LocalFit(2, 0, -40 + 5e-7), "midwest": LocalFit(7, 0, -40)},
        }
        self.assertIsNone(select_concentration(fits))

    def test_grid_includes_both_endpoints_and_reference_laws(self):
        grid = concentration_grid(21)
        self.assertIsNone(grid[0])
        self.assertEqual(grid[1], 20)
        self.assertIn(350, grid)
        self.assertEqual(grid[-1], 1e6)
        self.assertEqual(len(grid), 23)
        self.assertEqual(sorted(set(grid[1:])), list(grid[1:]))
        with self.assertRaisesRegex(ValueError, "at least two"):
            concentration_grid(1)


if __name__ == "__main__":
    unittest.main()
