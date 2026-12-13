import unittest

from summarize_pilot_profile_starts import LOCATIONS, choose_starts


class ProfileStartsTests(unittest.TestCase):
    def test_choose_japan_donors_independently_but_keep_the_us_pair_and_concentration(self):
        def fit(scores, concentration, converged=True):
            return {
                "scores_by_location": dict(zip(LOCATIONS, scores, strict=True)),
                "concentration": concentration,
                "converged": converged,
                "gradient_maximum": 0.0 if converged else 0.001,
            }

        pairs = [
            {
                "path": "weak",
                "index": 1,
                "fits": {
                    "binomial": fit((-1, -8, -3, -8), "inf"),
                    "beta_binomial": fit((-2, -5, -1, -20), 4.0),
                },
            },
            {
                "path": "country",
                "index": 2,
                "fits": {
                    "binomial": fit((-7, -1, -8, -2), "inf", converged=False),
                    "beta_binomial": fit((-3, -3, -7, -2), 5.0),
                },
            },
        ]
        result = choose_starts(pairs)
        for law, scores in (("binomial", (-18, -16, -12)), ("beta_binomial", (-15, -15, -11))):
            mixed = result[law]["saved_mixed"]
            country = result[law]["separate_country"]
            locations = result[law]["separate_japan_locations"]
            self.assertEqual([row["training_log_score"] for row in (mixed, country, locations)], list(scores))
            donors = locations["donors_by_location"]
            self.assertEqual((donors["JP-01"]["path"], donors["JP-47"]["path"]), ("weak", "country"))
            self.assertFalse(donors["JP-47"]["converged"])
            self.assertEqual(donors["hhs1"], donors["hhs5"])
            self.assertEqual(donors["hhs1"]["law"], law)
        self.assertEqual(result["beta_binomial"]["separate_japan_locations"]["us_concentration"], 5.0)


if __name__ == "__main__":
    unittest.main()
