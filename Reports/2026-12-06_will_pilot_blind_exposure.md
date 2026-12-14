# Recorded weekly exposure for the six geographic pilot targets

6 December 2026 · Starting main `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5` · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

For a held location, prediction can use the recorded paediatric sentinel-site count or total reported PCR tests and the native week and model-day keys. Each export takes one held location or the two locations of a held country. A fixed column list keeps positive counts, positivity, outcome-availability fields and source flags out of the exported inputs. A PCR baseline can condition on reported total tests. Its expected negative-test background requires a separately specified rule. [Protocol and command](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions)

| Target | Native weeks | Training | Tuning | Final evaluation | Unassigned | Observed denominator range |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 365 | 207 | 52 | 104 | 2 | 119–143 sites |
| Okinawa | 365 | 207 | 52 | 104 | 2 | 30–34 sites |
| HHS Region 1 | 365 | 208 | 52 | 103 | 2 | 1–2,032 tests |
| HHS Region 5 | 365 | 208 | 52 | 103 | 2 | 286–9,962 tests |
| Japan | 730 | 414 | 104 | 208 | 4 | 30–143 sites |
| US | 730 | 416 | 104 | 206 | 4 | 1–9,962 tests |

I rebuilt the four-location panel after verifying all 29 source pins. The staged weekly file matched the steering replay byte for byte at SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. A separate read of the seven final NESID Table 14-1 workbooks and the original historical CDC PCR CSV matched every one of the 1,460 location-date denominators. Clearing counts, positivity, flags and outcome-availability fields throughout the source table produced the same six exports byte for byte after updating the input digest. Tests also verified handling of missing and zero exposure, invalid source identity and digest mismatch. All 155 Python fixtures and Julia setup on 1.10.14 and 1.11.2 passed.

The counts are calendar support before the eventual scoring screens. Use the same target weeks and exposure treatment in the blind and one-multiplier comparisons after freeze. Will owns the observation mapping, reporting scale, dispersion and PCR background rule. Will and Torkel need a documented target transmission and opening-state rule and the continuous weather join before empirical scoring. [Scoring and calibration protocol](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Observation eligibility audit](https://github.com/will-s-hart/rsv-seasonality/pull/110)
