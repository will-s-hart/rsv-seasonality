import unittest

from check_japan_foreign_births import MONTHS, NATIONALITIES, monthly_birth_bounds


class JapanForeignBirthBoundsTests(unittest.TestCase):
    def test_pooled_bounds_respect_shared_national_margin(self):
        by_nationality = dict.fromkeys(NATIONALITIES, (0,) * 13)
        by_nationality[NATIONALITIES[0]] = (10, 8, 2) + (0,) * 10
        areas = {
            "01": (4, 4) + (0,) * 8,
            "47": (3, 3) + (0,) * 8,
        }
        baseline = {
            ("2013", month, code): (count,)
            for month in MONTHS
            for code, count in (("01", 100), ("47", 50))
        }

        result = monthly_birth_bounds(by_nationality, areas, baseline, "2013")

        self.assertEqual(result["01"]["01"]["min_appendix_births"], 2)
        self.assertEqual(result["47"]["01"]["min_appendix_births"], 1)
        self.assertEqual(result["01+47"]["01"], {
            "main_births": 150,
            "min_appendix_births": 5,
            "max_appendix_births": 7,
        })
        self.assertEqual(result["01"]["02"]["max_appendix_births"], 2)
        self.assertEqual(result["47"]["02"]["max_appendix_births"], 2)
        self.assertEqual(result["01+47"]["02"], {
            "main_births": 150,
            "min_appendix_births": 0,
            "max_appendix_births": 2,
        })
        self.assertEqual(result["01+47"]["03"]["max_appendix_births"], 0)


if __name__ == "__main__":
    unittest.main()
