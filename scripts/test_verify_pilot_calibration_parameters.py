import csv
from decimal import Decimal, localcontext
import json
import math
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_fit_observations import fit_observations, write_observations
from export_pilot_target_exposure import TARGETS, exposure_csv
from test_audit_pilot_observation_eligibility import staged_rows, write_bundle
from verify_pilot_calibration_parameters import (
    native_key, verify_adjustment, verify_calibration_parameters, verify_reported_fit,
)
from verify_pilot_evaluation_log_masses import INPUT_FIELDS


class CalibrationParametersTest(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.bundle = self.root / "panel"
        self.bundle.mkdir()
        self.rows = staged_rows()
        self.scales = {"JP-01": 2, "JP-47": 4, "hhs1": 4, "hhs5": 3}
        for i, row in enumerate(self.rows):
            if row["strict_period"] == "holdout":
                row["count"] = "withheld"
            if row["strict_period"] != "train":
                continue
            if row["method"]:
                row["denominator"] = "100" if i % 2 else "50"
                row["count"] = str(int(row["denominator"]) // 2)
                row["source_outlier"] = "1" if i % 7 == 0 else "0"
            else:
                row["count"] = str((i % 11 + 1) * self.scales[row["location_id"]])
        self.weekly_pin = file_digest(write_bundle(self.bundle, self.rows))
        self.inventory = load_manifest()
        self.inventory["unresolved"]["climate"]["weekly_panel_sha256"] = self.weekly_pin
        self.exposure = self.root / "exposure.csv"
        self.prediction = self.root / "fixed.csv"
        self.producer = self.root / "producer.toml"
        self.calibration = self.root / "calibration.toml"
        self.observations = self.root / "observations.csv"
        self.adjusted = self.root / "adjusted.csv"

    def prepare(self, target, screen):
        self.target, self.screen = target, screen
        self.fixed_rows, self.adjusted_rows = [], []
        for i, row in enumerate(self.rows):
            location = row["location_id"]
            if location not in TARGETS[target] or row["strict_period"] not in ("train", "holdout"):
                continue
            key = native_key(target, row)
            scale = self.scales[location]
            if row["method"]:
                probability = Decimal(1) / (1 + scale)
                values = ("binomial", "", "", str(probability), "")
                adjusted = ("binomial", "", "", "0.5", "")
            else:
                mean = i % 11 + 1
                shape = str(i % 5 + 1)
                values = ("nb2", str(mean), shape, "", "")
                adjusted = ("nb2", str(mean * scale), shape, "", "")
            self.fixed_rows.append((*key, *values))
            if row["strict_period"] == "holdout":
                self.adjusted_rows.append((*key, *adjusted))
        self.exposure.write_bytes(exposure_csv(self.bundle, target))
        self.inventory["pilot_prediction_exposure"]["sha256"][target] = file_digest(self.exposure)
        with self.observations.open("w", encoding="utf-8", newline="") as output:
            write_observations(output, fit_observations(self.bundle, target, "calibration", screen=screen))
        self.publish_fixture()

    def publish_fixture(self, *, scales=None, bounds=(-3, 3)):
        for path, rows in ((self.prediction, self.fixed_rows), (self.adjusted, self.adjusted_rows)):
            with path.open("w", encoding="utf-8", newline="") as output:
                writer = csv.writer(output, lineterminator="\n")
                writer.writerow(INPUT_FIELDS)
                writer.writerows(rows)
        prediction_fields = {
            "target": self.target, "weekly_sha256": self.weekly_pin,
            "prediction_exposure_sha256": file_digest(self.exposure), "prediction_sha256": file_digest(self.prediction),
        }
        self.producer.write_text(self.toml({**prediction_fields, "commit": "a" * 40}), encoding="utf-8")
        calibration_fields = {
            **prediction_fields, "commit": "b" * 40, "role": "calibration", "screen": self.screen,
            "prediction_run_sha256": file_digest(self.producer),
            "calibration_observations_sha256": file_digest(self.observations),
            "calibrated_parameters_sha256": file_digest(self.adjusted),
        }
        scale_table = []
        if scales is None:
            scales = {location: self.scales[location] for location in TARGETS[self.target]}
        for location, scale in scales.items():
            scale_table.append(f"[multipliers.{location}]\n" + self.toml({"multiplier": scale, "log_bounds": bounds}))
        self.calibration.write_text(self.toml(calibration_fields) + "\n".join(scale_table), encoding="utf-8")
        self.pins = {"producer": file_digest(self.producer), "calibration": file_digest(self.calibration)}

    @staticmethod
    def toml(fields):
        return "".join(f"{name} = {json.dumps(value)}\n" for name, value in fields.items())

    def verify(self):
        return verify_calibration_parameters(
            self.bundle, self.target, self.screen, self.prediction, self.exposure, self.producer, self.observations,
            self.calibration, self.adjusted, self.pins, self.inventory,
        )

    def test_country_folds_fit_locations_separately_and_need_no_evaluation_outcomes(self):
        for target, screen, count in (("japan", "baseline", 104), ("us", "unflagged_min_100_tests", 103)):
            with self.subTest(target=target):
                self.prepare(target, screen)
                receipt = self.verify()
                self.assertEqual(receipt["evaluation_weeks_by_location"], dict.fromkeys(TARGETS[target], count))
                self.assertEqual(receipt["calibrated_parameters_sha256"], file_digest(self.adjusted))
                self.assertEqual({key: value["multiplier"] for key, value in receipt["verified_multipliers"].items()},
                                 {location: self.scales[location] for location in TARGETS[target]})

    def test_fit_rejects_wrong_scale_missing_location_and_bracket_without_root(self):
        self.prepare("us", "baseline")
        for scales, bounds, error in (({"hhs1": 3, "hhs5": 4}, (-3, 3), "recomputed score root"),
                                      ({"hhs1": 4}, (-3, 3), "exactly one multiplier"),
                                      ({"hhs1": 5, "hhs5": 5}, (1.5, 2), "root lies outside")):
            with self.subTest(scales=scales, bounds=bounds):
                self.publish_fixture(scales=scales, bounds=bounds)
                with self.assertRaisesRegex(ValueError, error):
                    self.verify()

    def test_changes_to_calibrated_mean_shape_or_probability_fail_even_with_matching_pins(self):
        for target, index, value in (("japan", 5, "3.25"), ("japan", 6, "0.25"), ("us", 7, "0.50001")):
            with self.subTest(target=target, index=index):
                self.prepare(target, "baseline")
                row = list(self.adjusted_rows[0])
                row[index] = value
                self.adjusted_rows[0] = tuple(row)
                self.publish_fixture()
                with self.assertRaisesRegex(ValueError, "disagree with the fixed prediction"):
                    self.verify()

    def test_rejects_missing_fixed_rows_and_duplicate_calibrated_rows_on_repinned_delivery(self):
        self.prepare("hhs1", "min_100_tests")
        removed = self.fixed_rows.pop(0)
        self.publish_fixture()
        with self.assertRaisesRegex(ValueError, "missing 1 native intervals"):
            self.verify()
        self.fixed_rows.append(removed)
        self.adjusted_rows.append(self.adjusted_rows[0])
        self.publish_fixture()
        with self.assertRaisesRegex(ValueError, "duplicate native interval"):
            self.verify()

    def test_binary64_tails_preserve_the_two_week_analytic_root(self):
        probabilities = (math.nextafter(1, 0), math.ulp(1.0) / 4)
        weeks = [(count, 1, ("binomial", Decimal.from_float(probability), None))
                 for count, probability in zip((1, 0), probabilities)]
        with localcontext() as working:
            working.prec = 60
            scale = math.sqrt(2)
            self.assertEqual(verify_reported_fit("hhs1", {"multiplier": scale, "log_bounds": (-1, 1)}, weeks),
                             Decimal.from_float(scale))

    def test_receipt_accepts_julia_binomial_outputs_near_both_tails(self):
        self.prepare("hhs1", "baseline")
        # Julia 1.11.2 scale_observation(BinomialPositivity(p), 4.0).
        tail_values = (("0.99999997", "0.9999999924999999"), ("3e-8", "1.1999998920000097e-07"))
        for i, (fixed, adjusted) in enumerate(tail_values):
            key = self.adjusted_rows[i][:4]
            fixed_index = next(j for j, row in enumerate(self.fixed_rows) if row[:4] == key)
            self.fixed_rows[fixed_index] = (*self.fixed_rows[fixed_index][:7], fixed, "")
            self.adjusted_rows[i] = (*self.adjusted_rows[i][:7], adjusted, "")
        self.publish_fixture()
        self.assertEqual(self.verify()["evaluation_weeks_by_location"], {"hhs1": 103})

        for i, wrong_value in ((0, "0.9999999925"), (0, "1"), (1, "1.2e-7"), (1, "0")):
            with self.subTest(wrong_value=wrong_value):
                saved = self.adjusted_rows[i]
                self.adjusted_rows[i] = (*saved[:7], wrong_value, "")
                self.publish_fixture()
                with self.assertRaisesRegex(ValueError, "disagree with the fixed prediction"):
                    self.verify()
                self.adjusted_rows[i] = saved

    def test_subnormal_julia_output_keeps_positive_support(self):
        # Julia 1.11.2 scale_observation(BinomialPositivity(2.5e-310), 0.125).
        fixed = ("binomial", Decimal.from_float(2.5e-310), None)
        adjusted = ("binomial", Decimal.from_float(3.1250000000003e-311), None)
        key = ("hhs1", "hhs1", "2018-01-07", "2018-01-13")
        with localcontext() as working:
            working.prec = 60
            verify_adjustment(key, fixed, adjusted, Decimal("0.125"))
            with self.assertRaisesRegex(ValueError, "disagree with the fixed prediction"):
                verify_adjustment(key, fixed, ("binomial", Decimal(0), None), Decimal("0.125"))

    def test_evaluation_boundaries_are_fixed_and_calibration_weeks_must_inform_scale(self):
        for target, index, value in (("japan", 5, "0"), ("us", 7, "0"), ("us", 7, "1")):
            with self.subTest(target=target, value=value):
                self.prepare(target, "baseline")
                key = self.adjusted_rows[0][:4]
                fixed_index = next(i for i, row in enumerate(self.fixed_rows) if row[:4] == key)
                for rows, row_index in ((self.adjusted_rows, 0), (self.fixed_rows, fixed_index)):
                    row = list(rows[row_index])
                    row[index] = value
                    rows[row_index] = tuple(row)
                self.publish_fixture()
                self.verify()
                row = list(self.fixed_rows[0])
                row[index] = value
                self.fixed_rows[0] = tuple(row)
                self.publish_fixture()
                with self.assertRaisesRegex(ValueError, "positive means or interior probabilities"):
                    self.verify()


if __name__ == "__main__":
    unittest.main()
