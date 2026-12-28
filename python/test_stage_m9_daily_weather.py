from datetime import date, datetime, timezone
import importlib.util
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from stage_m9_daily_weather import (
    FIRST_DATES, HOUR, ORIGIN, aggregate_tile, derive_weather, fetch_tile,
    finalize_weather, load_tile, plan_tiles, save_tile, utc_calendars,
)


@unittest.skipUnless(importlib.util.find_spec("numpy"), "optional weather dependency")
class DailyWeather(unittest.TestCase):
    def test_native_utc_span_and_clock_changes(self):
        import numpy as np

        weights = {
            "JP-01": {(43, 142, "Asia/Tokyo"): 1},
            "US-09": {(42, -73, "America/New_York"): 1},
            "US-15": {(20, -155, "Pacific/Honolulu"): 1},
            "US-26": {(45, -87, "America/Detroit"): 1, (45, -87, "America/Chicago"): 2},
        }
        first, last, offsets = utc_calendars(weights, np)
        self.assertEqual(ORIGIN + int(first) * HOUR, datetime(2012, 12, 30, 5, tzinfo=timezone.utc))
        self.assertEqual(ORIGIN + int(last) * HOUR, datetime(2018, 1, 1, 10, tzinfo=timezone.utc))
        for (country, clock), hours in offsets.items():
            lengths = np.diff(hours)
            self.assertEqual(len(lengths), 1827 if country == "JP" else 1828)
            transitions = 0 if clock in {"Asia/Tokyo", "Pacific/Honolulu"} else 5
            self.assertEqual(np.count_nonzero(lengths == 23), transitions)
            self.assertEqual(np.count_nonzero(lengths == 25), transitions)
        self.assertEqual(offsets["US", "America/Chicago"][0] - offsets["US", "America/Detroit"][0], 1)

    def test_one_cell_can_supply_two_weighted_local_days(self):
        import numpy as np

        weights = {"US-26": {(45, -87, "America/Detroit"): 2, (45, -87, "America/Chicago"): 1}}
        tiles = plan_tiles(weights, [45], [273], (1, 1))
        self.assertEqual(len(tiles), 1)
        offsets = {
            ("US", "America/Detroit"): np.array([0, 23]),
            ("US", "America/Chicago"): np.array([1, 24]),
        }
        hours = np.arange(25, dtype=np.float32).reshape(-1, 1, 1)
        arrays = {"t2m": 273 + hours, "d2m": np.full_like(hours, 273),
                  "sp": np.full_like(hours, 100000), "tp": hours / 1024}
        result = fetch_tile(arrays, (0, 0), tiles[(0, 0)], (1, 1), [(0, 12), (12, 25)],
                            offsets, np, OSError)
        eastern = result["US-26", "America/Detroit"][0]
        central = result["US-26", "America/Chicago"][0]
        np.testing.assert_allclose(eastern[0], 2 * (11 - 0.15))
        np.testing.assert_allclose(central[0], 12 - 0.15)
        np.testing.assert_allclose(eastern[1], 2 * central[1])
        self.assertEqual(eastern[2], 2 * 1000 * sum(range(1, 24)) / 1024)
        self.assertEqual(central[2], 1000 * sum(range(2, 25)) / 1024)
        combined = finalize_weather({"US-26": result["US-26", "America/Detroit"] +
                                             result["US-26", "America/Chicago"]}, weights, np)
        np.testing.assert_allclose(combined["US-26"][0], (eastern + central) / 3)

    def test_missing_one_cell_hour_does_not_redistribute_or_blank_other_fields(self):
        import numpy as np

        temperature, humidity = derive_weather(
            np.full((49, 2), 273.15), np.full((49, 2), 273.16), np.full((49, 2), 100000), np
        )
        _, humidity_with_gap = derive_weather(
            np.full((1, 2), 273.15), np.array([[np.nan, 273.16]]), np.full((1, 2), 100000), np
        )
        humidity[0] = humidity_with_gap[0]
        rain = np.zeros((49, 2))
        rain[0] = np.nan  # Ending at the first opening midnight is outside both days.
        rain[48, 1] = np.nan
        daily = aggregate_tile(np.stack((temperature, humidity), axis=2), rain, [0, 1], [1, 2],
                               np.array([0, 24, 48]), np)
        np.testing.assert_array_equal(np.isnan(daily), [[False, True, False], [False, False, True]])
        self.assertEqual(daily[0, 2], 0)

    def test_unresolved_residents_keep_days_without_weather(self):
        import numpy as np

        weights = {"US-02": {(60, -151, "America/Anchorage"): 4, (60, -152, ""): 1}}
        output = finalize_weather({"US-02": np.ones((1828, 3))}, weights, np)["US-02"]
        self.assertEqual(len(output), (date(2017, 12, 31) - FIRST_DATES["US"]).days + 1)
        self.assertTrue(np.isnan(output).all())

    def test_checkpoint_round_trip_and_wrong_identity(self):
        import numpy as np

        key = ("JP-01", "Asia/Tokyo")
        offsets = {("JP", "Asia/Tokyo"): np.array([0, 24])}
        daily = {key: np.array([[0.0, np.nan, 3.0]])}
        with TemporaryDirectory() as directory:
            path = Path(directory) / "tile.npz"
            save_tile(path, daily, np)
            np.testing.assert_array_equal(load_tile(path, daily, offsets, np)[key], daily[key])
            wrong = path.with_name("wrong.npz")
            path.rename(wrong)
            self.assertIsNone(load_tile(wrong, daily, offsets, np))
            path.write_bytes(b"incomplete")
            self.assertIsNone(load_tile(path, daily, offsets, np))
