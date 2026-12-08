import csv
from itertools import product
from pathlib import Path
import tempfile
import unittest

from synthetic_us_opening_grid_inputs import (
    GROUP_FIELDS, LOCATIONS, STATE_FIELDS, read_grid, read_intercepts,
)


class OpeningGridInputsTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        directory = Path(temporary.name)
        self.trajectory = directory / "grid.csv"
        self.controls = directory / "run.toml"
        self.controls.write_text("intercept_grid = [0.1823215567939546, 0.9932517730102834]\nsynthetic = true\n")
        self.week = "2013-01-06"
        self.weeks = {location: [(self.week, "train", 1, 100)] for location in LOCATIONS}
        self.intercepts = (0.1823215568, 0.993251773)
        candidates = ((-0.125, -0.125), (-0.25, 0), (0, -0.25))
        native = product((0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9), (1e-6, 1e-5, 1e-4, 1e-3, 5e-3))
        rules = {"reference": ((0.45, 1e-5),), "native_fit": tuple(native)}
        self.rows = [(
            location, *candidate, rule, *state, intercept, 0.01, 0.02,
        ) for location, candidate, (rule, states) in product(LOCATIONS, candidates, rules.items())
          for state, intercept in product(states, self.intercepts)]

    def write_grid(self, rows):
        with self.trajectory.open("w", newline="") as target:
            writer = csv.writer(target)
            writer.writerow((*GROUP_FIELDS, *STATE_FIELDS, self.week))
            writer.writerows(rows)

    def test_intact_export_matches_written_precision(self):
        self.write_grid(self.rows)
        intercepts = read_intercepts(self.controls)
        self.assertEqual(intercepts, self.intercepts)
        groups = read_grid(self.trajectory, self.weeks, intercepts)
        self.assertEqual(len(groups), 12)
        self.assertEqual(sorted(len(rows) for _, rows in groups), [2] * 6 + [80] * 6)

    def test_rejects_export_truncated_in_final_group(self):
        self.write_grid(self.rows[:-79])
        with self.assertRaisesRegex(ValueError, "missing 79 expected state"):
            read_grid(self.trajectory, self.weeks, self.intercepts)

    def test_rejects_duplicate_even_when_row_count_matches(self):
        self.write_grid([*self.rows[:-1], self.rows[-2]])
        with self.assertRaisesRegex(ValueError, "duplicate state"):
            read_grid(self.trajectory, self.weeks, self.intercepts)

    def test_rejects_unexpected_candidate_even_when_group_count_matches(self):
        self.write_grid([*self.rows[:-80], *((row[0], 0.1, *row[2:]) for row in self.rows[-80:])])
        with self.assertRaisesRegex(ValueError, "unexpected trajectory group"):
            read_grid(self.trajectory, self.weeks, self.intercepts)

    def test_rejects_rows_outside_declared_intercept_grid(self):
        self.write_grid(self.rows)
        with self.assertRaisesRegex(ValueError, "unexpected or duplicate state"):
            read_grid(self.trajectory, self.weeks, (self.intercepts[0], 0.9))


if __name__ == "__main__":
    unittest.main()
