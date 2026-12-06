import csv
from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_pilot_weather_join import verify_weather_join


def write_table(path, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


class PilotWeatherJoinTests(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        root = Path(self.directory.name)
        self.week_file, self.weather_file = root / "weekly.csv", root / "weather.csv"
        self.weeks, self.weather = [], []
        for location in ("JP-01", "JP-47", "hhs1", "hhs5"):
            start = date(2012, 12, 31 if location.startswith("JP") else 30)
            for i in range(365):
                first, last = start + timedelta(days=i * 7), start + timedelta(days=i * 7 + 6)
                split = ""
                if date(2013, 1, 1) <= first and last <= date(2016, 12, 31):
                    split = "train"
                if first.year == last.year == 2017:
                    split = "tune"
                if first.year >= 2018 and last.year <= 2019:
                    split = "holdout"
                self.weeks.append({"location_id": location, "week_start": first, "week_end": last,
                                   "first_model_day": i * 7 + 1, "last_model_day": i * 7 + 7,
                                   "source_week_year": last.year, "strict_period": split})
            for i in range(-7, 2555):
                self.weather.append({"location_id": location, "date": start + timedelta(days=i),
                                     "temperature_c": 7.5, "specific_humidity_g_kg": 3.0})

    def run_join(self):
        write_table(self.week_file, self.weeks)
        write_table(self.weather_file, self.weather)
        return verify_weather_join(self.week_file, self.weather_file)

    def test_join_retains_crossings_and_seven_weather_only_days(self):
        self.weather.reverse()
        self.weather.append({**self.weather[-1], "date": date(2012, 12, 23)})
        result = self.run_join()
        self.assertEqual(result["unused_weather_rows"], 1)
        loc = result["locations"]
        self.assertEqual(loc["JP-01"]["first_weather_date"], "2012-12-24")
        self.assertEqual(loc["hhs5"]["first_weather_date"], "2012-12-23")
        self.assertEqual(loc["JP-01"]["weeks_by_split"], {"train": 207, "tune": 52, "holdout": 104, "unassigned": 2})
        self.assertEqual(loc["hhs5"]["weeks_by_split"], {"train": 208, "tune": 52, "holdout": 103, "unassigned": 2})
        self.assertTrue(all(row["weather_dates"] == 2562 for row in loc.values()))

    def test_missing_lag_only_weather_fails(self):
        self.weather.pop(0)
        with self.assertRaisesRegex(ValueError, "missing 1 daily weather rows for JP-01, first is 2012-12-24"):
            self.run_join()

    def test_duplicate_or_nonfinite_weather_fails(self):
        self.weather.append(self.weather[0].copy())
        with self.assertRaisesRegex(ValueError, "duplicate daily weather for JP-01"):
            self.run_join()
        self.weather.pop()
        self.weather[0]["temperature_c"] = "inf"
        with self.assertRaisesRegex(ValueError, "invalid temperature or specific humidity for JP-01"):
            self.run_join()

    def test_wrong_model_day_or_crossing_split_fails(self):
        self.weeks[0]["first_model_day"] = 0
        with self.assertRaisesRegex(ValueError, "model-day indices disagree for JP-01"):
            self.run_join()
        self.weeks[0]["first_model_day"] = 1
        self.weeks[0]["strict_period"] = "train"
        with self.assertRaisesRegex(ValueError, "complete-interval split disagrees for JP-01"):
            self.run_join()


if __name__ == "__main__":
    unittest.main()
