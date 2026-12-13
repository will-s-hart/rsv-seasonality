import csv
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_pilot_profile_score_provenance import check_score_provenance, LAWS, PROFILE_FIELDS


class ScoreProvenanceTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.profile = self.directory / "profiles.csv"
        (self.directory / "training-keys.csv").write_text("target,location_id,week_start,week_end\n")
        with self.profile.open("w", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(PROFILE_FIELDS)
            for path, index, coordinate, rms, scores in (
                ("weak", 1, 5.0, -0.01, (-2, -4)),
                ("weak", 2, 6.0, 0.0, (-1, -3)),
                ("weak", 3, 7.0, 0.01, (-3, -1)),
                ("country", 1, 0.0, -0.02, (-3, -3)),
                ("country", 2, 0.2, 0.0, (-2, -2)),
                ("country", 3, 0.4, 0.02, (-1, -1)),
            ):
                for law, score in zip(LAWS, scores):
                    kappa = "Inf" if law == "binomial" else "85.0"
                    writer.writerow((path, index, law, coordinate, rms, score, kappa, "true", "1e-5"))
                    member = self.directory / f"{path}-{index}-{law}-weekly.csv"
                    member.write_text(f"synthetic member {path} {index} {law}\n")
        self.run_sha = self.write_manifest()

    def write_manifest(self):
        run = self.directory / "run.toml"
        settings = {
            "commit": "synthetic", "screen": "baseline", "target": "none", "lag_days": 0,
            "pcr_background": "reported_tests", "history_max": 0.02, "synthetic": True,
            "tracked_changes": False, "weekly_sha256": "fixture", "weather_sha256": "fixture",
            "training_only": True,
        }
        run.write_text("".join(f"{key} = {json.dumps(value)}\n" for key, value in settings.items()) +
                       "[output_sha256]\n" + "".join(
                           f'{json.dumps(path.name)} = "{sha256(path.read_bytes()).hexdigest()}"\n'
                           for path in sorted(self.directory.glob("*.csv"))
                       ))
        return sha256(run.read_bytes()).hexdigest()

    def test_select_each_reference_and_both_laws_at_each_saved_winner(self):
        (self.directory / "country-2-beta_binomial-weekly.csv").unlink()
        receipt = check_score_provenance(self.directory, self.run_sha)
        selected = {(pair["path"], pair["index"]): pair for pair in receipt["selected_pairs"]}
        self.assertEqual(set(selected), {("weak", 2), ("weak", 3), ("country", 1), ("country", 3)})
        self.assertEqual(selected["weak", 2]["selection_reasons"], [
            "signed_rms_from_binomial_origin=0", "maximum_saved_binomial_score",
        ])
        self.assertEqual(selected["weak", 3]["selection_reasons"], ["maximum_saved_beta_binomial_score"])
        self.assertEqual(selected["country", 1]["selection_reasons"], ["coordinate=0"])
        self.assertEqual(selected["country", 3]["fits"]["beta_binomial"]["concentration"], 85.0)
        self.assertEqual(selected["country", 3]["fits"]["binomial"]["concentration"], "inf")

    def test_all_points_verify_members_outside_selected_pairs(self):
        receipt = check_score_provenance(self.directory, self.run_sha, all_points=True)
        pairs = {(pair["path"], pair["index"]): pair for pair in receipt["selected_pairs"]}
        self.assertEqual(set(pairs), {(path, i) for path in ("weak", "country") for i in (1, 2, 3)})
        self.assertEqual(pairs["country", 2]["selection_reasons"], [])
        (self.directory / "country-2-beta_binomial-weekly.csv").write_text("changed")
        with self.assertRaisesRegex(ValueError, "country-2-beta_binomial-weekly.csv: SHA-256 mismatch"):
            check_score_provenance(self.directory, self.run_sha, all_points=True)

    def test_reject_cross_index_member_at_the_expected_filename(self):
        wanted = self.directory / "weak-2-beta_binomial-weekly.csv"
        another = self.directory / "weak-3-beta_binomial-weekly.csv"
        wanted.write_bytes(another.read_bytes())
        with self.assertRaisesRegex(ValueError, "weak-2-beta_binomial-weekly.csv: SHA-256 mismatch"):
            check_score_provenance(self.directory, self.run_sha)

    def test_reject_different_coordinates_within_a_declared_pair(self):
        self.profile.write_text(self.profile.read_text().replace(
            "weak,2,beta_binomial,6.0,0.0", "weak,2,beta_binomial,6.1,0.0",
        ))
        with self.assertRaisesRegex(ValueError, "two laws on the same coordinates required"):
            check_score_provenance(self.directory, self.write_manifest())

    def test_reject_unverified_run_record(self):
        with self.assertRaisesRegex(ValueError, "run.toml: SHA-256 mismatch"):
            check_score_provenance(self.directory, "0" * 64)


if __name__ == "__main__":
    unittest.main()
