import csv
from hashlib import sha256
from pathlib import Path
import tempfile
import unittest

from check_pilot_profile_starts import (
    PATHS, PROFILE_FIELDS, SCRIPT_SHA256, START_FIELDS, check_profile_starts,
)


class TestProfileStarts(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.origin = self.directory / "origin.toml"
        self.origin.write_text("score = -10.0\nconverged = true\ngradient_maximum = 1e-6\n")
        self.profiles = []
        self.starts = [
            ("origin", 0, "binomial", 1, -10.01, "true", 0.03),
            ("origin", 0, "binomial", 2, -11, "true", 1e-6),
        ]
        for path in PATHS:
            self.profiles.extend([
                (path, 1, "binomial", -12, 0, "Inf", "true", 1e-7),
                (path, 1, "beta_binomial", -12, 0, "Inf", "true", 1e-7),
                (path, 2, "binomial", -13, 0, "Inf", "false", 0.01),
                (path, 2, "beta_binomial", -12.5, 0, 100, "true", 1e-7),
            ])
            for index, binomial_score, beta_score in [(1, -12.1, -12.2), (2, -13.1, -12.6)]:
                for law, score in [("binomial", binomial_score), ("beta_binomial", beta_score)]:
                    # Point one uses the binomial limit, so point two still has three beta starts.
                    self.starts.extend(
                        (path, index, law, start, score - start, "true", 0.01)
                        for start in range(1, 4)
                    )

    def write_record(self):
        for name, header, values in [
            ("profiles.csv", PROFILE_FIELDS, self.profiles),
            ("multistarts.csv", START_FIELDS, self.starts),
        ]:
            with (self.directory / name).open("w", newline="") as stream:
                writer = csv.writer(stream)
                writer.writerow(header)
                writer.writerows(values)
        record = self.directory / "run.toml"
        with record.open("w") as stream:
            stream.write(f'script_sha256 = "{SCRIPT_SHA256}"\ncommit = "fixture"\n')
            stream.write("training_only = true\nstarts = 2\nbinomial_origin_score = -10.0\n")
            stream.write("[output_sha256]\n")
            for name in ("origin.toml", "profiles.csv", "multistarts.csv"):
                digest = sha256((self.directory / name).read_bytes()).hexdigest()
                stream.write(f'"{name}" = "{digest}"\n')
        return sha256(record.read_bytes()).hexdigest()

    def test_distinguishes_optimizer_stop_and_gradient_targets(self):
        receipt = check_profile_starts(self.directory, self.write_record())
        fits = {(row["path"], row["index"], row["law"]): row for row in receipt["fits"]}
        self.assertEqual(len(fits), 9)
        self.assertTrue(fits["weak", 1, "beta_binomial"]["used_binomial_limit"])
        self.assertFalse(fits["weak", 2, "binomial"]["selected_meets_gradient_limit"])
        self.assertEqual(fits["weak", 2, "beta_binomial"]["optimizer_converged_above_gradient_limit"], 3)
        self.assertEqual(fits["origin", 0, "binomial"]["best_start_ids"], [1])

    def test_incomplete_start_group_rejected_even_if_hashed(self):
        self.starts.pop()
        with self.assertRaisesRegex(ValueError, "must have start indices"):
            check_profile_starts(self.directory, self.write_record())

    def test_unexplained_selected_score_decrease_rejected(self):
        self.starts[2] = ("weak", 1, "binomial", 1, -11.9, "true", 1e-7)
        with self.assertRaisesRegex(ValueError, "below the best initial score"):
            check_profile_starts(self.directory, self.write_record())

    def test_mismatched_binomial_limit_rejected(self):
        self.profiles[1] = ("weak", 1, "beta_binomial", -12, 0, "Inf", "true", 0.01)
        with self.assertRaisesRegex(ValueError, "binomial-limit fit differs"):
            check_profile_starts(self.directory, self.write_record())

    def test_wrong_run_or_member_digest_rejected(self):
        digest = self.write_record()
        with self.assertRaisesRegex(ValueError, "run.toml: SHA-256 mismatch"):
            check_profile_starts(self.directory, "0" * 64)
        self.origin.write_text("score = -11.0\n")
        with self.assertRaisesRegex(ValueError, "origin.toml: SHA-256 mismatch"):
            check_profile_starts(self.directory, digest)


if __name__ == "__main__":
    unittest.main()
