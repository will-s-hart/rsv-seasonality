from datetime import date
from math import sqrt
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

from summarize_nrevss_pcr_uncertainty import (
    allocation_dispersion, annual_supports, bartlett_se, summarize,
)


class PcrUncertaintyTests(unittest.TestCase):
    def test_allocation_conditions_on_block_total(self):
        cells = {(1, 0): (0, 2, 0), (1, 1): (2, 2, 1),
                 (1, 2): (0, 4, 0), (1, 3): (0, 5, 0), (1, 5): (1, 2, 0)}
        # The first pair contributes Q=3 (two squared deviations of 1,
        # each scaled by 2/3) and df=1. The other pairs are uninformative.
        self.assertEqual(allocation_dispersion(cells, 2), (3, 1))
        self.assertEqual(allocation_dispersion({(1, 0): (0, 2, 0)}, 2), (None, 0))

    def test_bartlett_scores_keep_gaps_and_do_not_wrap(self):
        self.assertAlmostEqual(bartlett_se([1, 0, -1], 0), sqrt(2))
        self.assertAlmostEqual(bartlett_se([1, 0, -1], 1), sqrt(2))
        self.assertAlmostEqual(bartlett_se([1, 0, -1], 2), sqrt(4 / 3))
        self.assertAlmostEqual(bartlett_se([1, 1, -1, -1], 1), sqrt(5))

    def test_fixed_mix_and_same_week_covariance(self):
        cells = {(1, 0): (10, 10, 0), (1, 1): (0, 10, 0),
                 (2, 0): (10, 20, 0), (2, 1): (20, 20, 0)}
        row = summarize(cells, 2, {1: 0.5, 2: 0.5})
        self.assertAlmostEqual(row["pooled_pct"], 100 * 2 / 3)
        self.assertAlmostEqual(row["fixed_region_mix_pct"], 62.5)
        self.assertAlmostEqual(row["fixed_binomial_se_pp"], 50 * sqrt(0.25 / 20 + 0.1875 / 40))
        self.assertAlmostEqual(row["pooled_hac_lag0_se_pp"], 0)
        self.assertAlmostEqual(row["fixed_hac_lag0_se_pp"], 6.25 * sqrt(2))
        with self.assertRaisesRegex(ValueError, "retain every region"):
            summarize(cells, 2, {1: 1.0})

    def test_matched_screen_uses_same_eligible_keys_across_years(self):
        groups = {("PCR", 1): {
            date(2016, 1, 2): (0, 100, 0), date(2016, 1, 9): (1, 100, 1),
            date(2016, 1, 16): (1, 99, 0), date(2016, 1, 23): (0, 0, 0),
            date(2016, 12, 31): (1, 100, 0),
            date(2017, 1, 7): (1, 100, 0), date(2017, 1, 14): (1, 100, 0),
            date(2017, 1, 21): (1, 100, 0), date(2017, 1, 28): (1, 100, 0),
        }}
        summaries = dict(annual_supports(groups, (2016, 2017), (1,)))
        self.assertEqual(set(summaries[2016]["baseline"]), {(1, 0), (1, 1), (1, 2), (1, 52)})
        self.assertEqual(set(summaries[2016]["screened"]), {(1, 0), (1, 52)})
        for supports in summaries.values():
            self.assertEqual(set(supports["matched_calendar"]), {(1, 0), (1, 1), (1, 2)})
            self.assertEqual(set(supports["matched_screened"]), {(1, 0)})

    def test_cli_rejects_unpinned_input_without_output(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "nrevss.csv"
            path.write_bytes(b"unverified bytes\n")
            process = subprocess.run(
                [sys.executable, "-B", str(Path(__file__).with_name("summarize_nrevss_pcr_uncertainty.py")), str(path)],
                capture_output=True, text=True, check=False,
            )
        self.assertEqual(process.returncode, 1)
        self.assertEqual(process.stdout, "")
        self.assertIn("SHA-256 mismatch", process.stderr)
