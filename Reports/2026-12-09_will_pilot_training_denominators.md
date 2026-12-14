# Denominators on verified pilot training weeks

9 December 2026 · Starting main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Training and likelihood keys #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Add `--training-denominators` to the [training key verifier](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile) to sum denominators on the exact verified interval set. For each retained location, the receipt records the source unit, baseline-eligible training total, retained total and the exposure removed by the selected screen. The default key receipt is byte-identical. Use the [paired donor exposure check](2026-12-07_will_pilot_donor_exposure.md) for bilateral comparisons and the [common evaluation exposure receipt](2026-12-08_will_pilot_evaluation_exposure.md) for scoring on matched evaluation weeks.

Hokkaido retains 29,519 designated paediatric sentinel site-weeks and Okinawa retains 7,035 under all six screens. The table gives the US reported PCR tests in the four-location fold. A US region has the same exposure total in every fold that retains it. The 100-test screen removes 36 Region 1 weeks and 1,591 reported tests, about 3.0% of its baseline training denominator.

| Screen | Region 1 retained | Region 1 removed | Region 5 retained | Region 5 removed |
| --- | ---: | ---: | ---: | ---: |
| Baseline | 53,365 | 0 | 344,733 | 0 |
| Supplied flag | 52,658 | 707 | 341,096 | 3,637 |
| At least 25 tests | 53,225 | 140 | 344,733 | 0 |
| At least 100 tests | 51,774 | 1,591 | 344,733 | 0 |
| Supplied flag and at least 25 tests | 52,518 | 847 | 341,096 | 3,637 |
| Supplied flag and at least 100 tests | 51,067 | 2,298 | 341,096 | 3,637 |

The rebuild verified the 29 cached surveillance file digests and four committed demography inputs and reproduced the weekly panel SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. A separate calculation used the printed interval endpoints and screen rules to check all 120 retained-location entries across the six screens and seven folds. The single-fold check included only its two retained US locations. All six default receipts matched the verifier on starting main byte for byte. The two [fixed-lag baseline files](2026-12-08_will_fixed_lag_weather_support.md) kept the default receipt SHA-256 `28f52eef1451ce615adcf1730aa4d1d725afe348bec1d42e0cb5323bea151ab0` and reproduced the extended receipt SHA-256 `ade8b650cb6dcc32d46eae5b5b9c439efb703a6b9297093f8ddf68f3f31992f9`. Both baseline files failed verification on the 100-test screen with 36 extra intervals and no receipt. The focused fixture also changed denominators and other observation fields outside the retained training support and reproduced all its denominator totals. [Source pins](../scripts/surveillance_sources.sha256) · [Screen rules](../notes/audits/weekly-reporting-qa-2013-2019.md#eligibility-on-the-staged-four-location-panel)

All 222 Python fixtures, Julia 1.11.2 setup, local Markdown links and the Git whitespace check passed. The replay uses the weather diagnostic’s baseline keys and independent screen calendars. Torkel can supply the key file emitted when the likelihood selects training rows, alongside the chosen screen, lag and propagation rule. Will can attach the corresponding denominator receipt to that run. Will and Torkel still own the joint observation and evaluation freeze. [Likelihood key handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7531438799)
