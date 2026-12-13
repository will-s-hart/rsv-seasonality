import csv
from hashlib import sha256
import math
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_pcr_profile_scores import SCORE_FIELDS, verify_paired_pcr_scores


class PilotPCRProfileScoreTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.bundle = Path(directory.name)
        rows = staged_rows()
        self.intervals = []
        for location in ("hhs1", "hhs5"):
            first = next(row for row in rows if row["location_id"] == location and row["strict_period"] == "train")
            first["denominator"] = "100"
            self.intervals.append(("none", location, first["week_start"], first["week_end"], "100", "0"))
        weekly = write_bundle(self.bundle, rows)
        self.pin = sha256(weekly.read_bytes()).hexdigest()
        self.binomial = self.bundle / "binomial.csv"
        self.beta = self.bundle / "beta_binomial.csv"
        self.binomial_rows = [(*key, 0.25, 100 * math.log(0.75)) for key in self.intervals]
        # At p=1/4 and concentration 4, the zero-positive mass telescopes to 3/(n+3).
        self.beta_rows = [(*key, 0.25, math.log(3 / 103)) for key in reversed(self.intervals)]
        self.write_scores(self.binomial, self.binomial_rows)
        self.write_scores(self.beta, self.beta_rows)

    def write_scores(self, path, rows):
        with path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(SCORE_FIELDS)
            writer.writerows(rows)

    def verify(self, concentration=4, screen="min_100_tests"):
        return verify_paired_pcr_scores(
            self.bundle, self.binomial, self.beta, target="none", screen=screen,
            concentration=concentration, weekly_pin=self.pin,
        )

    def test_pairs_reordered_scores_on_the_selected_screen(self):
        receipt = self.verify()
        for location in ("hhs1", "hhs5"):
            row = receipt["pcr_training_scores_by_location"][location]
            self.assertEqual((row["weeks"], row["reported_tests"]), (1, 100))
            self.assertAlmostEqual(row["binomial_log_mass"], 100 * math.log(0.75))
            self.assertAlmostEqual(row["beta_binomial_log_mass"], math.log(3 / 103))
        with self.assertRaisesRegex(ValueError, "missing training intervals"):
            self.verify(screen="baseline")

    def test_rejects_unpaired_intervals_counts_and_scores(self):
        row, other = self.beta_rows
        cases = (
            ([row], "missing training intervals"),
            ([row, row], "duplicate interval"),
            ([("hhs5", *row[1:]), other], "unexpected interval"),
            ([(*row[:4], "999", *row[5:]), other], "PCR counts disagree"),
            ([(*row[:5], "1", *row[6:]), other], "PCR counts disagree"),
            ([(*row[:-1], row[-1] + 0.01), other], "log mass disagrees"),
            ([(*row[:-2], math.nan, row[-1]), other], "expected a probability"),
        )
        for altered, error in cases:
            with self.subTest(error=error):
                self.write_scores(self.beta, altered)
                with self.assertRaisesRegex(ValueError, error):
                    self.verify()

    def test_binomial_limit_and_impossible_point_mass(self):
        self.write_scores(self.beta, self.binomial_rows)
        receipt = self.verify(concentration=math.inf)
        self.assertEqual(receipt["concentration"], "inf")
        for row in receipt["pcr_training_scores_by_location"].values():
            self.assertEqual(row["beta_binomial_minus_binomial"], 0)
        self.write_scores(self.beta, [(*row[:-2], 0, 0) for row in self.beta_rows])
        receipt = self.verify()
        self.assertEqual(receipt["pcr_training_scores_by_location"]["hhs5"]["beta_binomial_log_mass"], 0)
        self.write_scores(self.beta, [(*row[:-2], 1, 0) for row in self.beta_rows])
        with self.assertRaisesRegex(ValueError, "log mass disagrees"):
            self.verify()

    def test_rejects_wrong_panel_pin_and_invalid_concentration(self):
        with self.assertRaisesRegex(ValueError, "concentration must be positive"):
            self.verify(concentration=0)
        self.pin = "0" * 64
        with self.assertRaisesRegex(ValueError, "SHA-256 does not match the pinned pilot"):
            self.verify()
