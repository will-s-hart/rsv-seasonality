import csv
from datetime import timedelta
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from audit_pilot_fold_screen_support import audit_fold_screen_support, receipt_json
from audit_pilot_observation_eligibility import EXPOSURE, audit_observation_support, describe_week
from check_pilot_weather_join import NATIVE_START, SOURCE_WEEKS
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods
from export_pilot_fit_observations import fit_observations
from verify_pilot_evaluation_keys import verify_evaluation_keys
from verify_pilot_training_keys import CSV_FIELDS, verify_training_keys


def observation(location, start):
    source, region, method, kind = EXPOSURE[location]
    return {
        "location_id": location, "source_id": source, "region_id": region, "method": method,
        "source_version": "fixture", "source_week_code": "fixture", "denominator_kind": kind,
        "week_start": start.isoformat(), "week_end": (start + timedelta(days=6)).isoformat(),
        "strict_period": "train", "count": "0", "denominator": "50", "coverage": "present",
        "source_outlier": "0" if method else "",
    }


def staged_rows():
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    rows = []
    for location, opening in NATIVE_START.items():
        for i in range(SOURCE_WEEKS):
            start = opening + timedelta(days=7 * i)
            end = start + timedelta(days=6)
            assignment = compare_interval(end.year, start, end, periods, RETROSPECTIVE_CUTOFFS[0], ends)
            rows.append({
                **observation(location, start), "first_model_day": 7 * i + 1, "last_model_day": 7 * i + 7,
                "source_week_year": end.year, "strict_period": assignment["strict_period"],
            })
    return rows


def write_bundle(bundle, rows):
    weekly = bundle / "weekly.csv"
    with weekly.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    (bundle / "manifest.json").write_text(json.dumps({
        "weekly_file": "weekly.csv", "primary_split": "strict_period",
        "weekly_sha256": sha256(weekly.read_bytes()).hexdigest(),
    }), encoding="utf-8")
    return weekly


