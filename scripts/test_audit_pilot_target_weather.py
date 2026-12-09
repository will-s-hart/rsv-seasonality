import csv
from datetime import date
import importlib.util
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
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

    def test_lagged_screen_reference_keeps_model_year_and_fixed_scaling(self):
        dates = (date(2013, 1, 1), date(2014, 1, 1), date(2015, 1, 1))
        weeks = {"hhs5": {dates[0]: "train"}}
        weather = {(loc, day + i * audit.DAY): (i + k, 2 * i + k)
                   for k, loc in enumerate(("JP-01", "hhs1", "hhs5"))
                   for day in dates for i in range(-7, 7)}
        training = {
            loc: [{"week_start": day.isoformat(), "screens": {
                "baseline": True, "min_100_tests": loc == "JP-01" or day.year != 2013,
            }} for day in dates] for loc in ("JP-01", "hhs1")
        }
        streams = [StringIO() for _ in range(3)]
        writers = [csv.writer(stream) for stream in streams]
        for writer, fields in zip(writers, (audit.DAY_FIELDS, audit.SCREENED_DAY_FIELDS,
                                           audit.REFERENCE_FIELDS), strict=True):
            writer.writerow(fields)
        with patch.object(audit, "REFERENCE_DAYS", dates):
            result = audit.compare_target(
                writers[0], "hhs5", ["hhs5"], ["JP-01", "hhs1"], weeks, weather, [0, 7],
                screened_writer=writers[1], reference_writer=writers[2],
                screens=["baseline", "min_100_tests"], training=training,
            )
        records = [list(csv.DictReader(StringIO(stream.getvalue()))) for stream in streams]
        self.assertEqual(result["weather_mean"], [0.5, 0.5])
        self.assertEqual(result["weather_sd"], [0.5, 0.5])
        references = records[2]
        lagged = [row for row in references if row["lag_days"] == "7"]
        first = next(row for row in lagged if row["model_date"] == "2013-01-01")
        self.assertEqual(first["weather_date"], "2012-12-25")
        self.assertEqual(first["reference_year"], "2013")
        self.assertTrue(all(row["location_id"] != "hhs5" for row in references))
        excluded = [row for row in references if row["screen"] == "min_100_tests"
                    and row["location_id"] == "hhs1" and row["reference_year"] == "2013"]
        self.assertEqual(excluded, [])
        baseline = result["screened_targets"]["baseline"]["hhs5"]["all_retained"]["7"]
        screened = result["screened_targets"]["min_100_tests"]["hhs5"]["all_retained"]["7"]
        self.assertEqual(baseline["reference_days"], 42)
        self.assertEqual(screened["reference_days"], 35)
        for row in records[1]:
            self.assertEqual(float(row["temperature_standardised"]),
                             (float(row["temperature_c"]) - 0.5) / 0.5)
            model = date.fromisoformat(row["nearest_model_date"])
            predictor = date.fromisoformat(row["nearest_date"])
            self.assertEqual((model - predictor).days, int(row["lag_days"]))

    def test_empty_screen_and_single_year_reference_fail_explicitly(self):
        training = {"hhs1": [{"week_start": "2013-01-06", "screens": {"baseline": False}}]}
        with self.assertRaisesRegex(ValueError, "no eligible training days"):
            audit.eligible_predictor_keys(training, ["hhs1"], "baseline", 7)
        with self.assertRaisesRegex(ValueError, "two model years"):
            audit.reference_distances(np.array([(0, 0), (1, 1)]), np.array([2013, 2013]))

    def test_invalid_configuration_does_not_create_output(self):
        with TemporaryDirectory() as directory:
            output = Path(directory) / "output"
            for lags, screens in (([], []), ([8], []), ([0], ["misspelled"])):
                with self.assertRaises(ValueError):
                    audit.audit(Path("unused"), Path("unused"), output, lags, screens)
                self.assertFalse(output.exists())
