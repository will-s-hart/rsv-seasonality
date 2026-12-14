# Verification of paired pilot evaluation weeks

9 December 2026 · Starting main `ee2875d950921e05af75dc4ef6894bddb791ac33` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The paired verifier checks the two native key files from a scoring comparison against the exact pinned evaluation exposure receipt. A match requires the selected fold, all expected locations, and both endpoints of every shared week. Duplicate intervals and columns with outcome values fail verification. The JSON records both file digests and the baseline and common exposures by location. [Command and file contract](../notes/pilot/pilot-geographic-holdouts.md#verify-the-keys-summed-in-a-paired-evaluation)

| Scoring fold | Baseline intervals | Common at 100 PCR tests | Common with the retrospective flag screen |
| --- | ---: | ---: | ---: |
| All locations | 414 | 414 | 413 |
| Hokkaido | 104 | 104 | 104 |
| Okinawa | 104 | 104 | 104 |
| HHS Region 1 | 103 | 103 | 103 |
| HHS Region 5 | 103 | 103 | 102 |
| Japan | 208 | 208 | 208 |
| United States | 206 | 206 | 205 |

The replay independently generated example files for the seven folds and six screens by local date, location, observation availability, PCR tests and the supplied flag. All 42 pairs and their location-specific week and exposure totals agreed with the pinned receipt. Both scorers' example files used the same common support in opposite row orders. The verifier rejects full baseline support on either side of a paired flag comparison because it includes the Region 5 interval from 30 December 2018 to 5 January 2019. That interval contains 6,758 reported tests. [Prior evaluation exposure audit](2026-12-08_will_pilot_evaluation_exposure.md)

The panel rebuild checked 29 surveillance and four committed demographic inputs. The weekly panel SHA-256 is `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The exposure receipt reproduced SHA-256 `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2` and the release check reports `analysis_ready = false`. Fixtures reject a wrong location, a calibration interval, changed week ends, duplicate intervals, extra columns and changed receipt bytes. [Release receipt index](../data/README.md#pilot-release-receipt-index)

This replay used example key files and verified calendar and exposure support. After the joint scoring freeze, Will can check both emitted key files alongside the score records, with Torkel supplying the model run and fixed prediction identifiers. [Joint decision #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
