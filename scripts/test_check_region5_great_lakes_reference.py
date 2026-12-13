from datetime import UTC, datetime, timedelta
import unittest

from check_region5_great_lakes_reference import local_window, read_metar, select_observations


class GreatLakesReferenceTests(unittest.TestCase):
    def test_station_pressure_uses_second_ma1_field_and_awos_code_is_accepted(self):
        def report(pressure):
            control = (" " * 15 + "201301010053").ljust(41) + "FM-15"
            return control.ljust(87) + "-0012C-00355" + "101235" + f"ADDMA1101555{pressure}REM"

        stamp, (air, dew, pressure), awos = read_metar(report("099325"))
        self.assertEqual(stamp, datetime(2013, 1, 1, 0, 53, tzinfo=UTC))
        self.assertAlmostEqual(air, -1.2)
        self.assertAlmostEqual(dew, -3.5)
        self.assertEqual(pressure, 99320)
        self.assertTrue(awos)
        self.assertIsNone(read_metar(report("999999"))[1][2])
        self.assertIsNone(read_metar(report("099326"))[1][2])
        self.assertIsNone(read_metar(report("099325").replace("FM-15", "FM-16")))

    def test_nearest_reports_are_bound_to_one_utc_hour_and_keep_raw_clock_window(self):
        start, stop = local_window("America/New_York")
        self.assertEqual((stop - start).total_seconds() // 3600, 8976)
        rows = [
            (start - timedelta(minutes=6), (1.0, -1.0, 99000), False),
            (start + timedelta(minutes=6), (2.0, -1.0, 99000), False),
            (start, (3.0, -1.0, None), False),
            (start + timedelta(minutes=43), (4.0, -1.0, 99000), False),
            (stop - timedelta(minutes=1), (5.0, -1.0, 99000), False),
        ]
        triple = select_observations(rows, start, stop, require_pressure=True)
        self.assertEqual(triple, {start: (-6, (1.0, -1.0, 99000), False)})
        pair = select_observations(rows, start, stop, require_pressure=False)
        self.assertEqual(pair, {start: (0, (3.0, -1.0), False)})

    def test_conflicting_tied_measurements_do_not_choose_arbitrary_values(self):
        start, stop = local_window("America/Chicago")
        observations = [(start, (1.0, -1.0, 99000), False), (start, (2.0, -1.0, 99000), False)]
        self.assertEqual(select_observations(observations, start, stop, require_pressure=True), {})


if __name__ == "__main__":
    unittest.main()
