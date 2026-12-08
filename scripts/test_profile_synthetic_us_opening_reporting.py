import csv
import tempfile
import unittest
from pathlib import Path

from profile_synthetic_us_opening_reporting import GROUP_FIELDS, OPENING_RULES, write_opening_profile


class OpeningReportingTests(unittest.TestCase):
    def make_inputs(self, directory, changed_counts=False, missing_fit=False):
        weekly = directory / "weekly.csv"
        fits = directory / "fits.csv"
        with weekly.open("w", newline="") as weekly_file, fits.open("w", newline="") as fits_file:
            weekly_writer, fits_writer = csv.writer(weekly_file), csv.writer(fits_file)
            weekly_writer.writerow((*GROUP_FIELDS, "location", "split", "week_start", "week_end",
                                    "positives", "tests", "probability"))
            fits_writer.writerow((*GROUP_FIELDS, "location", "temperature_weight", "joint_weight",
                                  "tuning_daily_rmse", "reporting_multiplier"))
            for index, rule in enumerate(OPENING_RULES):
                group = ("20261206", rule, "weak", "0")
                for location, error in (("north", 0.0), ("west", 0.2)):
                    weekly_writer.writerow((*group, location, "train", "2016-12-18", "2016-12-24",
                                            4 + index * changed_counts, 40, 0.1 + index / 100))
                    weekly_writer.writerow((*group, location, "tune", "2017-01-01", "2017-01-07",
                                            6, 40, 0.2 + index / 100))
                    if not (missing_fit and rule == "native_fit" and location == "west"):
                        fits_writer.writerow((*group, location, -0.125, -0.125, error, 1.25))
        return weekly, fits

    def test_profiles_all_opening_rules_and_reports_total_odds_multiplier(self):
        with tempfile.TemporaryDirectory() as directory:
            directory = Path(directory)
            weekly, fits = self.make_inputs(directory)
            output = directory / "profile.csv"
            write_opening_profile(weekly, fits, output)
            with output.open(newline="") as replay:
                rows = list(csv.DictReader(replay))

        self.assertEqual(len(rows), 16)
        fixed_rows = [row for row in rows if row["reporting_model"] == "binomial_fixed_odds"]
        self.assertEqual([row["opening_rule"] for row in fixed_rows], list(OPENING_RULES))
        self.assertEqual({row["odds_adjustment_north"] for row in fixed_rows}, {"1.0"})
        self.assertEqual({row["total_odds_multiplier_west"] for row in fixed_rows}, {"1.25"})
        self.assertAlmostEqual(float(fixed_rows[0]["tuning_daily_response_rmse"]), 0.2 / 2 ** 0.5)

    def test_rejects_changed_counts_and_missing_fit(self):
        with tempfile.TemporaryDirectory() as directory:
            directory = Path(directory)
            output = directory / "profile.csv"
            weekly, fits = self.make_inputs(directory, changed_counts=True)
            with self.assertRaisesRegex(ValueError, "changed counts"):
                write_opening_profile(weekly, fits, output)
            weekly, fits = self.make_inputs(directory, missing_fit=True)
            with self.assertRaisesRegex(ValueError, "same groups and locations"):
                write_opening_profile(weekly, fits, output)
            self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()
