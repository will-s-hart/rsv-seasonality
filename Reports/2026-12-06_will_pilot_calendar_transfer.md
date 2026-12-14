# Test one reporting multiplier with earlier pilot calendar folds

6 December 2026 · Starting main `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5` · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

A single target reporting multiplier improved 14 of 16 calendar transport scores. It lowered the 2016 HHS Region 1 score in both harmonic settings, by 0.261–0.267 log units per week. The check uses only 2013–2016 pilot training outcomes and gives a concrete case where earlier target calibration worsens later prediction. [Pilot calibration protocol](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

For each target, transfer the calendar coefficients from the other location in its country. The donor fit uses the Poisson calendar mean with site exposure for Japan and a binomial calendar mean for reported PCR positivity in the US. Estimate donor dispersion by training profile on the previously specified grid. Use that same NB2 shape or beta-binomial concentration for both target variants. For the calibrated variant, fit one multiplier to earlier complete target weeks, multiplying the Japan count mean or US odds. Score both variants on the same complete target weeks in 2015 and 2016, at two and four annual harmonics. The 2015 diagnostic uses 103 earlier weeks per location and 51 score weeks. The 2016 diagnostic uses 155 earlier weeks and 51 Japan or 52 US score weeks. [Donor mean and dispersion method](../notes/pilot/pilot-reporting-dispersion.md#calendar-baseline)

| Target | Earlier fitted multiplier range | 2015 score gain per week | 2016 score gain per week |
| --- | ---: | ---: | ---: |
| Hokkaido | 4.13–4.55 | 25.27–27.79 | 6.58–7.20 |
| Okinawa | 2.08–2.55 | 4.76–5.35 | 4.05–4.43 |
| HHS Region 1 | 0.76–0.80 | 0.510–0.522 | −0.267 to −0.261 |
| HHS Region 5 | 1.29–1.38 | 0.761–1.058 | 0.682–0.764 |

Each multiplier is conditional on its donor calendar and fixed dispersion. Both directions in Japan can favor a larger mean because the transferred weeks and seasonal count distributions differ. The scale absorbs calendar-model error alongside reporting differences. The 2017 tuning and 2018–2019 evaluation scores remain reserved. The check covers same-country calendar transport. The planned climate-response, transmission and opening-state rules and the evidence needed for cross-country observation transport are still pending.

## Replay and verification

Use the [pinned surveillance files](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations), Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0.

```sh
python -B scripts/compare_pilot_calendar_transfer.py "$SURVEILLANCE_DIRECTORY" \
    --output results/pilot-calendar-transfer
```

An independent calendar fit and score-equation replay matched all 16 comparisons and 820 weekly predictions. It used a Newton fit for the donor mean and direct log mass formulas. The maximum absolute weekly log-score difference was 0.000045 log units. Changing both locations' counts in each diagnostic score year preserved its fitted shapes, multipliers and weekly predictions in all 16 comparisons. All 152 existing Python fixtures passed. Will can apply the paired comparison to frozen empirical renewal predictions after the weather and target rule are settled. [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
