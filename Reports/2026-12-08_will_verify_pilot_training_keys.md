# Verify the native intervals supplied to pilot training

8 December 2026 · Starting main `cb046e53a64152e5ae1a174a5ce257de957ed2ea` · [Weather and likelihood tracker #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The new verifier checks a training diagnostic's recorded native intervals against the selected observation screen on the pinned four-location panel. The input uses the same four columns as Torkel’s `weeks.csv`. Both fixed-lag baseline runs reproduced the same 4,150 target-by-location-by-week keys, including all interval ends. The receipt records the exact input file and weekly panel digests, the selected screen and the retained counts by fold. [Command and inputs](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile) · [Torkel’s diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/87b4e0f822792396040b0eeb514c075cdf4544b0/Reports/2026-12-08_2_torkel_codex.md)

| Screen | Four-location training weeks | Training keys summed across seven folds |
| --- | ---: | ---: |
| Baseline | 830 | 4,150 |
| Supplied flag | 827 | 4,135 |
| At least 25 PCR tests | 813 | 4,065 |
| At least 100 PCR tests | 794 | 3,970 |
| Supplied flag and at least 25 PCR tests | 810 | 4,050 |
| Supplied flag and at least 100 PCR tests | 791 | 3,955 |

An independent date and mask calculation reproduced all six sets from the freshly staged weekly CSV. It used inclusive training cutoffs and the recorded observation availability, test volumes and source flags. The resulting baseline key file matched Torkel’s at both lags. Submitting that file as the 100-test screen failed with 36 extra intervals in the four-location fold and returned no receipt. The focused fixture checks wrong-screen data, duplicate keys, held-target training rows, tuning and evaluation rows, crossing weeks, extra columns and changes to a weekly panel with a regenerated staging digest. A separate fixture replay changed observation fields on excluded dates and in the held location and preserved the retained training support. All 222 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed. [Source pins](../scripts/surveillance_sources.sha256) · [Eligibility rules](../notes/audits/weekly-reporting-qa-2013-2019.md#eligibility-on-the-staged-four-location-panel)

| Artifact | SHA-256 |
| --- | --- |
| Staged weekly panel | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Regional weather used by Torkel’s diagnostic | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Baseline key file at either lag | `a747f54ad762aad32a76c95656c6a4d32998a419a1c747c2a623c1ebcf8a8271` |
| Baseline key receipt at either lag | `28f52eef1451ce615adcf1730aa4d1d725afe348bec1d42e0cb5323bea151ab0` |

Torkel can emit the four-column key file when the likelihood driver selects its training observations and record the chosen lag and daily propagation rule. Will can compare that file with the agreed screen and attach its receipt to the run. The baseline replay verifies the separate weather diagnostic's recorded keys. The pilot likelihood profiles and held-out scoring still depend on the joint methodological decisions. [Fixed-lag weather verification](2026-12-08_will_fixed_lag_weather_support.md)
