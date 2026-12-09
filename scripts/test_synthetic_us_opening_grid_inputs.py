import csv
from itertools import product
from pathlib import Path
import tempfile
import unittest

from synthetic_us_opening_grid_inputs import (
    GROUP_FIELDS, LOCATIONS, STATE_FIELDS, WEIGHT_PAIRS, read_grid, read_grid_controls,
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
        intercepts, pairs = read_grid_controls(self.controls, "20261202")
        self.assertEqual(intercepts, self.intercepts)
        self.assertEqual(pairs, WEIGHT_PAIRS)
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

    def test_full_readout_controls_require_every_candidate_for_the_seed(self):
        full_pairs = (*WEIGHT_PAIRS, *((value / 23, -0.2) for value in range(20)))
        with self.controls.open("a") as controls:
            controls.write(f"[seed_weight_pairs]\n20261202 = {[list(pair) for pair in full_pairs]}\n")
        intercepts, pairs = read_grid_controls(self.controls, "20261202")
        anchor_rows = [row for row in self.rows if row[1:3] == WEIGHT_PAIRS[0]]
        extra_rows = [(row[0], *pair, *row[3:]) for pair in pairs[3:] for row in anchor_rows]
        self.write_grid([*self.rows, *extra_rows])
        self.assertEqual(len(read_grid(self.trajectory, self.weeks, intercepts, pairs)), 92)
        self.write_grid([*self.rows, *extra_rows[:-1]])
        with self.assertRaisesRegex(ValueError, "missing 1 expected state"):
            read_grid(self.trajectory, self.weeks, intercepts, pairs)
        with self.assertRaisesRegex(ValueError, "expected 23 finite readout pairs for seed 20261203"):
            read_grid_controls(self.controls, "20261203")


if __name__ == "__main__":
    unittest.main()
