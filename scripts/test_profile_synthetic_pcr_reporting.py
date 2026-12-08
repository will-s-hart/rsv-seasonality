import csv
import tempfile
import unittest
from pathlib import Path

from profile_synthetic_pcr_reporting import CANDIDATE_FIELDS, read_candidates, write_profile


class SyntheticPCRReportingTests(unittest.TestCase):
    def write_weekly(self, path, tuning_positives=6, changed_counts=False):
        fields = (*CANDIDATE_FIELDS, "location", "split", "week_start", "week_end",
                  "positives", "tests", "probability")
        with path.open("w", newline="") as target:
            writer = csv.writer(target)
            writer.writerow(fields)
            for index in range(2):
                candidate = ("weak", index / 40, -0.125 - index / 40, -0.125 + index / 40)
                for location in ("north", "west"):
                    writer.writerow((*candidate, location, "train", "2016-12-18", "2016-12-24",
                                     4 + index * changed_counts, 40, 0.1 + index / 100))
                    writer.writerow((*candidate, location, "tune", "2017-01-01", "2017-01-07",
                                     tuning_positives, 40, 0.15 + index / 100))

    def test_tuning_counts_never_change_training_fit(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "weekly.csv"
            output = Path(directory) / "profile.csv"
            replays = []
            for tuning_positives in (6, 20):
                self.write_weekly(source, tuning_positives=tuning_positives)
                write_profile(source, output)
                with output.open(newline="") as replay:
                    replays.append(list(csv.DictReader(replay)))

            self.assertEqual(len(replays[0]), 8)
            for before, after in zip(*replays, strict=True):
                self.assertNotEqual(before.pop("tuning_loglikelihood"), after.pop("tuning_loglikelihood"))
                self.assertEqual(before, after)

    def test_rejects_candidate_specific_observed_counts(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "weekly.csv"
            self.write_weekly(source, changed_counts=True)
            with self.assertRaisesRegex(ValueError, "changed counts"):
                read_candidates(source)


if __name__ == "__main__":
    unittest.main()
