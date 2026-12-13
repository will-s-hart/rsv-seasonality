# Held-location weather support for the four-location pilot

8 December 2026 · Starting main `13f8cf65063f1820f0a519e6193651a281911bcf` · [Weather and likelihood issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Local source replay

A local acquisition of the 28 final JIHS workbooks and the ordered CDC NREVSS export matched all 29 source pins. The rebuilt panel matched the previously recorded weekly and four daily demography hashes. It covers 1,460 weeks, eight crossing weeks and 10,224 demographic rows including the four terminal dates. The observation fold and exposure receipt reproduced SHA-256 `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2`. [Source pins](../scripts/surveillance_sources.sha256) · [Panel and exposure provenance](../notes/pilot-geographic-holdouts.md)

A cold run of the pinned public Earthmover ERA5 snapshot `VKGPX45BPEQJMVZZXZEG` completed all 41 tiles locally. All three weather data files matched the published bytes, including the 6,038,634 cell-days. An independent streaming reconciliation reproduced the pinned receipt `298f2df89300438f28ddb43414542a73e54d4d326977f25ae3043642356a7459`. The native join reproduced `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b`, covering both Region 5 clocks and seven preceding weather dates per location. The new extraction receipt has its own timestamp and cold-run checkpoint metadata. Its SHA-256 is `40f2f682dc18d022c7720b51dbadcb74817b3cb26da80ccf90095eeef1e29d18`. The pinned delivery remains the reference for cross-run comparisons. [Inventory and published pins](../data/analysis-inputs.toml) · [Staging command](../notes/data-sources.md#stage-the-four-location-daily-weather)

## Support by held location

For each target model day, the diagnostic finds the closest pair of temperature and specific humidity in the retained 2013–2016 weather. It uses the fold's location-balanced training means and population standard deviations. The comparison percentile comes from a reference replay that excludes a day's entire calendar year from the neighbour pool. The same-country check keeps the fold scaling and derives a percentile using the smaller same-country pool. For lags of zero and seven days, model period and season are assigned by model date and the weather is read from that date minus the lag. The initial crossing week is reported separately from later unassigned dates. [Method and run command](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

The table gives the fraction of 2018–2019 model days in complete evaluation weeks whose weather distance exceeds the corresponding retained reference's 95th percentile. The two values in each cell are for lags of zero and seven days. The output also records medians, 95th-percentile distances and seasonal counts.

| Retained-to-held comparison | Evaluation days | All retained weather | Same-country weather |
| --- | ---: | ---: | ---: |
| Single-location fold, Hokkaido | 728 | 5.9% / 5.9% | 80.2% / 80.2% |
| Single-location fold, Okinawa | 728 | 40.7% / 40.7% | 73.9% / 74.0% |
| Single-location fold, HHS Region 1 | 721 | 13.0% / 13.0% | 13.7% / 13.7% |
| Single-location fold, HHS Region 5 | 721 | 2.6% / 3.5% | 1.9% / 2.5% |
| US to Hokkaido | 728 | 4.4% / 4.4% | — |
| US to Okinawa | 728 | 40.1% / 40.1% | — |
| Japan to HHS Region 1 | 721 | 17.9% / 18.6% | — |
| Japan to HHS Region 5 | 721 | 8.9% / 9.7% | — |

At lag zero, 175 of 184 Okinawa summer days exceeded the all-retained threshold in both folds that held Okinawa. Against Okinawa alone, every Hokkaido winter evaluation day exceeded the threshold. At each of the two tested lags, the geographic support is much thinner for a Japan-specific curve in either Japan single-location fold. These distances quantify weather coverage. Model transfer performance and the lag choice require separate evidence.

## Screened calendar and validation

The observation receipt retains 830 all-location training weeks at baseline, 794 at a 100-test floor, 827 with the supplied CDC flag screen and 791 with both. All six published screens retain the final complete training week for each retained location. The flag screens use CDC’s supplied retrospective flags. Either cutoff-limited alternative instead flags Region 1’s 25–31 December 2016 interval under all three test floors. The last contributing training date moves from 31 to 24 December in each of the five folds retaining Region 1. The first tuning week still begins on 1 January. [Screen receipt](../notes/pilot-geographic-holdouts.md#observation-screen-support-by-fold) · [Flag reference replay](2026-12-08_will_nrevss_training_flag_reference.md) · [Propagation boundary check](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7524670144)

The proposed recurrence advances through crossing and screened weeks on the native daily grid. Under a cutoff-limited flag sensitivity, Torkel can confirm the seven daily steps between the earlier training likelihood endpoint and the first tuning prediction. Torkel can supply the actual lag, propagation bounds, donor initialization and emitted likelihood keys. Will can verify their native intervals and denominators. The observation, opening, transfer and scoring choices remain joint decisions. [Contemporaneous profile #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Seven-day profile #284](https://github.com/will-s-hart/rsv-seasonality/pull/284) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The NumPy 2.5.5 run wrote 61,320 daily distances across lags, targets and reference pools. A SciPy 1.18.1 k-d tree calculation reproduced every nearest distance within `4.44e-16`, every reference percentile within `6.94e-18`, and all seasonal and period exceedance counts. Output SHA-256 values were `bd2a4307e6f69f7eefe320257a72c7bfffdefa65081d62e25bca0dafbb3d94c2` for the daily CSV and `d947a90a773b4f300bf078477d54bdc12ff9d9d5cc0379fb0566eb84b56c62b5` for the summary. All 216 Python fixtures and 22 Julia 1.11.2 test sets passed.

The Julia baseline diagnostic at `87b4e0f822792396040b0eeb514c075cdf4544b0` also reproduced the 4,150 training keys and the design ranks at both lags. Its key and scaling files matched the published hashes. The direction files differ at the byte level and the smallest nonzero singular values are within `5.5e-4` of the published three-decimal table. The analyses use weather, date and eligibility metadata. The 2018–2019 model scores remain reserved for the joint freeze. [Baseline replay and hashes](2026-12-08_will_fixed_lag_weather_support.md)
