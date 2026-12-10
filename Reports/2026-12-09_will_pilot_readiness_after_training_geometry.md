# Pilot readiness after verification of the training geometry

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The four-location data and the baseline training geometry are verified on current main. The receipts can accompany the proposed training profile once Will and Torkel record its settings. The input manifest records the verified support and keeps `analysis_freeze_status = "pending"`.

| Acceptance item | Evidence or required action |
| --- | --- |
| Panel staging | The rebuild on 29 pinned surveillance and four demographic inputs matched 1,460 native weekly intervals, eight unassigned crossing weeks and 10,224 daily demography rows. [Staging and verification](../notes/modelling-methodology.md#first-pilot-inputs) |
| Weather receiving | The six delivery artifacts matched their pins. The native join verified 6,038,634 cell-days, 12,810 clock-days, 10,248 regional days and both HHS Region 5 clocks. [Receiving procedure](../data/README.md#receiving-check-for-the-four-location-pilot) |
| Baseline and screened training support | Both measured lags reproduced the same 4,150 baseline fold-by-interval keys and all four location-specific exposure totals. The published screen comparison covers six masks and both lags. [Merged diagnostic #194](https://github.com/will-s-hart/rsv-seasonality/pull/194) · [Screened geometry](2026-12-09_will_pilot_training_weather_days.md) |
| Actual training profile | Torkel can record the selected lag and daily propagation, opening and donor rules, fitted reporting laws and background, and the native interval keys used in the likelihood. Will can reconcile the matching keys, exposures and regional PCR scores. [Profile specification](https://github.com/will-s-hart/rsv-seasonality/pull/199) · [Paired score handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7552261719) |
| Input and methods freeze | Will and Torkel can record the source versions, observation and opening settings, blind transfer inputs, and the scoring terms and common keys. The 2018–2019 outcomes remain reserved for the agreed comparison. [Release issue #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) |

The rebuilt release index reproduced SHA-256 `189ddbd881722896a9b0cdb0d6b5abe25336c2e7edd0ada485166b2af8827d99`. It binds the verified receiving and evaluation exposure receipts to the same weekly panel. The scoring receipt records dates and denominators. The status remains `analysis_ready = false`. [Receipt index procedure](../data/README.md#pilot-release-receipt-index)

The fixed-lag outputs reproduced key file SHA-256 `a747f54ad762aad32a76c95656c6a4d32998a419a1c747c2a623c1ebcf8a8271` and the same denominator receipt SHA-256 `ade8b650cb6dcc32d46eae5b5b9c439efb703a6b9297093f8ddf68f3f31992f9` at both lags. Its all-location fold contains 830 distinct intervals and 29,519 and 7,035 site-weeks for Hokkaido and Okinawa, with 53,365 and 344,733 reported tests for HHS Regions 1 and 5. The 252-comparison screen replay reproduced its published digest `e327822ddbcce2db1a0b811089d9942c637188d8d29fc66a1180eb8fefb1c4e6`. [Fixed-lag replay](2026-12-08_will_fixed_lag_weather_support.md) · [Screen comparison](2026-12-09_will_pilot_training_weather_days.md)
