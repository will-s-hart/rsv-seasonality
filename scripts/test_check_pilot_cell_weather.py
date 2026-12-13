from copy import deepcopy
from datetime import date
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from check_pilot_cell_weather import compare_means, reconcile_cells
from check_region5_shared_cell_clocks import CENTRAL, EASTERN, audit_hourly_source


class CellWeather(unittest.TestCase):
    def setUp(self):
        self.east = "hhs5", "America/New_York"
        self.central = "hhs5", "America/Chicago"
        self.weights = {self.east: {(42.0, -85.0): 3.0},
                        self.central: {(42.0, -85.0): 1.0, (42.0, -85.25): 1.0}}
        self.days = {key: ["2013-11-03", "2013-11-04"] for key in self.weights}
        self.totals = {self.east: 3.0, self.central: 2.0}
        self.rows = [dict(location_id=key[0], time_zone=key[1], latitude=str(point[0]),
                          longitude=str(point[1]), allocated_residents=str(residents), date=day,
                          temperature_c=str(10 + index), specific_humidity_g_kg="4")
                     for key in sorted(self.weights) for point, residents in sorted(self.weights[key].items())
                     for index, day in enumerate(self.days[key])]

    def run_rows(self, rows):
        return reconcile_cells(iter(rows), self.weights, self.days, self.totals)

    def test_shared_cell_clocks_and_weighted_means(self):
        means, count = self.run_rows(self.rows)
        self.assertEqual(count, 6)
        self.assertEqual(len(means), 4)
        self.assertEqual(means[*self.east, "2013-11-03"], [10, 4])
        self.rows[0]["temperature_c"] = "20"
        means, _ = self.run_rows(self.rows)
        self.assertEqual(means[*self.central, "2013-11-03"], [15, 4])
        self.assertEqual(means[*self.east, "2013-11-03"], [10, 4])

    def test_missing_duplicate_extra_or_changed_key(self):
        for rows in (self.rows[:-1], self.rows + self.rows[:1], self.rows[:1] + self.rows,
                     list(reversed(self.rows))):
            with self.assertRaises(ValueError):
                self.run_rows(rows)
        for field, value in (("allocated_residents", "4"), ("temperature_c", "nan"),
                             ("specific_humidity_g_kg", "-1"), ("time_zone", "Asia/Tokyo")):
            with self.subTest(field=field):
                rows = deepcopy(self.rows)
                rows[0][field] = value
                with self.assertRaises(ValueError):
                    self.run_rows(rows)

    def test_aggregate_mismatch_missing_duplicate_and_nonfinite(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "aggregate.csv"
            expected = {("hhs5", "2013-11-03"): [10, 4]}
            header = "location_id,date,temperature_c,specific_humidity_g_kg\n"
            good = "hhs5,2013-11-03,10.000000001,4\n"
            path.write_text(header + good)
            self.assertLess(compare_means(path, expected, ("location_id", "date"))["temperature_c"], 1.01e-9)
            for body in ("", good * 2, good.replace("10.000000001", "10.000000002"),
                         good.replace("10.000000001", "nan")):
                path.write_text(header + body)
                with self.assertRaises(ValueError):
                    compare_means(path, expected, ("location_id", "date"))


class SharedCellSource(unittest.TestCase):
    def test_source_detects_copied_clock_mean_on_25_hour_day(self):
        cell, day = (39.5, -87.5), date(2013, 11, 3)
        source = {field: SimpleNamespace(attrs={"units": units}, dtype=SimpleNamespace(name="float32"))
                  for field, units in (("t2m", "K"), ("d2m", "K"), ("sp", "Pa"))}
        hourly = [(n, n / 2) for n in range(26)]
        shared = {EASTERN: {(cell, day): (12.0, 6.0)}, CENTRAL: {(cell, day): (13.0, 6.5)}}
        with patch("check_region5_shared_cell_clocks.read_source_values", return_value=hourly) as read:
            result = audit_hourly_source(source, [cell], [day], shared)
            self.assertEqual(result["unique_utc_cell_hours_per_field"], 26)
            _, _, start, stop = read.call_args.args
            self.assertEqual(start.isoformat(), "2013-11-03T04:00:00+00:00")
            self.assertEqual(stop.isoformat(), "2013-11-04T06:00:00+00:00")
            shared[CENTRAL][cell, day] = shared[EASTERN][cell, day]
            with self.assertRaisesRegex(ValueError, "local-day means did not match"):
                audit_hourly_source(source, [cell], [day], shared)


if __name__ == "__main__":
    unittest.main()
