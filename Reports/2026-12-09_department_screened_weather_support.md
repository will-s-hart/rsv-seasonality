# Screened training-weather support on department

9 December 2026 · Starting main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Draft support PR #165](https://github.com/will-s-hart/rsv-seasonality/pull/165)

Department reproduced the original 61,320 held-location weather distances and added 367,920 distances against lagged predictors inside eligible complete training weeks. All six published observation screens and both lags, zero and seven days, use the same retained-location calendar scaling. This supplies the screened neighbour comparison requested in the [first likelihood-profile proposal](https://github.com/will-s-hart/rsv-seasonality/pull/199). No surveillance outcome was fitted or scored.

## Measured comparison

The table gives percentages of target model days in complete 2018–2019 evaluation weeks above each pool's leave-year-out 95th percentile. Each cell shows lag zero / lag seven. The target calendars are identical across columns. The eligible baseline differs from the calendar pool because it contains only dates inside complete baseline training weeks. The 100-test sensitivity changes retained US support; Japan retains its baseline mask. Thresholds are recomputed separately, so exceedance fractions need not increase as the neighbour pool shrinks.

| Held target and reference pool | Calendar pool | Eligible baseline | Eligible 100-test screen |
| --- | ---: | ---: | ---: |
| Hokkaido, all retained locations | 5.91 / 5.91 | 5.77 / 5.77 | 7.14 / 7.14 |
| Okinawa, all retained locations | 40.66 / 40.66 | 40.66 / 40.66 | 41.35 / 41.48 |
| Region 1, all retained locations | 13.04 / 13.04 | 13.31 / 13.31 | 13.31 / 13.31 |
| Region 5, all retained locations | 2.64 / 3.47 | 2.64 / 3.47 | 3.19 / 4.16 |
| Hokkaido, US-only transfer pool | 4.40 / 4.40 | 4.40 / 4.40 | 6.04 / 6.18 |
| Okinawa, US-only transfer pool | 40.11 / 40.11 | 40.11 / 40.11 | 42.03 / 42.17 |
| Region 1, Japan-only transfer pool | 17.89 / 18.59 | 18.17 / 18.72 | 18.17 / 18.72 |
| Region 5, Japan-only transfer pool | 8.88 / 9.71 | 8.88 / 9.71 | 8.88 / 9.71 |

In the Japanese single-location folds, the same-country comparisons still flag about 80% of Hokkaido and 74% of Okinawa evaluation days. The 100-test screen does not change those Japan-only pools. Full period and seasonal summaries cover both all-retained and available same-country pools, including opening and later crossing weeks. These measurements describe extrapolation exposure; they provide neither comparative model scores nor evidence for a country-specific transmission response.

## Reproduction and input identity

The department rebuild used all 29 pinned surveillance originals from the preserved source audit and the committed demography subset. Its weekly CSV matched `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The measured regional weather matched `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`. The full weather delivery and its reconciliation remain as previously [verified on department](2026-12-07_department_weather_completion.md).

```sh
/tmp/rsv-department-weather-venv/bin/python -B scripts/audit_pilot_target_weather.py \
  data/processed/first-panel-department-20261209/weekly.csv \
  data/processed/first-panel-weather-department-20261207/weather_daily.csv \
  results/department-target-weather-20261209 \
  --screen baseline --screen unflagged \
  --screen min_25_tests --screen unflagged_min_25_tests \
  --screen min_100_tests --screen unflagged_min_100_tests
```

The command requires a new output directory. The original `days.csv` is byte-identical to the earlier replay. The additional reference CSV contains 272,440 predictor rows across folds, screens and lags. It records both model and weather dates. Leave-year-out blocks follow the model year across all retained locations, including the preceding-December predictors of early January weeks at lag seven. Scaling stays fixed to equally weighted retained locations' 2013–2016 calendar weather. The eligible reference omits crossing and screened weeks, while the proposed renewal dynamics continue through them. [Method and output contract](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

| Output | SHA-256 |
| --- | --- |
| Calendar `days.csv` | `bd2a4307e6f69f7eefe320257a72c7bfffdefa65081d62e25bca0dafbb3d94c2` |
| `screened_days.csv` | `e64a34c50f968ccfd69685ff1fc3ce204f86ae09d1c8b93578f053c7a97333b9` |
| `screened_reference.csv` | `ce2b0ee545da855b2ff4fdda8ac96e659833b847c43bb4c4d37ff32ef3bb582e` |
| `summary.json` | `f21de552645fe34a26758b38e86223f9adf49669d6b4bc5c4438b2120529a7e9` |

## Validation and next action

The measured calculation used Python 3.14.4 and NumPy 2.5.5. An independent Python calculation using NumPy 2.3.5 and SciPy 1.16.3 rebuilt every eligible reference from the pinned source rows, checked all reference keys, and recomputed nearest distances using k-d trees. All 429,240 daily rows, 272,440 reference rows and 3,192 summary groups matched, with zero discrepancy in the emitted distances, percentiles and standardised inputs. It also checked nearest-neighbour membership, lag dates, year blocks, target periods and seasons, summary counts and quantiles. The independent source and receipt remain with the ignored results under `results/department-target-weather-20261209/`.

All 228 Python fixtures passed with NumPy installed. Five support fixtures check year exclusion, fold scaling, lagged screened membership, nearest model dates, empty references and invalid configurations. The Python CI now installs NumPy so these and the existing optional weather fixtures run there. Julia 1.12.6 passed setup and all 23 test sets, including the existing dual-number gradient checks. No Julia model or environment file changed. Git whitespace validation passed.

On 13 December, the refresh reproduced all three CSV hashes from the pinned weekly panel and regional weather. The summary reproduced after substituting the original NumPy version in its metadata field. The released evaluation exposure and panel receiving receipts reproduced. The cutoff replay matched all 416 native PCR training intervals and the same Region 1 endpoint shift across both alternative flags and all three test floors. [Released panel receipts](../data/README.md#pilot-release-receipt-index) · [Flag reference replay](2026-12-08_will_nrevss_training_flag_reference.md)

The six screens described here use the supplied retrospective flags where applicable. The cutoff-limited alternatives move Region 1’s last contributing training date back seven days in the flag-screened comparisons. [Flag reference replay](2026-12-08_will_nrevss_training_flag_reference.md) · [Propagation boundary check](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7524670144)

The contemporaneous and seven-day drafts describe baseline weekly training profiles. Torkel can attach both weather-support receipts to a selected screened profile and supply its lag, native propagation bounds, donor initialization and emitted likelihood keys. Will can reconcile the native keys, denominators and paired regional PCR contributions. Will and Torkel own the joint observation, opening, transfer and scoring decisions. The draft awaits author readiness and an independent review of the refreshed head. [Contemporaneous profile #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Seven-day profile #284](https://github.com/will-s-hart/rsv-seasonality/pull/284) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
