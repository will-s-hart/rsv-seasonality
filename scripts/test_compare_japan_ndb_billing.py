from datetime import date
import unittest

from compare_japan_ndb_billing import notification_bounds


class NotificationBoundsTests(unittest.TestCase):
    weeks = [(date(2019, 12, 9), date(2019, 12, 15), 4),
             (date(2019, 12, 16), date(2019, 12, 22), 10),
             (date(2019, 12, 23), date(2019, 12, 29), 8)]

    def test_boundary_weeks_only_in_upper_bound(self):
        self.assertEqual(notification_bounds(self.weeks, date(2019, 12, 15), date(2019, 12, 23)),
                         (10, 14))
        self.assertEqual(notification_bounds(self.weeks, date(2019, 12, 9), date(2019, 12, 30)),
                         (22, 22))

    def test_diagnosis_grid_does_not_cover_calendar_year_end(self):
        with self.assertRaisesRegex(ValueError, "extends beyond"):
            notification_bounds(self.weeks, date(2019, 12, 12), date(2020, 1, 1))
