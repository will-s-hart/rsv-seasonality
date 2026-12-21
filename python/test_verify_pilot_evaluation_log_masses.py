import csv
from fractions import Fraction
import json
import math
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_evaluation_observations import evaluation_observations_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_evaluation_log_masses import INPUT_FIELDS, nb2_score, verify_log_masses
from verify_pilot_evaluation_score_totals import SCORE_FIELDS
from verify_pilot_training_keys import INTERVAL_FIELDS


def write_rows(path, fields, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(fields)
        writer.writerows(rows)


class EvaluationLogMassTests(unittest.TestCase):
    def setUp(self):
        run = TemporaryDirectory()
        self.addCleanup(run.cleanup)
        root = Path(run.name)
        self.inventory = load_manifest()
        self.bundle = root / "bundle"
        self.bundle.mkdir()
        self.exposure = root / "exposure.json"
        self.observations = root / "observations.csv"
        self.run = root / "run.toml"
        self.inputs = root / "inputs.csv"
        self.scores = root / "scores.csv"
        self.target, self.screen = "none", "baseline"

        rows = staged_rows()
        counts = {"JP-01": 3, "JP-47": 0, "hhs1": 3, "hhs5": 3}
        released_rows = {}
        for row in rows:
            location = row["location_id"]
            if row["strict_period"] == "holdout" and location not in released_rows:
                row.update(count=str(counts[location]), denominator="8")
                released_rows[location] = row
        weekly_pin = file_digest(write_bundle(self.bundle, rows))
        self.inventory["unresolved"]["climate"]["weekly_panel_sha256"] = weekly_pin
        self.exposure.write_text(json.dumps({
            "weekly_sha256": weekly_pin,
            "folds": {self.target: {"roles": {"evaluation": {"screens": {self.screen: {
                "eligible_keys": [[location, row["week_start"]] for location, row in released_rows.items()],
            }}}}}},
        }), encoding="utf-8")
        self.inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"] = file_digest(self.exposure)
        self.observations.write_bytes(evaluation_observations_csv(
            self.bundle, self.exposure, self.target, self.screen, self.inventory,
        ))
        keys = {
            location: (self.target, *(row[field] for field in INTERVAL_FIELDS))
            for location, row in released_rows.items()
        }
        self.parameter_rows = [
            (*keys["JP-01"], "nb2", 2, 2, "", ""),
            (*keys["JP-47"], "nb2", 0, 15, "", ""),
            (*keys["hhs1"], "binomial", "", "", 0.25, ""),
            (*keys["hhs5"], "beta_binomial", "", "", 0.25, 4),
        ]
        binomial = math.comb(8, 3) * Fraction(1, 4) ** 3 * Fraction(3, 4) ** 5
        beta_binomial = math.comb(8, 3) * Fraction(
            math.prod(range(1, 4)) * math.prod(range(3, 8)), math.prod(range(4, 12)),
        )
        self.score_rows = [
            (*keys["JP-01"], math.log(Fraction(1, 8))),
            (*keys["JP-47"], 0),
            (*keys["hhs1"], math.log(binomial)),
            (*keys["hhs5"], math.log(beta_binomial)),
        ]
        write_rows(self.inputs, INPUT_FIELDS, self.parameter_rows)
        write_rows(self.scores, SCORE_FIELDS, reversed(self.score_rows))
        self.write_run()

    def write_run(self, *, mode=None, **overrides):
        fields = {
            "role": "baseline",
            "commit": "1" * 40,
            "target": self.target,
            "screen": self.screen,
            "weekly_sha256": file_digest(self.bundle / "weekly.csv"),
            "evaluation_exposure_sha256": file_digest(self.exposure),
            "evaluation_observations_sha256": file_digest(self.observations),
            "evaluation_score_inputs_sha256": file_digest(self.inputs),
            "evaluation_scores_sha256": file_digest(self.scores),
            **overrides,
        }
        document = "".join(f"{name} = {json.dumps(value)}\n" for name, value in fields.items())
        if mode is not None:
            configuration = {name: fields[name] for name in ("role", "target", "screen")} | {"mode": mode}
            document += "\n[run_configuration]\n"
            document += "".join(f"{name} = {json.dumps(value)}\n" for name, value in configuration.items())
        self.run.write_text(document, encoding="utf-8")
        self.run_pin = file_digest(self.run)

    def verify(self):
        return verify_log_masses(
            self.bundle, self.exposure, self.run, self.inputs, self.scores,
            self.run_pin, self.target, self.screen, self.inventory,
        )

    def test_recomputes_all_three_masses_on_mixed_country_keys(self):
        receipt = self.verify()
        self.assertEqual(receipt["evaluation_weeks"], 4)
        self.assertEqual(receipt["evaluation_score_inputs_sha256"], file_digest(self.inputs))
        self.assertEqual(receipt["evaluation_scores_sha256"], file_digest(self.scores))
        for row in self.parameter_rows:
            location = receipt["by_location"][row[1]]
            self.assertEqual(location["families"], {row[4]: 1})
            self.assertLess(location["maximum_absolute_error"], 5e-14)
        json.dumps(receipt, allow_nan=False)

    def test_rejects_repinned_wrong_score_and_repinned_wrong_input(self):
        replacement = (*self.score_rows[0][:-1], -99)
        write_rows(self.scores, SCORE_FIELDS, [replacement, *self.score_rows[1:]])
        self.write_run()
        with self.assertRaisesRegex(ValueError, "log mass disagrees"):
            self.verify()
        write_rows(self.scores, SCORE_FIELDS, self.score_rows)
        replacement = (*self.parameter_rows[2][:-2], 0.7, "")
        write_rows(self.inputs, INPUT_FIELDS, [*self.parameter_rows[:2], replacement, self.parameter_rows[3]])
        self.write_run()
        with self.assertRaisesRegex(ValueError, "log mass disagrees"):
            self.verify()

    def test_recomputes_temporal_secondary_score_members(self):
        parameter_rows = self.parameter_rows.copy()
        score_rows = self.score_rows.copy()
        parameter_rows[2] = (*parameter_rows[2][:4], *parameter_rows[3][4:])
        score_rows[2] = (*score_rows[2][:4], score_rows[3][4])
        write_rows(self.inputs, INPUT_FIELDS, parameter_rows)
        write_rows(self.scores, SCORE_FIELDS, score_rows)
        for role in ("seasonal-profile-linear", "shared-neural"):
            with self.subTest(role=role):
                self.write_run(role=role, mode="blind")
                self.assertEqual(self.verify()["role"], role)
                self.write_run(role=role, mode="calibrated")
                with self.assertRaisesRegex(ValueError, "expected a scorer role"):
                    self.verify()

    def test_rejects_key_or_family_substitution_after_repinning(self):
        rows = self.parameter_rows
        first_key = rows[0][:4]
        variants = (
            (rows[1:], "missing evaluation intervals"),
            ([*rows, rows[0]], "duplicate evaluation interval"),
            ([("hhs5", *rows[0][1:]), *rows[1:]], "unexpected evaluation interval"),
            ([(*first_key, "binomial", "", "", 0.4, ""), *rows[1:]], "incompatible"),
            ([(*first_key, "nb2", 2, 2, 0.4, ""), *rows[1:]], "incompatible"),
            ([(*rows[-1][:-1], "inf"), *rows[:-1]], "invalid concentration"),
        )
        for invalid, diagnostic in variants:
            with self.subTest(diagnostic=diagnostic):
                write_rows(self.inputs, INPUT_FIELDS, invalid)
                self.write_run()
                with self.assertRaisesRegex(ValueError, diagnostic):
                    self.verify()

    def test_rejects_unpinned_member_and_reissued_observations(self):
        original = self.inputs.read_bytes()
        self.inputs.write_bytes(original + b"\n")
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            self.verify()
        self.inputs.write_bytes(original)
        self.observations.write_bytes(self.observations.read_bytes() + b"\n")
        self.write_run()
        with self.assertRaisesRegex(ValueError, "evaluation_observations_sha256 disagrees"):
            self.verify()
        self.run.write_bytes(self.run.read_bytes() + b"\n")
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            self.verify()

    def test_point_masses_preserve_impossibility_and_reject_rounded_boundaries(self):
        rows = self.parameter_rows
        write_rows(self.inputs, INPUT_FIELDS, [
            (*rows[0][:5], 0, 2, "", ""),
            rows[1],
            (*rows[2][:-2], 0, ""),
            (*rows[3][:-2], 1, 4),
        ])
        write_rows(self.scores, SCORE_FIELDS, [
            (*row[:-1], "-Inf" if row[1] != "JP-47" else 0) for row in self.score_rows
        ])
        self.write_run()
        receipt = self.verify()
        for location in ("JP-01", "hhs1", "hhs5"):
            self.assertEqual(receipt["by_location"][location]["impossible_weeks"], 1)
        write_rows(self.inputs, INPUT_FIELDS, [
            (*rows[-1][:-2], "0.9999999999999999999999999", 4), *rows[:-1],
        ])
        self.write_run()
        with self.assertRaisesRegex(ValueError, "rounds to its boundary"):
            self.verify()

    def test_nb2_reaches_the_poisson_limit_at_large_finite_shape(self):
        self.assertAlmostEqual(nb2_score(9, 5, 1e25), 9 * math.log(5) - 5 - math.lgamma(10))
        self.assertAlmostEqual(nb2_score(0, 2e-200, 1e200), -2e-200, delta=1e-215)


if __name__ == "__main__":
    unittest.main()
