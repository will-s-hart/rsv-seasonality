from contextlib import redirect_stderr, redirect_stdout
import gzip
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import check_analysis_inputs as checker
from check_surveillance_sources import load_pins
from demographic_sources import file_digest
from stage_first_panel import verify_demography


def write_json(path, contents):
    path.write_text(json.dumps(contents, indent=2, sort_keys=True) + "\n", encoding="utf-8")


class VerifyPilotInputBundleTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.panel = Path(directory.name) / "panel"
        self.weather = Path(directory.name) / "weather"
        (self.panel / "demography").mkdir(parents=True)
        self.weather.mkdir()
        self.inventory = checker.load_manifest()
        self.climate = self.inventory["unresolved"]["climate"]

        daily = self.panel / "demography/JP-01.csv"
        daily.write_text("date,population,births\n2013-01-01,1000,1\n2013-01-02,1001,\n", encoding="utf-8")
        self.weekly = self.panel / "weekly.csv"
        self.weekly.write_text("location_id,holdout_count\nJP-01,fixture-unused\n", encoding="utf-8")
        self.staged = {
            "weekly_file": self.weekly.name,
            "weekly_sha256": file_digest(self.weekly),
            "primary_split": "strict_period",
            "sensitivity_split": "label_period",
            "population_outside_anchors": "flat",
            "surveillance_input_sha256": load_pins(checker.ROOT / self.inventory["surveillance"]["pins"]),
            "demography_input_sha256": verify_demography(),
            "locations": {"JP-01": {
                "first_model_date": "2013-01-01", "last_model_date": "2013-01-01",
                "terminal_population_date": "2013-01-02", "demography_file": "demography/JP-01.csv",
                "demography_sha256": file_digest(daily),
            }},
        }
        write_json(self.panel / "manifest.json", self.staged)
        self.inventory["pilot_demography"]["sha256"] = {"JP-01": file_digest(daily)}

        self.cells = self.weather / "cell_daily.csv.gz"
        self.cells.write_bytes(gzip.compress(b"cell,day\n1,2013-01-01\n2,2013-01-01\n"))
        for name in ("clock_daily.csv", "weather_daily.csv"):
            (self.weather / name).write_text("location_id,date\nJP-01,2013-01-01\n", encoding="utf-8")
        outputs = {name: file_digest(self.weather / name) for name in checker.WEATHER_TABLES}
        staging_join = {
            "weekly_sha256": self.staged["weekly_sha256"], "daily_weather_sha256": outputs["weather_daily.csv"],
            "unused_weather_rows": 0, "maximum_lag_days": 7,
            "locations": {
                "JP-01": {"first_model_date": "2013-01-01", "last_model_date": "2013-01-01", "model_dates": 1,
                          "weather_dates": 1, "weeks_by_split": {"train": 1, "unassigned": 1}},
            },
        }
        self.join = {
            **staging_join, "clock_daily_sha256": outputs["clock_daily.csv"],
            "clock_reconciliation": {"dates_by_location_and_clock": {"JP-01 Asia/Tokyo": 1}},
        }
        self.delivery = {"snapshot": self.climate["snapshot"], "group": self.climate["group"],
                         "outputs_sha256": outputs, "native_join": staging_join}
        write_json(self.weather / "receipt.json", self.delivery)
        self.reconciliation = {
            "cell_daily_sha256": outputs["cell_daily.csv.gz"], "cell_day_rows": 2, "clock_day_rows": 1,
            "regional_day_rows": 1, "native_join": self.join,
        }
        write_json(self.weather / "independent-cell-reconciliation.json", self.reconciliation)
        write_json(self.weather / "native-join.json", self.join)
        self.climate.update(
            weekly_panel_sha256=self.staged["weekly_sha256"], cell_days=2, clock_days=1, region_days=1,
            sha256={name: file_digest(self.weather / name) for name in checker.WEATHER_TABLES + checker.WEATHER_RECEIPTS},
        )

    def verify(self):
        with patch("check_pilot_weather_join.verify_weather_join", return_value=self.join):
            return checker.verify_pilot(self.inventory, self.panel, self.weather)

    def repin(self, name):
        self.climate["sha256"][name] = file_digest(self.weather / name)

    def test_cli_reports_check_results_without_writes(self):
        root = self.panel.parent
        before = {p: p.read_bytes() for p in root.rglob("*") if p.is_file()}
        output, stderr = StringIO(), StringIO()
        with (
            patch.object(checker, "load_manifest", return_value=self.inventory),
            patch("check_pilot_weather_join.verify_weather_join", return_value=self.join) as replay,
            patch("sys.argv", ["check_analysis_inputs.py", "verify-pilot", str(self.panel), str(self.weather)]),
            redirect_stdout(output), redirect_stderr(stderr),
        ):
            self.assertEqual(checker.main(), 0, stderr.getvalue())
        replay.assert_called_once_with(self.weekly, self.weather / "weather_daily.csv", self.weather / "clock_daily.csv")
        report = json.loads(output.getvalue())
        self.assertFalse(report["analysis_ready"])
        self.assertEqual(report["analysis_freeze_status"], "pending")
        self.assertEqual(report["weekly_intervals"], 2)
        self.assertEqual(report["weather_counts"], {"cell_days": 2, "clock_days": 1, "region_days": 1, "local_lag_days": 7})
        self.assertEqual(report["demography_rows"], 2)
        self.assertEqual(report["weather_sha256"], self.climate["sha256"])
        self.assertEqual(report["native_join"], self.join)
        self.assertNotIn("fixture-unused", output.getvalue())
        self.assertEqual(before, {p: p.read_bytes() for p in root.rglob("*") if p.is_file()})

    def test_receipt_index_fails_closed_and_prints_only_pinned_metadata(self):
        weekly_digest = self.staged["weekly_sha256"]
        receiving = json.dumps(self.verify(), ensure_ascii=False, indent=2) + "\n"
        exposure = {"weekly_sha256": weekly_digest, "folds": {"fixture-scoring-key": []}}
        exposure_json = json.dumps(exposure, separators=(",", ":"), sort_keys=True) + "\n"
        pins = {
            "receiving": sha256(receiving.encode("utf-8")).hexdigest(),
            "evaluation_exposure": sha256(exposure_json.encode("utf-8")).hexdigest(),
        }
        self.inventory["pilot_release_receipts"]["sha256"] = pins
        output, stderr = StringIO(), StringIO()
        command = ["check_analysis_inputs.py", "verify-pilot", str(self.panel), str(self.weather), "--receipt-index"]
        with (
            patch.object(checker, "load_manifest", return_value=self.inventory),
            patch("check_pilot_weather_join.verify_weather_join", return_value=self.join),
            patch("audit_pilot_fold_screen_support.audit_fold_screen_support", return_value=exposure) as audit,
            patch("sys.argv", command),
            redirect_stdout(output), redirect_stderr(stderr),
        ):
            self.assertEqual(checker.main(), 0, stderr.getvalue())
            audit.assert_called_once_with(self.panel, include_evaluation_exposure=True)
            self.assertEqual(json.loads(output.getvalue()), {
                "analysis_freeze_status": "pending", "analysis_ready": False,
                "weekly_sha256": weekly_digest, "receipt_sha256": pins,
            })
            self.assertNotIn("fixture-scoring-key", output.getvalue())

            output.seek(0)
            output.truncate()
            exposure["folds"]["fixture-scoring-key"].append(["JP-01", "2019-01-07"])
            self.assertEqual(checker.main(), 1)
            self.assertEqual(output.getvalue(), "")
            self.assertIn("evaluation_exposure: receipt SHA-256 mismatch", stderr.getvalue())

            exposure["weekly_sha256"] = "0" * 64
            self.assertEqual(checker.main(), 1)
            self.assertEqual(output.getvalue(), "")
            self.assertIn("receipts use different weekly panels", stderr.getvalue())

    def test_rejects_a_changed_weekly_file_and_staging_manifest(self):
        weekly = self.weekly.read_bytes()
        self.weekly.write_bytes(weekly + b"\n")
        with self.assertRaisesRegex(ValueError, "weekly.csv: SHA-256 mismatch"):
            self.verify()
        self.weekly.write_bytes(weekly)
        self.staged["weekly_sha256"] = "0" * 64
        write_json(self.panel / "manifest.json", self.staged)
        with self.assertRaisesRegex(ValueError, "panel manifest.json: weekly_sha256 disagrees"):
            self.verify()

    def test_checks_compressed_bytes_and_streamed_cell_count(self):
        self.cells.write_bytes(gzip.compress(b"cell,day\n1,2013-01-01\n"))
        with self.assertRaisesRegex(ValueError, "cell_daily.csv.gz: SHA-256 mismatch"):
            self.verify()
        self.repin(self.cells.name)
        self.delivery["outputs_sha256"][self.cells.name] = self.climate["sha256"][self.cells.name]
        write_json(self.weather / "receipt.json", self.delivery)
        self.repin("receipt.json")
        with self.assertRaisesRegex(ValueError, "cell_days: replay count disagrees"):
            self.verify()

    def test_rejects_reissued_native_join_with_different_bytes(self):
        path = self.weather / "native-join.json"
        path.write_text(json.dumps(self.join), encoding="utf-8")
        self.repin(path.name)
        with self.assertRaisesRegex(ValueError, "native-join.json: replay differs"):
            self.verify()

    def test_rejects_incomplete_staging_join_and_inconsistent_reconciliation(self):
        path = self.weather / "receipt.json"
        del self.delivery["native_join"]["weekly_sha256"]
        write_json(path, self.delivery)
        self.repin(path.name)
        with self.assertRaisesRegex(ValueError, "receipt.json: embedded native join disagrees"):
            self.verify()
        self.delivery["native_join"]["weekly_sha256"] = self.staged["weekly_sha256"]
        write_json(path, self.delivery)
        self.repin(path.name)
        path = self.weather / "independent-cell-reconciliation.json"
        self.reconciliation["clock_day_rows"] = 0
        write_json(path, self.reconciliation)
        self.repin(path.name)
        with self.assertRaisesRegex(ValueError, "independent-cell-reconciliation.json: counts"):
            self.verify()

    def test_rejects_missing_terminal_day_even_with_matching_staging_digest(self):
        day = self.panel / "demography/JP-01.csv"
        day.write_text("date,population,births\n2013-01-01,1000,1\n", encoding="utf-8")
        self.staged["locations"]["JP-01"]["demography_sha256"] = file_digest(day)
        write_json(self.panel / "manifest.json", self.staged)
        with self.assertRaisesRegex(ValueError, "JP-01.csv: expected the full daily model window"):
            self.verify()

    def test_rejects_a_different_population_with_valid_dates_and_staging_digest(self):
        day = self.panel / "demography/JP-01.csv"
        day.write_text("date,population,births\n2013-01-01,1002,1\n2013-01-02,1001,\n", encoding="utf-8")
        self.staged["locations"]["JP-01"]["demography_sha256"] = file_digest(day)
        write_json(self.panel / "manifest.json", self.staged)
        with self.assertRaisesRegex(ValueError, "JP-01.csv: SHA-256 mismatch with the pinned flat pilot demography"):
            self.verify()


if __name__ == "__main__":
    unittest.main()
