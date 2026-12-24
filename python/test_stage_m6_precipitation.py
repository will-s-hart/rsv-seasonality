from datetime import date, datetime, timezone
import importlib.util
import unittest

from stage_m6_precipitation import HOUR, LAST_DATE, NATIVE_START, ORIGIN, local_calendar, read_tile


class NativePrecipitationCalendar(unittest.TestCase):
    def test_native_openings_closing_labels_and_dst(self):
        for location, clock, size, start, stop in [
            ("JP-01", "Asia/Tokyo", 1827, (2012, 12, 30, 16), (2017, 12, 31, 15)),
            ("JP-47", "Asia/Tokyo", 1827, (2012, 12, 30, 16), (2017, 12, 31, 15)),
            ("hhs1", "America/New_York", 1828, (2012, 12, 30, 6), (2018, 1, 1, 5)),
            ("hhs5", "America/New_York", 1828, (2012, 12, 30, 6), (2018, 1, 1, 5)),
            ("hhs5", "America/Chicago", 1828, (2012, 12, 30, 7), (2018, 1, 1, 6)),
        ]:
            with self.subTest(location=location, clock=clock):
                days, edges = local_calendar(NATIVE_START[location], LAST_DATE, clock)
                self.assertEqual(len(days), size)
                self.assertEqual(edges[0] + HOUR, datetime(*start, tzinfo=timezone.utc))
                self.assertEqual(edges[-1], datetime(*stop, tzinfo=timezone.utc))
                lengths = [(stop - start) // HOUR for start, stop in zip(edges, edges[1:])]
                self.assertEqual(sum(lengths), 24 * size)
                transitions = 0 if clock == "Asia/Tokyo" else 5
                self.assertEqual(lengths.count(23), transitions)
                self.assertEqual(lengths.count(25), transitions)


@unittest.skipUnless(importlib.util.find_spec("numpy"), "optional weather dependency")
class PrecipitationTile(unittest.TestCase):
    def test_shared_cell_sums_by_local_clock_and_keeps_final_hour(self):
        import numpy as np

        eastern = "hhs5", "America/New_York"
        central = "hhs5", "America/Chicago"
        first = last = date(2017, 3, 12)
        calendars = {key: local_calendar(first, last, key[1]) for key in (eastern, central)}
        point = 45.0, -87.0
        weights = {key: {point: 1} for key in calendars}
        opening = (calendars[eastern][1][0] - ORIGIN) // HOUR
        valid_time = np.arange(opening, opening + 25)
        # Use an increasing synthetic value so every one-hour shift changes the sum.
        metres = np.arange(25, dtype=np.float32).reshape(25, 1, 1) / 1024
        cells = [((0, 0), point)]

        totals, _, count = read_tile({"tp": metres}, cells, (1, 1), weights, calendars,
                                     valid_time, 12, np, OSError)
        self.assertEqual(count, 24)
        self.assertEqual(totals[eastern][point][0], 1000 * sum(range(1, 24)) / 1024)
        self.assertEqual(totals[central][point][0], 1000 * sum(range(2, 25)) / 1024)
        with self.assertRaisesRegex(ValueError, "Incomplete ERA5 UTC axis"):
            read_tile({"tp": metres[:-1]}, cells, (1, 1), weights, calendars,
                      valid_time[:-1], 12, np, OSError)
        metres[-1, 0, 0] = np.nan
        with self.assertRaisesRegex(ValueError, "Invalid tp cell-hours"):
            read_tile({"tp": metres}, cells, (1, 1), weights, calendars,
                      valid_time, 12, np, OSError)
