from datetime import date, datetime, timezone
import importlib.util
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from stage_first_panel_weather import DAY, EXPECTED, dates_and_edges, read_weights


class WeatherInputs(unittest.TestCase):
    def test_clock_dates_include_lag_and_daylight_saving(self):
        for key in EXPECTED:
            location, clock = key
            with self.subTest(location=location, clock=clock):
                days, edges, lengths = dates_and_edges(*key)
                self.assertEqual(len(days), 2562)
                self.assertEqual(len(edges), 2563)
                self.assertEqual(sum(lengths), 61488)
                self.assertEqual(days[7], days[0] + 7 * DAY)
                if clock == "Asia/Tokyo":
                    self.assertEqual(days[0], date(2012, 12, 24))
                    self.assertEqual(days[-1], date(2019, 12, 29))
                    self.assertEqual(edges[0], datetime(2012, 12, 23, 15, tzinfo=timezone.utc))
                    self.assertTrue(all(length == 24 for length in lengths))
                else:
                    self.assertEqual(days[0], date(2012, 12, 23))
                    self.assertEqual(days[-1], date(2019, 12, 28))
                    start_hour = 6 if clock == "America/Chicago" else 5
                    self.assertEqual(edges[0], datetime(2012, 12, 23, start_hour, tzinfo=timezone.utc))
                    self.assertEqual(lengths[days.index(date(2013, 3, 10))], 23)
                    self.assertEqual(lengths[days.index(date(2013, 11, 3))], 25)
                    self.assertEqual(lengths.count(23), 7)
                    self.assertEqual(lengths.count(25), 7)

    def test_clock_cell_keys_and_committed_weight_pins(self):
        weights, pins = read_weights()
        self.assertEqual(len(weights), 5)
        self.assertEqual(set(pins), {"positive_cells.csv", "retained-cells.csv"})
        east = weights["hhs5", "America/New_York"]
        central = weights["hhs5", "America/Chicago"]
        self.assertEqual(len(east.keys() & central.keys()), 39)
        self.assertEqual(len(set().union(*weights.values())), 2318)
        self.assertEqual(sum(map(len, weights.values())), 2357)

    def test_failed_weight_pin_stops_before_parsing(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "positive_cells.csv"
            path.write_bytes(b"changed")
            path.with_name("SHA256SUMS").write_text("0 positive_cells.csv\n", encoding="ascii")
            with patch("stage_first_panel_weather.JAPAN_WEIGHTS", path):
                with self.assertRaisesRegex(ValueError, "incorrect weight pin"):
                    read_weights()


@unittest.skipUnless(importlib.util.find_spec("numpy"), "optional weather dependency")
class HourlyWeather(unittest.TestCase):
    def test_skinny_tile_passes_midnight_and_chunk_edges(self):
        import numpy as np
        from stage_first_panel_weather import read_tile

        axis = np.arange(50, dtype=np.float32)[:, None, None]
        temperature = axis + np.array([[250, 255], [260, 265]], dtype=np.float32)
        dewpoint = np.full_like(temperature, 250)
        pressure = np.full_like(temperature, 100000)
        group = {"t2m": temperature, "d2m": dewpoint, "sp": pressure}
        east_point, shared_point, central_point = (0, 0), (0, 0.25), (0.25, 0)
        members = [((0, 0), east_point), ((0, 1), shared_point), ((1, 0), central_point)]
        east, central = ("hhs5", "America/New_York"), ("hhs5", "America/Chicago")
        strata = {
            east: ({east_point: 1, shared_point: 1}, np.array([0, 23, 47])),
            central: ({shared_point: 1, central_point: 1}, np.array([1, 26, 49])),
        }
        result, digests = read_tile(group, (0, 0), members, (2, 2), [(0, 20), (20, 50)],
                                    0, 50, strata, group, np, OSError)
        self.assertEqual(result[east][0], [east_point, shared_point])
        self.assertEqual(result[central][0], [shared_point, central_point])
        self.assertEqual({len(digest) for digest in digests.values()}, {64})
        for key, columns in ((east, [(0, 0), (0, 1)]), (central, [(0, 1), (1, 0)])):
            edges = strata[key][1]
            expected = [[np.mean(temperature[start:stop, i, j], dtype=np.float64) - 273.15
                         for i, j in columns] for start, stop in zip(edges[:-1], edges[1:], strict=True)]
            np.testing.assert_allclose(result[key][1][:, :, 0], expected, rtol=0, atol=1e-12)
        with self.assertRaisesRegex(ValueError, "Invalid sp"):
            pressure[21, 0, 1] = np.nan
            read_tile(group, (0, 0), members, (2, 2), [(0, 20), (20, 50)], 0, 50,
                      strata, group, np, OSError)


if __name__ == "__main__":
    unittest.main()
