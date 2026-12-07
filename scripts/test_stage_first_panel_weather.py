from datetime import date, datetime, timedelta, timezone
import importlib.util
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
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


    def test_extract_resumes_verified_tiles_after_a_failed_read(self):
        import numpy as np
        from stage_first_panel_weather import extract, read_tile

        class Axis:
            def __init__(self, values):
                self.values = np.asarray(values)
                self.is_unique = len(set(self.values)) == len(self.values)

            def to_index(self):
                return self

            def get_loc(self, value):
                return int(np.flatnonzero(self.values == value)[0])

            def __getitem__(self, selection):
                return Axis(self.values[selection])

            def to_numpy(self):
                return self.values

        class Source(dict):
            pass

        fields = {"t2m": "K", "d2m": "K", "sp": "Pa"}
        source = Source({name: SimpleNamespace(dims=("valid_time", "latitude", "longitude"), dtype=np.float32,
                                              attrs={"units": unit}, encoding={"chunks": (24, 1, 1)})
                         for name, unit in fields.items()})
        source.valid_time = Axis(np.arange(np.datetime64("2012-12-23T15", "h"), np.datetime64("2012-12-25T15", "h")))
        source.latitude = Axis([41.0])
        source.longitude = Axis([140.0, 140.25])
        temperature = np.arange(96, dtype=np.float32).reshape(48, 1, 2) + 250
        group = {"t2m": temperature, "d2m": np.full_like(temperature, 240), "sp": np.full_like(temperature, 100000)}
        location = "JP-01", "Asia/Tokyo"
        weights = {location: {(41.0, 140.0): 2.0, (41.0, 140.25): 1.0}}
        start = datetime(2012, 12, 23, 15, tzinfo=timezone.utc)
        calendars = {location: ([date(2012, 12, 24), date(2012, 12, 25)],
                                [start + timedelta(days=i) for i in range(3)], [24, 24])}

        def run(directory=None, snapshot="test-snapshot"):
            return extract(source, group, weights, calendars, fields, np, OSError,
                           checkpoint_dir=directory, snapshot=snapshot)

        def fail_second_tile(group, tile, *args):
            if tile == (0, 1):
                raise OSError("simulation interrupted the second tile")
            return read_tile(group, tile, *args)

        expected, expected_receipt = run()
        with TemporaryDirectory() as temporary:
            checkpoint = Path(temporary)
            with patch("stage_first_panel_weather.read_tile", side_effect=fail_second_tile):
                with self.assertRaisesRegex(OSError, "interrupted the second tile"):
                    run(checkpoint)
            self.assertEqual(len(list(checkpoint.rglob("*.npz"))), 1)
            with patch("stage_first_panel_weather.read_tile", wraps=read_tile) as read:
                resumed, receipt = run(checkpoint)
                self.assertEqual([call.args[1] for call in read.call_args_list], [(0, 1)])
            self.assertEqual(receipt.pop("checkpoint_tiles_reused"), ["0,0"])
            self.assertEqual(receipt, expected_receipt)
            for point in weights[location]:
                np.testing.assert_array_equal(resumed[location][point], expected[location][point])

            corrupt = next(checkpoint.rglob("*-0-1.npz"))
            corrupt.write_bytes(b"incomplete archive")
            with patch("stage_first_panel_weather.read_tile", wraps=read_tile) as read:
                receipt = run(checkpoint)[1]
                self.assertEqual(receipt.pop("checkpoint_tiles_reused"), ["0,0"])
                self.assertEqual(receipt, expected_receipt)
                self.assertEqual([call.args[1] for call in read.call_args_list], [(0, 1)])
                read.reset_mock()
                self.assertEqual(run(checkpoint, snapshot="different-snapshot")[1]["checkpoint_tiles_reused"], [])
                self.assertCountEqual([call.args[1] for call in read.call_args_list], [(0, 0), (0, 1)])
                read.reset_mock()
                weights[location][(41.0, 140.0)] = 3.0
                self.assertEqual(run(checkpoint)[1]["checkpoint_tiles_reused"], [])
                self.assertCountEqual([call.args[1] for call in read.call_args_list], [(0, 0), (0, 1)])


if __name__ == "__main__":
    unittest.main()
