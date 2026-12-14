# Pilot weekly reporting dispersion

5 December 2026 · Started from main `a7e522d21d358e26cfe64ead5ab92707e96e477b`.

NB2 for Japan and beta-binomial for the US improved the score in all 32 held training-year comparisons against Poisson and binomial likelihoods, respectively. Within each comparison, the expected count or positivity and the held weeks match. For example, with two seasonal harmonics, central 95% interval coverage increased from 68 to 176 of 207 weeks in Hokkaido and from 131 to 188 of 208 weeks in HHS Region 5. The gains describe observed variation around a calendar baseline. The four streams' reporting uncertainty and underlying transmission variation remain unresolved separately. [Design, ranges and full results](../notes/pilot/pilot-reporting-dispersion.md)

Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0 verified all 29 source pins and generated 32 fold scores and 1,660 weekly rows. Julia 1.11.2 reproduced both weekly log masses within `1.6e-11`. The held-year perturbation left its fitted shape or concentration, predictions and predictive intervals unchanged. The 2017 tuning and 2018–2019 evaluation weeks did not enter any fit or score.

Will can reassess residual dispersion around training-fitted renewal trajectories once the four continuous weather histories are verified. Keep the observation streams separate and use identical held weeks across variants. Blind reporting scales require independent target evidence. [Transfer protocol](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
