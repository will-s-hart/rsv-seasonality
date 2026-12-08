import csv
from datetime import date
import importlib.util
from io import StringIO
import unittest
from unittest.mock import patch

if importlib.util.find_spec("numpy"):
    import numpy as np

    import audit_pilot_target_weather as audit


@unittest.skipUnless(importlib.util.find_spec("numpy"), "requires NumPy")
class TargetWeatherTests(unittest.TestCase):
    def test_reference_excludes_all_locations_in_the_query_year(self):
        points = np.array([(0, 0), (0, 0), (3, 4), (3, 4)])
        years = np.array([2013, 2013, 2014, 2014])
        np.testing.assert_array_equal(audit.reference_distances(points, years), [5, 5, 5, 5])

    def test_opening_lag_and_country_pool_use_the_fold_scaling(self):
        opening = date(2012, 12, 31)
        next_week = opening + 7 * audit.DAY
        weeks = {"JP-01": {opening: "unassigned", next_week: "train"}}
        raw_days = [opening + offset * audit.DAY for offset in range(-7, 14)]
        dates = (date(2013, 1, 1), date(2014, 1, 1))
        weather = {("JP-01", day): (float(i), float(i)) for i, day in enumerate(raw_days)}
        weather.update({("JP-47", dates[0]): (2, 2), ("JP-47", dates[1]): (4, 4),
                        ("hhs1", dates[0]): (0, 0), ("hhs1", dates[1]): (10, 10)})
        stream = StringIO()
        writer = csv.writer(stream)
        writer.writerow(audit.DAY_FIELDS)
        with patch.object(audit, "REFERENCE_DAYS", dates):
            result = audit.compare_target(
                writer, "JP-01", ["JP-01"], ["JP-47", "hhs1"], weeks, weather, [0, 7],
            )
        self.assertEqual(result["weather_mean"], [4, 4])
        stream.seek(0)
        rows = list(csv.DictReader(stream))
        opening_rows = {(row["pool"], row["lag_days"]): row for row in rows
                        if row["model_date"] == opening.isoformat()}
        baseline = opening_rows["all_retained", "0"]
        lagged = opening_rows["all_retained", "7"]
        same_country = opening_rows["same_country", "7"]
        self.assertEqual(baseline["weather_date"], "2012-12-31")
        self.assertEqual(lagged["weather_date"], "2012-12-24")
        self.assertEqual(lagged["period"], "opening")
        self.assertEqual(lagged["nearest_location_id"], "hhs1")
        self.assertEqual(float(lagged["distance"]), 0)
        self.assertEqual(same_country["nearest_location_id"], "JP-47")
        self.assertEqual(same_country["temperature_standardised"], lagged["temperature_standardised"])
        opening_summary = next(row for row in result["targets"]["JP-01"]["same_country"]["lags"]["7"]
                               if row["period"] == "opening" and row["season"] == "all")
        self.assertEqual(opening_summary["days"], 7)
