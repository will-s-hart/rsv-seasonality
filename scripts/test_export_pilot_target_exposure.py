import csv
from datetime import date, timedelta
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from export_pilot_target_exposure import exposure_csv, target_exposure
from export_pilot_fit_observations import fit_observations


class PilotTargetExposureTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.bundle = Path(directory.name)
        self.rows = []
        for location, region in (("JP-01", "01"), ("JP-47", "47"), ("hhs1", "1"), ("hhs5", "5")):
            japan = location.startswith("JP-")
            opening = date(2012, 12, 31 if japan else 30)
            for i in range(365):
                start = opening + timedelta(days=7 * i)
                end = start + timedelta(days=6)
                period = ""
                if start.year >= 2013 and end.year <= 2016:
                    period = "train"
                if start.year == end.year == 2017:
                    period = "tune"
                if start.year >= 2018 and end.year <= 2019:
                    period = "holdout"
                self.rows.append({
                    "location_id": location, "source_id": "NESID" if japan else "NREVSS:52kb-ccu2",
                    "source_version": "fixture", "region_id": region, "method": "" if japan else "PCR",
                    "source_week_year": end.year, "source_week_code": i + 1,
                    "week_start": start, "week_end": end, "first_model_day": 7 * i + 1,
                    "last_model_day": 7 * i + 7, "strict_period": period,
                    "denominator_kind": "paediatric_sentinel_sites" if japan else "reported_tests",
                    "denominator": 100, "count": 11, "positivity": 0.11, "source_outlier": 1,
                })

    def write_bundle(self):
        path = self.bundle / "weekly.csv"
        with path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=self.rows[0])
            writer.writeheader()
            writer.writerows(self.rows)
        (self.bundle / "manifest.json").write_text(json.dumps({
            "weekly_file": path.name, "weekly_sha256": sha256(path.read_bytes()).hexdigest(),
            "primary_split": "strict_period",
        }), encoding="utf-8")

    def test_correct_targets_and_all_native_weeks(self):
        self.rows[0]["denominator"] = ""
        self.rows[1]["denominator"] = 0
        self.rows.reverse()
        self.write_bundle()
        japan = target_exposure(self.bundle, "japan")
        self.assertEqual(len(japan), 730)
        self.assertEqual(japan[:365], target_exposure(self.bundle, "JP-01"))
        self.assertEqual(japan[365:], target_exposure(self.bundle, "JP-47"))
        self.assertEqual((japan[0]["denominator"], japan[1]["denominator"]), ("", "0"))
        self.assertEqual(japan[0]["week_start"], "2012-12-31")
        self.assertEqual(sum(not row["strict_period"] for row in japan), 4)
        us = target_exposure(self.bundle, "us")
        self.assertEqual(us, target_exposure(self.bundle, "hhs1") + target_exposure(self.bundle, "hhs5"))
        self.assertEqual(len(us), 730)
        self.assertEqual(us[0]["week_start"], "2012-12-30")
        self.assertEqual(sum(not row["strict_period"] for row in us), 4)
        temporal = target_exposure(self.bundle, "none")
        self.assertEqual(temporal, japan + us)
        self.assertEqual(sum(not row["strict_period"] for row in temporal), 8)

    def test_checks_the_published_weekly_and_output_pins(self):
        self.write_bundle()
        weekly = self.bundle / "weekly.csv"
        expected = exposure_csv(self.bundle, "none")
        inventory = {
            "unresolved": {"climate": {"weekly_panel_sha256": sha256(weekly.read_bytes()).hexdigest()}},
            "pilot_prediction_exposure": {"sha256": {"none": sha256(expected).hexdigest()}},
        }
        self.assertEqual(expected, exposure_csv(self.bundle, "none", inventory=inventory))

        self.rows[-1]["count"] = ""
        self.write_bundle()
        self.assertEqual(expected, exposure_csv(self.bundle, "none"))
        with self.assertRaisesRegex(ValueError, "does not match the pinned pilot"):
            exposure_csv(self.bundle, "none", inventory=inventory)

        inventory["unresolved"]["climate"]["weekly_panel_sha256"] = sha256(weekly.read_bytes()).hexdigest()
        inventory["pilot_prediction_exposure"]["sha256"]["none"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "exposure CSV SHA-256 does not match the pilot release pin"):
            exposure_csv(self.bundle, "none", inventory=inventory)

    def test_ignores_response_values_and_flags(self):
        self.write_bundle()
        before = target_exposure(self.bundle, "us")
        for row in self.rows:
            row.update(count="", positivity="uninformative", source_outlier="")
        self.write_bundle()
        after = target_exposure(self.bundle, "us")
        self.assertEqual(before, after)
        self.assertTrue({"count", "positivity", "source_outlier", "coverage"}.isdisjoint(after[0]))

    def test_rejects_changed_input_and_mismatched_exposure(self):
        self.write_bundle()
        with (self.bundle / "weekly.csv").open("a", encoding="utf-8") as stream:
            stream.write("\n")
        with self.assertRaisesRegex(ValueError, "SHA-256 does not match"):
            target_exposure(self.bundle, "JP-01")
        self.rows[0]["denominator_kind"] = "reported_tests"
        self.write_bundle()
        with self.assertRaisesRegex(ValueError, "unexpected source or exposure"):
            target_exposure(self.bundle, "JP-01")
        self.rows[0]["denominator_kind"] = "paediatric_sentinel_sites"
        self.rows[0]["denominator"] = -1
        self.write_bundle()
        with self.assertRaisesRegex(ValueError, "expected a nonnegative integer exposure"):
            target_exposure(self.bundle, "JP-01")

    def test_fit_roles_preserve_native_weeks(self):
        self.write_bundle()
        folds = {
            "none": (830, 208, None), "JP-01": (623, 156, 207), "JP-47": (623, 156, 207),
            "hhs1": (622, 156, 208), "hhs5": (622, 156, 208),
            "japan": (416, 104, 414), "us": (414, 104, 416),
        }
        for target, (n_train, n_tune, n_calibration) in folds.items():
            with self.subTest(target=target):
                train = fit_observations(self.bundle, target, "training")
                tune = fit_observations(self.bundle, target, "tuning")
                self.assertEqual((len(train), len(tune)), (n_train, n_tune))
                self.assertEqual({row["strict_period"] for row in train}, {"train"})
                self.assertEqual({row["strict_period"] for row in tune}, {"tune"})
                if target == "none":
                    with self.assertRaisesRegex(ValueError, "requires a held location or country"):
                        fit_observations(self.bundle, target, "calibration")
                else:
                    calibrated = fit_observations(self.bundle, target, "calibration")
                    exposure = target_exposure(self.bundle, target)
                    self.assertEqual(len(calibrated), n_calibration)
                    self.assertEqual([row for row in exposure if row["strict_period"] == "train"],
                                     [{key: value for key, value in row.items() if key != "count"}
                                      for row in calibrated])
                    self.assertTrue({row["location_id"] for row in calibrated}.isdisjoint(
                        row["location_id"] for row in train + tune))

    def test_omitted_counts_and_flags_do_not_enter_fit_exports(self):
        self.write_bundle()
        purposes = ("training", "tuning", "calibration")
        before = [fit_observations(self.bundle, "JP-01", purpose) for purpose in purposes]
        for row in self.rows:
            period = row["strict_period"]
            if period in ("", "holdout") or (period == "tune" and row["location_id"] == "JP-01"):
                row["count"] = "quarantined"
            row.update(positivity="", source_outlier="")
        self.write_bundle()
        self.assertEqual(before, [fit_observations(self.bundle, "JP-01", purpose) for purpose in purposes])
        self.assertTrue({"positivity", "source_outlier", "coverage"}.isdisjoint(before[0][0]))

    def test_invalid_selected_counts_fail_and_missing_counts_remain_blank(self):
        row = next(row for row in self.rows if row["location_id"] == "hhs1" and row["strict_period"] == "train")
        row["count"] = "-1"
        self.write_bundle()
        with self.assertRaisesRegex(ValueError, "expected a nonnegative integer count"):
            fit_observations(self.bundle, "none", "training")
        row["count"] = "101"
        self.write_bundle()
        with self.assertRaisesRegex(ValueError, "PCR detections exceed reported tests"):
            fit_observations(self.bundle, "none", "training")
        row["count"] = ""
        self.write_bundle()
        selected = [item for item in fit_observations(self.bundle, "none", "training")
                    if item["location_id"] == "hhs1"]
        self.assertEqual(selected[0]["count"], "")


if __name__ == "__main__":
    unittest.main()
