import csv
import importlib.util
from io import StringIO
import unittest

from check_pilot_profile_score_provenance import LAWS, PROFILE_FIELDS

HAS_NUMPY = importlib.util.find_spec("numpy") is not None
if HAS_NUMPY:
    from verify_pilot_country_profile_geometry import country_geometry, verify_grid


ORIGIN = (0.5, 0.125, 0.1875)
RMS_PER_UNIT = 0.25
COORDINATES = (-0.0175, 0.0, 0.0225, 0.0625, 0.1025, 0.1425)


def saved_rows():
    for index, coordinate in enumerate(COORDINATES, start=1):
        for law in LAWS:
            yield {
                "path": "country",
                "index": index,
                "law": law,
                "coordinate": coordinate,
                "signed_rms_from_binomial_origin": (coordinate - 0.0625) * 0.25,
                "exact_loglikelihood": -10.0,
                "concentration": "inf" if law == "binomial" else 150.0,
                "converged": "true",
                "gradient_maximum": 1e-5,
                "japan_joint": 0.125,
                "us_joint": 0.125 + coordinate,
            }


def profile_bytes(rows):
    stream = StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=(*PROFILE_FIELDS, "japan_joint", "us_joint"))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8")


@unittest.skipUnless(HAS_NUMPY, "optional weather dependency")
class CountryProfileGeometryTest(unittest.TestCase):
    def test_checks_both_laws_at_the_origin_grid_and_exact_equality(self):
        self.assertEqual(
            len(verify_grid(profile_bytes(saved_rows()), ORIGIN, RMS_PER_UNIT)), len(COORDINATES),
        )

        rows = list(saved_rows())
        for row in rows:
            if row["coordinate"] == 0:
                row["coordinate"] = 1e-12
        with self.assertRaisesRegex(ValueError, "retained weather grid"):
            verify_grid(profile_bytes(rows), ORIGIN, RMS_PER_UNIT)

    def test_rejects_incomplete_grid_and_shifted_coordinates(self):
        rows = list(saved_rows())
        with self.assertRaisesRegex(ValueError, "two laws"):
            verify_grid(profile_bytes(rows[1:]), ORIGIN, RMS_PER_UNIT)
        with self.assertRaisesRegex(ValueError, "all country grid indices"):
            verify_grid(profile_bytes(rows[2:]), ORIGIN, RMS_PER_UNIT)
        with self.assertRaisesRegex(ValueError, "retained weather grid"):
            verify_grid(profile_bytes(rows), ORIGIN, 0.20)
        for row in rows[:2]:
            row["signed_rms_from_binomial_origin"] = 0.02
        with self.assertRaisesRegex(ValueError, "retained weather grid"):
            verify_grid(profile_bytes(rows), ORIGIN, RMS_PER_UNIT)

    def test_rejects_a_moved_coefficient_with_unchanged_grid_columns(self):
        rows = list(saved_rows())
        rows[1]["us_joint"] = 0.2
        with self.assertRaisesRegex(ValueError, "beta_binomial coefficients"):
            verify_grid(profile_bytes(rows), ORIGIN, RMS_PER_UNIT)

    def test_country_holdout_leaves_no_country_contrast(self):
        with self.assertRaisesRegex(ValueError, "both countries"):
            country_geometry({}, {}, ["hhs1", "hhs5"], "baseline", 0)


if __name__ == "__main__":
    unittest.main()
