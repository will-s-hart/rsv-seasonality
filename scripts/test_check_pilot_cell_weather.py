from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_pilot_cell_weather import compare_means, reconcile_cells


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


if __name__ == "__main__":
    unittest.main()
