# Weekly reporting dispersion in the four-location pilot

5 December 2026. The pinned NESID and historical NREVSS exports supply 207 complete 2013–2016 weeks each for Hokkaido and Okinawa and 208 each for HHS Regions 1 and 5. The comparison uses the agreed local interval rule and retains every eligible week. Japan's designated paediatric sentinel network count is an exposure in the calendar mean. The US likelihood conditions on the reported PCR test count. [Pilot transfer protocol](../modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Surveillance pins and coverage](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md)

## Calendar baseline

Hold out one of the four training calendar years at a time, assigning each week by its local midpoint. Fit each location separately using the other three years, with an intercept and either two or four annual sine–cosine pairs. The phase uses the midpoint's position within its leap or common year. For Japan, fit a Poisson mean with a log site-count offset. For the US, fit a binomial mean with logistic positivity and its observed test total. Freeze the mean for both likelihoods in each comparison.

For Japan, compare Poisson counts with NB2 counts at the same mean. For the US, compare binomial and beta-binomial positives at the same probability and test count. Select the NB2 shape or beta-binomial concentration by the largest training log likelihood over 49 log-spaced values from 0.1 to 100,000. Lower shape or concentration increases the variance. Score both families and compute their central 95% count intervals on exactly the same held weeks. The fits and scores stay within 2013–2016. Sites, tests and calendar dates are available when forming each prediction. [Package parameterizations](../modelling-methodology.md#aggregate-observation-interface)

## Results

Each row summarizes the eight held-year comparisons for one location across two calendar means. The coverage columns pool the four separate held-year evaluations within each harmonic setting. No fitted dispersion reached a search boundary.

| Location | Fitted shape or concentration range | Log-score gain per week across folds | Interval coverage with two harmonics, baseline → dispersed | Interval coverage with four harmonics, baseline → dispersed |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | NB2 5.62–10.00 | 3.800–19.029 | 68/207 → 176/207 | 71/207 → 171/207 |
| Okinawa | NB2 7.50–13.34 | 0.874–1.760 | 140/207 → 191/207 | 145/207 → 191/207 |
| HHS Region 1 | Beta-binomial 177.83–421.70 | 0.032–0.871 | 172/208 → 192/208 | 175/208 → 193/208 |
| HHS Region 5 | Beta-binomial 316.23–421.70 | 1.015–8.542 | 131/208 → 188/208 | 129/208 → 186/208 |

The dispersed likelihood improves the held log score in all 32 comparisons and improves pooled coverage for both calendar designs at each location. Hokkaido coverage remains about 83–85%, below the nominal 95%. Residual variation includes shifts in epidemic timing and intensity, calendar-mean error and surveillance variation. These are calendar-baseline sensitivity values. They cannot identify reporting scales, contributor dependence or observation noise separately from transmission variation. The calendar-year folds can split adjacent weeks of a winter season, and the intervals describe marginal weekly predictions.

Will can carry NB2 and beta-binomial candidates into the training-only renewal comparison, using matched weeks, frozen evaluation outcomes and a fresh dispersion check against renewal means. The range in this table supplies starting values for that check. Empirical blind transfer still needs independently justified reporting scales and target initial states. [Transfer and reporting scales](../modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The [within-country calendar transfer check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-06_will_pilot_calendar_transfer.md) carries a donor's full calendar shape and dispersion to the other pilot location in its country. Before each 2015 or 2016 score window, one target reporting multiplier is fitted on earlier complete weeks. The multiplier improved 14 of 16 scores and reduced both 2016 HHS Region 1 scores. Keep the blind and calibrated comparisons paired at evaluation and assess them separately for each location. The 2017 tuning and 2018–2019 final evaluation windows remain reserved.

## Replay

Use the [pinned surveillance files](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations), the repository's workbook readers, NumPy 2.3.5 and SciPy 1.17.0. From the repository root, produce the fold summaries, weekly score and interval replay, and software and digest record under an ignored results directory.

```sh
python3 -B scripts/audit_pilot_reporting_dispersion.py data/raw/surveillance-audit \
    --output results/pilot-reporting-dispersion
```

The replay verified all 29 surveillance pins. An independent calculation with Julia 1.11.2 matched both log masses on all 1,660 rows within `1.6e-11`, and an aggregation check matched the 32 scores and interval counts. Replacing counts in each held year left its mean predictions, fitted dispersion and intervals identical and changed its score.
