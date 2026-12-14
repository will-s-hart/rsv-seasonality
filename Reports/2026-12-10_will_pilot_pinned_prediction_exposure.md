# Pinned exposure inputs for all seven retrospective pilot folds

10 December 2026 · Will · Starting main `4d856b69b3a08c794826f7118656f98f4513d8be`

The all-location temporal fold now has the same denominator-only prediction format as the six geographic folds. Use `--target none` for all four locations and `--verify-release` to check the staged weekly input and exact output bytes against the analysis manifest. Each export gives the recorded designated paediatric sites or reported PCR tests, with inclusive native observation intervals and their model-day indices. [Run command](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) · [Fold pins](../data/analysis-inputs.toml) · [Release tracker](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Target | All rows | Training | Tuning | Evaluation | Unassigned |
| --- | ---: | ---: | ---: | ---: | ---: |
| All locations (`none`) | 1,460 | 830 | 208 | 414 | 8 |
| Hokkaido | 365 | 207 | 52 | 104 | 2 |
| Okinawa | 365 | 207 | 52 | 104 | 2 |
| HHS Region 1 | 365 | 208 | 52 | 103 | 2 |
| HHS Region 5 | 365 | 208 | 52 | 103 | 2 |
| Japan | 730 | 414 | 104 | 208 | 4 |
| US | 730 | 416 | 104 | 206 | 4 |

The temporal file hashes to `70e1489e62afde0baf4aee7a6488c707489d3a1325fab97bde1c2dfe1663559c`. Its complete evaluation weeks contain 14,450 site-weeks in Hokkaido, 3,532 in Okinawa, 82,779 PCR tests in Region 1 and 405,646 PCR tests in Region 5. The prediction file retains all native weeks, including the eight cutoff crossings. The separate scoring receipt applies the common eligibility masks after prediction. [Scoring-side exposure](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks)

I rebuilt the panel from the 29 checksummed surveillance inputs and four committed demography inputs. A separate pass over the seven original NESID Table 14-1 files and the historical CDC CSV verified all 1,460 denominators and the calendar assignment. All seven complete CSVs match their release pins. The six geographic CSVs are byte-for-byte identical to the starting main exporter. Replacing outcome counts, positivity, coverage and source flags in a staged copy leaves all seven CSV projections identical. Release verification rejects that copy even when its staging checksum is updated. The fixture also rejects a wrong output digest. The original receiving and evaluation exposure index still hashes to `189ddbd881722896a9b0cdb0d6b5abe25336c2e7edd0ada485166b2af8827d99` with `analysis_ready = false`. All 224 Python fixtures, Julia 1.11.2 setup and all 23 Julia test sets passed. [Source pins](../scripts/surveillance_sources.sha256) · [Release receipt procedure](../data/README.md#pilot-release-receipt-index)

Torkel can record the selected fold and exact exposure-file digest with each prediction. Will can verify that digest before checking the scorer’s native keys. The recorded denominators serve as exposure. The observation law, target reporting scale, opening and scoring assumptions still require agreement before evaluation. [Transfer and scoring decisions](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Fixed-prediction receipt proposal](https://github.com/will-s-hart/rsv-seasonality/pull/223)
