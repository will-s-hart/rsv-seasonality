from datetime import date, timedelta
from importlib.util import find_spec
import unittest

HAS_SCIENTIFIC_PYTHON = all(find_spec(name) is not None for name in ("numpy", "scipy"))
if HAS_SCIENTIFIC_PYTHON:
    from compare_pilot_calendar_pcr_concentration import complete_july_june_weeks, july_june_year


@unittest.skipUnless(HAS_SCIENTIFIC_PYTHON, "optional NumPy and SciPy dependencies")
class CompleteSeasonTests(unittest.TestCase):
    def test_training_edges_and_july_crossings_are_not_assigned(self):
        first_sunday = date(2013, 1, 6)
        training_weeks = [(first_sunday + timedelta(weeks=i), i, 1000) for i in range(208)]
        selected = complete_july_june_weeks({"hhs1": training_weeks})["hhs1"]

        self.assertEqual([sum(july_june_year(row[0]) == year for row in selected)
                          for year in (2013, 2014, 2015)], [51, 51, 51])
        starts = {row[0] for row in selected}
        self.assertEqual(min(starts), date(2013, 7, 7))
        self.assertEqual(max(starts), date(2016, 6, 19))
        for crossing in (date(2013, 6, 30), date(2014, 6, 29), date(2015, 6, 28), date(2016, 6, 26)):
            self.assertNotIn(crossing, starts)
        self.assertIn(date(2014, 1, 5), starts)


if __name__ == "__main__":
    unittest.main()
