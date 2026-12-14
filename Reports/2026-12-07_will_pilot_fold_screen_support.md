# Observation screen support across the pilot folds

7 December 2026 · 05:00 UTC scheduled run · Branch base `5addde890c6cfeeb2cacba74a52b3ae9714c2a15`

The receipt applies the six existing observation masks to the temporal baseline and six geographic folds. The table gives the baseline and 100-test training and calibration counts, baseline tuning, and the evaluation overlap with the unflagged sensitivity. No existing screen excludes a tuning week. The 100-test screen excludes 36 HHS Region 1 weeks, which affect its retained fits or its separate target calibration. The flag sensitivities omit the HHS Region 5 interval from 30 December 2018 through 5 January 2019. Each evaluation comparison that includes Region 5 loses that one week when it uses a flag sensitivity. [Run instructions and key schema](../notes/pilot/pilot-geographic-holdouts.md#observation-screen-support-by-fold) · [Observation masks](../notes/audits/weekly-reporting-qa-2013-2019.md#eligibility-on-the-staged-four-location-panel)

| Held target | Training baseline / 100 tests | Tuning baseline | Calibration baseline / 100 tests | Evaluation baseline / common unflagged |
| --- | ---: | ---: | ---: | ---: |
| None | 830 / 794 | 208 | — | 414 / 413 |
| Hokkaido | 623 / 587 | 156 | 207 / 207 | 104 / 104 |
| Okinawa | 623 / 587 | 156 | 207 / 207 | 104 / 104 |
| HHS Region 1 | 622 / 622 | 156 | 208 / 172 | 103 / 103 |
| HHS Region 5 | 622 / 586 | 156 | 208 / 208 | 103 / 102 |
| Japan | 416 / 380 | 104 | 414 / 414 | 208 / 208 |
| US | 414 / 414 | 104 | 416 / 380 | 206 / 205 |

The staged weekly digest is `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. An independent complete-date and CDC source replay matched 162 role masks and 35 evaluation intersections over 8,092 candidate week instances. It also matched all eight crossing keys and confirmed that all 20 existing fit exports kept their bytes. Replacing all 1,460 numeric outcomes, replacing derived US positivity and reversing input order preserved every receipt field except the verified input digest. The original receipt reproduced SHA-256 `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626`. All 181 Python fixtures and Julia 1.11.2 setup passed.

Use the receipt on the fit and scoring side, where response availability and the supplied source flag are relevant. The flag may depend on detections. Blind prediction still uses the denominator-only exposure file. Will can verify the masks on the weather-joined native keys and record the final observation and transfer choices with Torkel before empirical scoring. [Blind exposure export](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
