# Negative PCR test volumes in candidate US regions

2 December 2026. The conditional positivity model uses an expected background for reported negative tests. The synthetic check supplied a fixed annual wave of known amplitude and phase. This replay asks how well a region-specific annual wave trained on 2013–2016 predicts later aggregate negative-test volume. [Observation link](modelling-methodology.md#daily-renewal-implementation) · [Synthetic design](synthetic-two-country-renewal.md#design).

For each PCR week in HHS Regions 1, 2 and 5, the observed negative-test count is `rsvtest - rsvpos`. All 1,095 region-weeks in the source-label comparison have a positive count. Fit each region separately using least squares for log weekly counts, with an intercept and one pair of annual sine and cosine terms. The trend variant also adds elapsed years. Time is the week midpoint in days since 1 January 2013, divided by 365.2425. Count predictions multiply the exponentiated fitted values by the training mean of exponentiated residuals. The models are fitted once using 2013–2016 and applied to 2017, 2018 and 2019 without updating. [Pinned source audit](surveillance-audit-2013-2019.md#us-historical-nrevss) · [Replay script](../scripts/check_nrevss_background.py).

| HHS region | Expected background | 2017 observed / expected | 2018 observed / expected | 2019 observed / expected |
| --- | --- | ---: | ---: | ---: |
| 1 | Annual wave | 1.969 | 2.572 | 2.985 |
| 1 | Annual wave and trend | 0.499 | 0.364 | 0.235 |
| 2 | Annual wave | 1.377 | 1.700 | 2.550 |
| 2 | Annual wave and trend | 0.611 | 0.542 | 0.583 |
| 5 | Annual wave | 2.003 | 2.354 | 2.400 |
| 5 | Annual wave and trend | 0.941 | 0.799 | 0.588 |

Each cell divides the sum of observed negative tests by the sum of predicted negatives over that source year. The region-specific annual waves underpredict later volumes. Extrapolating the 2013–2016 log-linear trends overshoots them. The result holds when using complete observation intervals, and again when also excluding native CDC flags. Under the last sensitivity, the observed-to-expected ratios range from 1.383 to 2.939 for fixed annual waves and from 0.224 to 0.927 for waves with a trend. [Cutoff methods](weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Native flags](weekly-reporting-qa-2013-2019.md#weekly-observation-flags).

Both fitted backgrounds systematically miss aggregate volumes in later years for these candidate regions. The replay does not distinguish laboratory participation from testing practice or specimen mix. It does not test independence of positive and negative counts conditional on their means. Will can compare prespecified background sensitivities that allow nonstationary levels using training-period information and test them on later volumes. Historical participant counts, testing eligibility and repeat-testing evidence would help interpret the change. [Analysis plan](analysis-plan.md#annual-nrevss-reported-pcr-positivity).

Run from the repository root with Python and NumPy. The command verifies the original CDC file by SHA-256 and writes 54 summary rows to stdout. It also reports each support size and median absolute weekly log ratio. The run used NumPy 2.3.5. A separate calculation from the original CSV fit the normal equations and matched the complete output to printed precision.

```sh
python -B scripts/check_nrevss_background.py data/raw/surveillance-audit/nrevss.csv
```
