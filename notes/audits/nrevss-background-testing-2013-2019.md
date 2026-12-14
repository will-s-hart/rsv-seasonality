# Negative PCR test volumes in candidate US regions

2 December 2026. The conditional positivity model uses an expected background for reported negative tests. The synthetic check supplied a fixed annual wave of known amplitude and phase. This replay asks how well a region-specific annual wave trained on 2013–2016 predicts later aggregate negative-test volume. [Observation link](../modelling-methodology.md#daily-renewal-implementation) · [Synthetic design](../synthetic/synthetic-two-country-renewal.md#design).

For each PCR week in HHS Regions 1, 2 and 5, the observed negative-test count is `rsvtest - rsvpos`. All 1,095 region-weeks in the source-label comparison have a positive count. Fit each region separately using least squares for log weekly counts, with an intercept and one pair of annual sine and cosine terms. The trend variant also adds elapsed years. Time is the week midpoint in days since 1 January 2013, divided by 365.2425. Count predictions multiply the exponentiated fitted values by the training mean of exponentiated residuals. The models are fitted once using 2013–2016 and applied to 2017, 2018 and 2019 without updating. [Pinned source audit](surveillance-audit-2013-2019.md#us-historical-nrevss) · [Replay script](../../scripts/check_nrevss_background.py).

| HHS region | Expected background | 2017 observed / expected | 2018 observed / expected | 2019 observed / expected |
| --- | --- | ---: | ---: | ---: |
| 1 | Annual wave | 1.969 | 2.572 | 2.985 |
| 1 | Annual wave and trend | 0.499 | 0.364 | 0.235 |
| 2 | Annual wave | 1.377 | 1.700 | 2.550 |
| 2 | Annual wave and trend | 0.611 | 0.542 | 0.583 |
| 5 | Annual wave | 2.003 | 2.354 | 2.400 |
| 5 | Annual wave and trend | 0.941 | 0.799 | 0.588 |

Each cell divides the sum of observed negative tests by the sum of predicted negatives over that source year. The region-specific annual waves underpredict later volumes. Extrapolating the 2013–2016 log-linear trends overshoots them. The result holds when using complete observation intervals, and again when also excluding native CDC flags. Under the last sensitivity, the observed-to-expected ratios range from 1.383 to 2.939 for fixed annual waves and from 0.224 to 0.927 for waves with a trend. [Cutoff methods](weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Native flags](weekly-reporting-qa-2013-2019.md#weekly-observation-flags).

Both fitted backgrounds systematically miss aggregate volumes in later years for these candidate regions. The replay does not distinguish laboratory participation from testing practice or specimen mix. It does not test independence of positive and negative counts conditional on their means. Will can compare prespecified background sensitivities that allow nonstationary levels using training-period information and test them on later volumes. Historical participant counts, testing eligibility and repeat-testing evidence would help interpret the change. [Analysis plan](../archive/analysis-plan-2026-12-14.md#annual-nrevss-reported-pcr-positivity).

Run from the repository root with Python and NumPy. The command verifies the original CDC file by SHA-256 and writes 54 summary rows to stdout. It also reports each support size and median absolute weekly log ratio. The run used NumPy 2.3.5. A separate calculation from the original CSV fit the normal equations and matched the complete output to printed precision.

```sh
python -B scripts/check_nrevss_background.py data/raw/surveillance-audit/nrevss.csv
```

## Forecasts from recent testing levels in HHS Regions 1 and 5

4 December 2026. The first US panel uses historical PCR from Regions 1 and 5. To allow the level of PCR testing to change, fit a separate log-count intercept for each year in 2013–2016 with one common annual harmonic per region. Start the forecasts from the 2016 intercept. Project the 2015–2016 intercept change with yearly damping factors of 0, 0.5 or 1. A forecast `h` years ahead adds the last intercept change multiplied by the sum of the first `h` powers of the damping factor. As in the previous replay, use the training mean of exponentiated residuals to return to count scale. [US geography agreement](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792)

Select one damping factor per support using the average of the two regions' median absolute weekly log ratios in 2017. This weights the regions equally. Keep the coefficients and damping fixed for evaluation in 2018–2019. Include the earlier fixed-wave and log-linear models as reference forecasts. The main support retains all flags and uses complete local weeks. There are 208 training weeks, 52 tuning weeks and 51 plus 52 evaluation weeks for each region. The alternatives use source-week labels or exclude native flags from the complete intervals.

| HHS region | Forecast | 2018 observed / predicted negatives | 2019 observed / predicted negatives | 2018 weekly median absolute log error | 2019 weekly median absolute log error |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | Annual harmonic | 2.569 | 2.963 | 0.940 | 1.112 |
| 1 | Annual harmonic and trend | 0.360 | 0.233 | 1.006 | 1.424 |
| 1 | Latest level | 1.614 | 1.862 | 0.473 | 0.652 |
| 1 | Damped recent drift | 1.467 | 1.666 | 0.378 | 0.541 |
| 1 | Recent drift | 1.252 | 1.272 | 0.230 | 0.271 |
| 5 | Annual harmonic | 2.334 | 2.401 | 0.743 | 0.864 |
| 5 | Annual harmonic and trend | 0.778 | 0.577 | 0.392 | 0.599 |
| 5 | Latest level | 1.478 | 1.521 | 0.285 | 0.406 |
| 5 | Damped recent drift | 1.116 | 1.095 | 0.160 | 0.157 |
| 5 | Recent drift | 0.698 | 0.494 | 0.466 | 0.719 |

All three supports selected the 0.5 damping factor. With complete intervals, the equal-region 2017 score was 0.202 for half damping, 0.252 for the fixed latest level and 0.220 for undamped drift. The selected forecast improved 2018–2019 median weekly log errors relative to both reference forecasts in each region and year. It still underpredicted negative counts by a larger factor in Region 1. Undamped drift had smaller errors in Region 1 and larger errors in Region 5. Both sensitivity supports reproduced that regional ordering.

At fixed expected positives `A`, the conditional model has log odds `log(A) − log(B)` for negative background `B`. Error in log background therefore enters the predicted log odds directly. The residual volume errors motivate testing how the recent-level forecasts change fitted climate effects before choosing an empirical observation model. Negative counts summarize the reported test stream, with lab participation, testing eligibility and repeat testing unresolved. The replay supplies no evidence on conditional independence of positives and negatives and fits no RSV transmission model.

```sh
python -B scripts/check_nrevss_background.py data/raw/surveillance-audit/nrevss.csv --first-panel-levels
```

The command verifies the CDC source hash. It writes 90 rows with the annual volume ratios, median log errors and the selection flag for each support. A separate raw-CSV calculation reproduced the 90 rows to printed precision. Changing both positives and negatives in evaluation years left the predictions and selection flags unchanged. The original command produced identical output before and after the change.

## Training-only use of total tests as a background proxy

7 December 2026. The [training replay](../../Reports/2026-12-07_will_pilot_pcr_background_proxy.md) measures the exact log-odds decrease `log(N / (N − Y))` from substituting reported PCR tests `N` for reported negatives `N − Y` at fixed expected positives, with `Y` the positive count. It selects complete Sunday–Saturday intervals contained in 2013–2016. The receipt shows HHS Regions 1 and 5 individually and on common dates at cutoffs of 1, 25 and 100 tests. All selected weeks have positive reported negatives. The 100-test common support retains 172 weeks. The decrease remains at least 0.1 in 34 Region 1 weeks and 47 Region 5 weeks.

```sh
python3 -B scripts/check_nrevss_background.py data/raw/surveillance-audit/nrevss.csv --total-as-background
```

Reported negatives here use training outcomes and provide a reference for the proxy comparison. A blind target background must come from retained or external evidence. The reported target total can still enter the likelihood as the number of trials. The candidate negative-test forecasts above address expected background and remain separate from [total-test support on paired donor dates](https://github.com/will-s-hart/rsv-seasonality/pull/135). [Blind observation inputs](../modelling-methodology.md#observation-inputs-for-blind-transfer)