class ObservationEligibilityTests(unittest.TestCase):
    def test_training_key_receipt_rejects_out_of_role_intervals_and_duplicate_keys(self):
        rows = staged_rows()
        hhs1 = next(row for row in rows if row["location_id"] == "hhs1" and row["strict_period"] == "train")
        hhs1["denominator"] = "100"
        key_rows = [
            ("hhs5", row["location_id"], row["week_start"], row["week_end"])
            for row in reversed(rows)
            if row["strict_period"] == "train" and (row["location_id"].startswith("JP-") or row is hhs1)
        ]
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            weekly = write_bundle(bundle, rows)
            weekly_pin = sha256(weekly.read_bytes()).hexdigest()
            key_file = bundle / "keys.csv"

            def write_keys(keys, header=CSV_FIELDS):
                with key_file.open("w", encoding="utf-8", newline="") as stream:
                    writer = csv.writer(stream)
                    writer.writerow(header)
                    writer.writerows(keys)

            def verify(screen="min_100_tests", *, include_denominators=False, pin=weekly_pin):
                return verify_training_keys(
                    bundle, key_file, screen, pin, target="hhs5", include_denominators=include_denominators,
                )

            write_keys(key_rows)
            receipt = verify()
            self.assertEqual(receipt["training_weeks_by_target"], {"hhs5": 415})
            self.assertEqual(receipt["training_keys_sha256"], sha256(key_file.read_bytes()).hexdigest())
            self.assertNotIn("training_denominators_by_target", receipt)
            site_weeks = {
                "unit": "site_weeks", "baseline_denominator": 10350,
                "retained_denominator": 10350, "excluded_baseline_denominator": 0,
            }
            with_denominators = {
                **receipt, "training_denominators_by_target": {"hhs5": {
                    "JP-01": site_weeks,
                    "JP-47": site_weeks,
                    "hhs1": {
                        "unit": "pcr_tests", "baseline_denominator": 10450,
                        "retained_denominator": 100, "excluded_baseline_denominator": 10350,
                    },
                }},
            }
            self.assertEqual(verify(include_denominators=True), with_denominators)
            with self.assertRaisesRegex(ValueError, "207 missing and 0 unexpected"):
                verify("baseline", include_denominators=True)

            candidates = {
                "held target": ("hhs5", "train"),
                "tuning": ("JP-01", "tune"),
                "evaluation": ("JP-01", "holdout"),
                "crossing": ("JP-01", ""),
            }
            for label, (location, period) in candidates.items():
                with self.subTest(label=label):
                    row = next(row for row in rows
                               if row["location_id"] == location and (row["strict_period"] or "") == period)
                    key = ("hhs5", row["location_id"], row["week_start"], row["week_end"])
                    write_keys([*key_rows[:-1], key])
                    with self.assertRaisesRegex(ValueError, "1 missing and 1 unexpected"):
                        verify()
            write_keys([*key_rows, key_rows[0]])
            with self.assertRaisesRegex(ValueError, "duplicate training interval"):
                verify()
            write_keys(key_rows, (*CSV_FIELDS, "count"))
            with self.assertRaisesRegex(ValueError, "expected columns"):
                verify()

            write_keys(key_rows)
            for row in rows:
                if row["strict_period"] != "train" or row["location_id"] == "hhs5":
                    row.update(count="quarantined", coverage="quarantined", source_outlier="quarantined",
                               denominator="quarantined")
            write_bundle(bundle, rows)
            fixture_pin = sha256(weekly.read_bytes()).hexdigest()
            isolated = verify(include_denominators=True, pin=fixture_pin)
            self.assertEqual(isolated, {**with_denominators, "weekly_sha256": fixture_pin})

            hhs1["denominator"] = "101"
            write_bundle(bundle, rows)
            with self.assertRaisesRegex(ValueError, "does not match the pinned pilot"):
                verify()

    def test_fit_exports_apply_exact_thresholds_and_keep_native_day_indices(self):
        rows = staged_rows()
        us = [row for row in rows if row["location_id"] == "hhs1" and row["strict_period"] == "train"][:7]
        us[0].update(denominator="24")
        us[1].update(denominator="25", source_outlier="1")
        us[2].update(denominator="100", count="")
        us[3].update(denominator="100")
        us[4].update(denominator="0")
        us[5].update(denominator="100", source_outlier="")
        us[6].update(denominator="", count="", coverage="absent", source_outlier="")
        japan = [row for row in rows if row["location_id"] == "JP-01" and row["strict_period"] == "train"][:2]
        japan[0].update(denominator="1")
        japan[1].update(count="")

        cases = {
            "baseline": (0, 1, 3, 5), "unflagged": (0, 3),
            "min_25_tests": (1, 3, 5), "unflagged_min_25_tests": (3,),
            "min_100_tests": (3, 5), "unflagged_min_100_tests": (3,),
        }
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            write_bundle(bundle, rows)
            candidate_weeks = {row["week_start"] for row in us}
            japan_weeks = {row["week_start"] for row in japan}
            for screen, kept in cases.items():
                with self.subTest(screen=screen):
                    result = fit_observations(bundle, "none", "training", screen=screen)
                    us_indices = [int(row["first_model_day"]) for row in result
                                  if row["location_id"] == "hhs1" and row["week_start"] in candidate_weeks]
                    self.assertEqual(us_indices, [us[index]["first_model_day"] for index in kept])
                    jp_rows = [row for row in result
                               if row["location_id"] == "JP-01" and row["week_start"] in japan_weeks]
                    self.assertEqual([(row["week_start"], row["count"]) for row in jp_rows],
                                     [(japan[0]["week_start"], "0")])
            with self.assertRaisesRegex(ValueError, "unknown observation screen"):
                fit_observations(bundle, "none", "training", screen="min_200_tests")

    def test_screened_fit_roles_ignore_outcomes_and_flags_on_other_intervals(self):
        rows = staged_rows()
        target = "hhs5"
        screen = "unflagged_min_25_tests"
        roles = ("training", "tuning", "calibration")
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            write_bundle(bundle, rows)
            before = {role: fit_observations(bundle, target, role, screen=screen) for role in roles}
            self.assertEqual({role: len(output) for role, output in before.items()},
                             {"training": 622, "tuning": 156, "calibration": 208})
            self.assertEqual({row["location_id"] for row in before["calibration"]}, {target})
            for row in rows:
                if row["strict_period"] in ("", "holdout") or (
                    row["location_id"] == target and row["strict_period"] == "tune"
                ):
                    row.update(count="quarantined", source_outlier="quarantined")
            write_bundle(bundle, rows)
            self.assertEqual(before, {role: fit_observations(bundle, target, role, screen=screen) for role in roles})

    def test_us_thresholds_and_flag_are_separate_from_the_response(self):
        row = observation("hhs1", NATIVE_START["hhs1"])
        result = describe_week(row)
        self.assertEqual(result, describe_week({**row, "count": "37"}))
        self.assertTrue(result["screens"]["baseline"])
        self.assertTrue(result["screens"]["unflagged_min_25_tests"])
        self.assertFalse(result["screens"]["min_100_tests"])
        flagged = describe_week({**row, "source_outlier": "1"})["screens"]
        self.assertTrue(flagged["min_25_tests"])
        self.assertFalse(flagged["unflagged_min_25_tests"])
        self.assertNotIn("count", result)

    def test_missing_source_zero_denominator_and_crossing_have_distinct_reasons(self):
        row = observation("JP-01", NATIVE_START["JP-01"])
        absent = {**row, "count": "", "denominator": "", "coverage": "absent"}
        self.assertEqual(describe_week(absent)["baseline_exclusions"], ["source_absent"])
        missing = {**row, "count": "", "denominator": ""}
        self.assertEqual(describe_week(missing)["baseline_exclusions"],
                         ["outcome_missing", "denominator_missing"])
        zero = {**row, "denominator": "0", "strict_period": ""}
        self.assertEqual(describe_week(zero)["baseline_exclusions"], ["crosses_cutoff", "zero_denominator"])
        self.assertEqual(describe_week(row)["screens"], {"baseline": True})

    def test_manifest_pin_and_all_location_weeks(self):
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            weekly = write_bundle(bundle, staged_rows())
            result = audit_observation_support(bundle)
            self.assertEqual(len(result["weeks"]), 1460)
            self.assertEqual(result["summary"]["JP-01"]["train"]["retained"]["baseline"], 207)
            self.assertEqual(result["summary"]["hhs5"]["unassigned"]["baseline_exclusions"], {"crosses_cutoff": 2})
            weekly.write_bytes(weekly.read_bytes() + b"\n")
            with self.assertRaisesRegex(ValueError, "SHA-256"):
                audit_observation_support(bundle)

    def test_fold_masks_keep_target_evaluation_separate_and_ignore_numeric_outcomes(self):
        rows = staged_rows()
        jp = next(row for row in rows if row["location_id"] == "JP-01" and row["strict_period"] == "holdout")
        jp["count"] = ""
        flagged = next(row for row in rows if row["location_id"] == "hhs5" and row["strict_period"] == "holdout")
        flagged["source_outlier"] = "1"
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            write_bundle(bundle, rows)
            receipt = audit_fold_screen_support(bundle)
            folds = receipt["folds"]
            self.assertNotIn("calibration", folds["none"]["roles"])
            self.assertEqual(len(receipt["unassigned_keys"]), 8)
            self.assertEqual(folds["JP-01"]["roles"]["evaluation"]["baseline_exclusion_reasons"],
                             {"outcome_missing": 1})
            self.assertEqual(len(folds["JP-01"]["common_evaluation_keys"]["min_100_tests"]), 103)
            self.assertEqual(len(folds["hhs5"]["common_evaluation_keys"]["unflagged"]), 102)
            us_roles = folds["us"]["roles"]
            self.assertEqual(us_roles["training"]["screens"]["min_100_tests"]["retained_weeks"], 414)
            self.assertEqual(us_roles["tuning"]["screens"]["min_100_tests"]["retained_weeks"], 104)
            self.assertEqual(us_roles["calibration"]["screens"]["min_100_tests"]["excluded_from_baseline_weeks"], 416)
            for row in rows:
                if row["count"]:
                    row["count"] = "19"
            write_bundle(bundle, rows)
            modified = audit_fold_screen_support(bundle)
            self.assertNotEqual(modified.pop("weekly_sha256"), receipt.pop("weekly_sha256"))
            self.assertEqual(modified, receipt)

    def test_evaluation_exposure_follows_exact_common_keys_and_keeps_units_separate(self):
        rows = staged_rows()
        japan = next(row for row in rows if row["location_id"] == "JP-01" and row["strict_period"] == "holdout")
        japan.update(count="", denominator="70")
        flagged = next(row for row in rows if row["location_id"] == "hhs5" and row["strict_period"] == "holdout")
        flagged.update(source_outlier="1", denominator="125")
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            write_bundle(bundle, rows)
            receipt = audit_fold_screen_support(bundle, include_evaluation_exposure=True)
            exposure = receipt["folds"]["none"]["evaluation_exposure_by_location"]
            self.assertEqual(exposure["JP-01"]["denominator_kind"], "paediatric_sentinel_sites")
            self.assertEqual(exposure["JP-01"]["baseline_denominator"], 103 * 50)
            self.assertEqual(exposure["JP-01"]["screens"]["unflagged"]["shared_denominator"], 103 * 50)
            self.assertEqual(exposure["hhs5"]["denominator_kind"], "reported_tests")
            self.assertEqual(exposure["hhs5"]["baseline_weeks"], 103)
            self.assertEqual(exposure["hhs5"]["screens"]["unflagged"], {
                "shared_weeks": 102, "shared_denominator": 102 * 50,
                "excluded_baseline_weeks": 1, "excluded_baseline_denominator": 125,
            })
            self.assertEqual(exposure["hhs5"]["screens"]["min_100_tests"]["shared_denominator"], 125)
            self.assertEqual(exposure["hhs5"]["screens"]["unflagged_min_100_tests"]["shared_denominator"], 0)
            self.assertEqual(set(receipt["folds"]["hhs5"]["evaluation_exposure_by_location"]), {"hhs5"})
            for fold in receipt["folds"].values():
                del fold["evaluation_exposure_by_location"]
            self.assertEqual(receipt, audit_fold_screen_support(bundle))

    def test_evaluation_key_pair_is_checked_against_the_pinned_common_support(self):
        rows = staged_rows()
        region = [row for row in rows if row["location_id"] == "hhs5" and row["strict_period"] == "holdout"]
        flagged, *kept = region
        flagged["source_outlier"] = "1"

        def keys(source):
            return [("hhs5", row["location_id"], row["week_start"], row["week_end"]) for row in source]

        def write_keys(path, intervals, header=CSV_FIELDS):
            with path.open("w", encoding="utf-8", newline="") as stream:
                writer = csv.writer(stream)
                writer.writerow(header)
                writer.writerows(intervals)

        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            write_bundle(bundle, rows)
            exposure = audit_fold_screen_support(bundle, include_evaluation_exposure=True)
            exposure_file = bundle / "exposure.json"
            exposure_file.write_text(receipt_json(exposure), encoding="utf-8")
            exposure_digest = sha256(exposure_file.read_bytes()).hexdigest()
            inventory = {
                "pilot_release_receipts": {"sha256": {"evaluation_exposure": exposure_digest}},
                "unresolved": {"climate": {"weekly_panel_sha256": exposure["weekly_sha256"]}},
            }
            baseline_file = bundle / "baseline.csv"
            comparison_file = bundle / "comparison.csv"

            def verify(screen="unflagged"):
                return verify_evaluation_keys(
                    exposure_file, baseline_file, comparison_file, "hhs5", screen, inventory,
                )

            write_keys(baseline_file, keys(kept))
            write_keys(comparison_file, keys(reversed(kept)))
            receipt = verify()
            self.assertEqual(receipt["evaluation_weeks"], 102)
            self.assertEqual(receipt["evaluation_exposure_by_location"], {"hhs5": {
                "denominator_kind": "reported_tests", "baseline_weeks": 103, "baseline_denominator": 5150,
                "common_weeks": 102, "common_denominator": 5100,
            }})
            self.assertEqual(receipt["evaluation_keys_sha256"], {
                label: sha256(path.read_bytes()).hexdigest()
                for label, path in (("baseline", baseline_file), ("comparison", comparison_file))
            })
            write_keys(comparison_file, keys(region))
            with self.assertRaisesRegex(ValueError, "comparison.csv: 0 missing and 1 unexpected"):
                verify()
            write_keys(baseline_file, keys(region))
            self.assertEqual(verify("baseline")["evaluation_weeks"], 103)
            with self.assertRaisesRegex(ValueError, "baseline.csv: 0 missing and 1 unexpected"):
                verify()

            write_keys(baseline_file, keys(kept))
            other_fold = next(row for row in rows
                              if row["location_id"] == "hhs1" and row["strict_period"] == "holdout")
            calibration = next(row for row in rows
                               if row["location_id"] == "hhs5" and row["strict_period"] == "train")
            for wrong_row in (other_fold, calibration, {**kept[0], "week_end": kept[0]["week_start"]}):
                with self.subTest(incorrect=wrong_row):
                    write_keys(comparison_file, keys([wrong_row, *kept[1:]]))
                    with self.assertRaisesRegex(ValueError, "comparison.csv: 1 missing and 1 unexpected"):
                        verify()
            write_keys(comparison_file, keys([*kept, kept[0]]))
            with self.assertRaisesRegex(ValueError, "duplicate evaluation interval"):
                verify()
            write_keys(comparison_file, keys(kept), (*CSV_FIELDS, "count"))
            with self.assertRaisesRegex(ValueError, "expected columns"):
                verify()
            exposure_file.write_bytes(exposure_file.read_bytes() + b"\n")
            with self.assertRaisesRegex(ValueError, "receipt SHA-256 mismatch"):
                verify()


if __name__ == "__main__":
    unittest.main()
