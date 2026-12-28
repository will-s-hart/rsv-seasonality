import contextlib
import csv
import io
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import check_surveillance_sources as native
import stage_m9_weekly as stage
from test_export_weekly_observations import nesid_fixture


CDC_HEADER = "hhs_region,repweekcode,repweekdate,rsvpos,rsvtest,outlier\n"


class StageM9WeeklyTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.cdc = self.directory / "cdc-pcr.csv"
        self.output = self.directory / "processed" / "weekly.csv"

    def run_stage(self, rows, nesid_dir=None, pilot_exports=()):
        self.cdc.write_text(CDC_HEADER + rows, encoding="utf-8")
        with contextlib.redirect_stderr(io.StringIO()):
            stage.stage_weekly(self.cdc, nesid_dir, self.output, pilot_exports)
        with self.output.open(encoding="utf-8", newline="") as stream:
            reader = csv.DictReader(stream)
            self.assertEqual(reader.fieldnames, list(stage.WEEKLY_FIELDS))
            return list(reader)

    def test_native_week_grid_and_cdc_coverage(self):
        rows = self.run_stage(
            "1,1301,05JAN2013,0,12,1\n"
            "1,1453,03JAN2015,0,0,0\n"
            "1,1701,07JAN2017,* ,18,\n"
            "10,1752,30DEC2017,5,,0\n"
        )
        self.assertEqual(len(rows), 57 * 261)
        keys = {(row["location_id"], row["week_start"]): row for row in rows}
        self.assertEqual(len(keys), len(rows))
        locations = list(dict.fromkeys(row["location_id"] for row in rows))
        self.assertEqual(locations[:47], [f"JP-{pref:02d}" for pref in range(1, 48)])
        self.assertEqual(locations[47:], [f"hhs{region}" for region in range(1, 11)])
        for location, expected in (("JP-01", (207, 52, 2)), ("hhs1", (208, 52, 1))):
            weeks = [row["split"] for row in rows if row["location_id"] == location]
            self.assertEqual(tuple(weeks.count(label) for label in ("train", "tune", "")), expected)

        for location, start, expected in (
            ("hhs1", "2012-12-30", ("2013-01-05", "1301", "0", "12", "1", "present", "")),
            ("hhs1", "2014-12-28", ("2015-01-03", "1453", "0", "0", "0", "present", "train")),
            ("hhs1", "2017-01-01", ("2017-01-07", "1701", "", "18", "", "suppressed", "tune")),
            ("hhs1", "2017-12-24", ("2017-12-30", "1752", "", "", "", "absent", "tune")),
            ("hhs10", "2017-12-24", ("2017-12-30", "1752", "5", "", "0", "incomplete", "tune")),
            ("JP-47", "2012-12-31", ("2013-01-06", "", "", "", "", "absent", "")),
            ("JP-47", "2017-12-25", ("2017-12-31", "", "", "", "", "absent", "tune")),
        ):
            with self.subTest(location=location, start=start):
                row = keys[location, start]
                fields = (
                    "week_end", "source_week_code", "count", "denominator",
                    "source_outlier", "coverage", "split",
                )
                self.assertEqual(tuple(row[field] for field in fields), expected)
        self.assertEqual(keys["hhs1", "2014-12-28"]["source_week_year"], "2014")

    def test_nesid_only_opens_supplied_training_tables_and_preserves_published_values(self):
        for year, table in ((2013, "14-1"), (2015, "8-1"), (2015, "14-1"), (2017, "8-1")):
            (self.directory / native.workbook_name(year, table)).touch()

        opened = []

        def fixture(directory, year, table):
            opened.append((year, table))
            missing = "site" if year == 2015 and table == "14-1" else None
            return nesid_fixture(directory, year, table, missing_field=missing)

        with patch.object(native, "workbook", fixture):
            rows = self.run_stage("", self.directory)
        weeks = {row["week_start"]: row for row in rows if row["location_id"] == "JP-01"}
        self.assertCountEqual(opened, ((2013, "14-1"), (2015, "8-1"), (2015, "14-1"), (2017, "8-1")))
        for start, expected in (
            ("2012-12-31", ("１週", "", "27", "", "incomplete")),
            ("2013-12-30", ("", "", "", "", "absent")),
            ("2014-12-29", ("１週", "0", "", "", "incomplete")),
            ("2015-12-28", ("５３週", "0", "28", "", "present")),
            ("2017-01-02", ("１週", "0", "", "", "incomplete")),
        ):
            with self.subTest(start=start):
                fields = ("source_week_code", "count", "denominator", "source_outlier", "coverage")
                self.assertEqual(tuple(weeks[start][field] for field in fields), expected)

    def test_final_nesid_pilot_export_fills_approved_weeks_only(self):
        pilot = self.directory / "training.csv"
        header = (
            "location_id,source_id,source_version,source_week_code,week_start,week_end,"
            "strict_period,denominator_kind,denominator,count\n"
        )
        valid = "JP-01,NESID,final_annual_2013,２週,2013-01-07,2013-01-13,train,paediatric_sentinel_sites,10,0\n"
        pilot.write_text(header + valid, encoding="utf-8")
        rows = self.run_stage("", pilot_exports=[pilot])
        present = [row for row in rows if row["coverage"] == "present"]
        self.assertEqual(len(present), 1)
        self.assertEqual((present[0]["location_id"], present[0]["count"]), ("JP-01", "0"))

        rejected = "JP-01,NESID,final_annual_2018,１週,2018-01-01,2018-01-07,tune,paediatric_sentinel_sites,,\n"
        pilot.write_text(header + rejected, encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "expected a native 2013–2017 week"):
            self.run_stage("", pilot_exports=[pilot])

    def test_invalid_cdc_input_preserves_previous_output(self):
        self.output.parent.mkdir()
        self.output.write_text("previous output\n", encoding="utf-8")
        for rows, error in (
            ("1,1801,06JAN2018,,,\n", "expected a 2013–2017 MMWR week"),
            ("1,1302,05JAN2013,0,12,0\n", "expected MMWR week code 1301"),
            ("1,1301,05JAN2013,0,12,0\n" * 2, "duplicate region and week"),
            ("1,1301,05JAN2013,12,0,0\n", "positives exceed tests"),
        ):
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                self.run_stage(rows)
            self.assertEqual(self.output.read_text(encoding="utf-8"), "previous output\n")
            self.assertEqual(list(self.output.parent.iterdir()), [self.output])


if __name__ == "__main__":
    unittest.main()
