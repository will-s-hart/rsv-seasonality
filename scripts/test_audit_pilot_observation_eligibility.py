import csv
from datetime import timedelta
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from audit_pilot_observation_eligibility import EXPOSURE, audit_observation_support, describe_week
from check_pilot_weather_join import NATIVE_START, SOURCE_WEEKS
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


def observation(location, start):
    source, region, method, kind = EXPOSURE[location]
    return {
        "location_id": location, "source_id": source, "region_id": region, "method": method,
        "source_version": "fixture", "source_week_code": "fixture", "denominator_kind": kind,
        "week_start": start.isoformat(), "week_end": (start + timedelta(days=6)).isoformat(),
        "strict_period": "train", "count": "0", "denominator": "50", "coverage": "present",
        "source_outlier": "0" if method else "",
    }


class ObservationEligibilityTests(unittest.TestCase):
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
        with TemporaryDirectory() as temporary:
            bundle = Path(temporary)
            weekly = bundle / "weekly.csv"
            with weekly.open("w", encoding="utf-8", newline="") as stream:
                writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
                writer.writeheader()
                writer.writerows(rows)
            (bundle / "manifest.json").write_text(json.dumps({
                "weekly_file": "weekly.csv", "primary_split": "strict_period",
                "weekly_sha256": sha256(weekly.read_bytes()).hexdigest(),
            }), encoding="utf-8")
            result = audit_observation_support(bundle)
            self.assertEqual(len(result["weeks"]), 1460)
            self.assertEqual(result["summary"]["JP-01"]["train"]["retained"]["baseline"], 207)
            self.assertEqual(result["summary"]["hhs5"]["unassigned"]["baseline_exclusions"], {"crosses_cutoff": 2})
            weekly.write_bytes(weekly.read_bytes() + b"\n")
            with self.assertRaisesRegex(ValueError, "SHA-256"):
                audit_observation_support(bundle)


if __name__ == "__main__":
    unittest.main()
