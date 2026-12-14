# Pair Japan notifications and site counts by release vintage

6 December 2026 · Started from live main `5ec2ebde82451d6922fbe5376c84c8b9b3394bce` · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Pairing archived notifications with their own site denominators reverses the direction of the small Okinawa holdout difference. Its archived rate is 143.41173 notifications per 100 site-weeks, compared with 143.34655 in the final annual release. Holding final site counts fixed while substituting archived notifications gives 143.28992. Two archived site denominators, totalling three fewer site-weeks, account for the difference between the paired and mixed-vintage calculations. Use the paired counts and denominators for the exposure sensitivity. [Archived denominator audit](https://github.com/will-s-hart/rsv-seasonality/pull/94) · [Archived notifications audit](https://github.com/will-s-hart/rsv-seasonality/pull/56)

## Matched retrospective weeks

The join preserves 365 diagnosis weeks per prefecture. Both vintages use the same inclusive week dates and split assignments. Each rate divides all notifications in the split by the sum of its site counts, then multiplies by 100. The Hokkaido holdout interval carries the 134–135 archived site bound for 2019 W01. Okinawa has single archived denominators throughout. The two unassigned weeks in each prefecture stay in the weekly export. [Complete local interval rule](../notes/audits/weekly-observations-2013-2019.md#stage-the-retrospective-observation-panel)

| Prefecture | Split | Weeks | Archived notifications | Final notifications | Archived site-weeks | Final site-weeks | Archived rate per 100 | Final rate per 100 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Training | 207 | 22,850 | 23,173 | 29,518 | 29,519 | 77.41039 | 78.50198 |
| Hokkaido | Tuning | 52 | 6,273 | 6,346 | 7,302 | 7,302 | 85.90797 | 86.90770 |
| Hokkaido | Holdout | 104 | 13,860 | 14,028 | 14,446–14,447 | 14,450 | 95.93687–95.94351 | 97.07958 |
| Okinawa | Training | 207 | 6,375 | 6,401 | 7,033 | 7,035 | 90.64411 | 90.98792 |
| Okinawa | Tuning | 52 | 2,314 | 2,315 | 1,768 | 1,768 | 130.88235 | 130.93891 |
| Okinawa | Holdout | 104 | 5,061 | 5,063 | 3,529 | 3,532 | 143.41173 | 143.34655 |

Archived and final notifications differ in 118 Hokkaido weeks and 16 Okinawa weeks across all 730 rows. The set of highest weekly rates is unchanged for 13 of 14 prefecture–source-year groups. In Hokkaido 2018 the peak moves from W50 in the archive to W51 in the final series. W50 has 298 notifications and 140 sites in both vintages. W51 stays at 140 sites as notifications increase from 286 to 300. These are comparisons of aggregated reports on the same support. The source and inferred pediatric site counts describe network size. Direct RSV testing and site participation need independent evidence. [Japan observation definitions](../notes/audits/weekly-observations-2013-2019.md#columns)

Five complete weeks have recorded archive postings after their split's end. The exposure estimates agree between vintages in both prefectures for all five. Hokkaido added eight, one and two notifications in 2016 W51, 2017 W51 and 2017 W52, respectively. The two pilot prefectures preserve their notification counts at 2019 W51 and W52. This replay leaves the retrospective assignments intact. A historical as-of score still needs an allowed publication lag, first-posted and intervening versions, comparable US release evidence and contemporaneous predictors. [Release dates and outstanding decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7452113942)

## Replay and validation

Use the [pinned preliminary manifest](https://github.com/will-s-hart/rsv-seasonality/blob/998f0347579cca8c3fcfcbf3237ad0a172b73e9a/data/japan-idwr-preliminary-2013-2019.csv), its 365 original CSVs and the [pinned final surveillance inputs](../scripts/surveillance_sources.sha256). Generate the site CSV with the [denominator replay at `9d1fa1e`](https://github.com/will-s-hart/rsv-seasonality/blob/9d1fa1ef732d5e4eaf4ef98ac1ddcc2c754110e3/notes/japan-preliminary-sentinel-sites-2013-2019.md#replay). Its digest is `d0a128ad5b09f3756df9d49a633cc9ec52feff03159decfef15fcba09d527b0a`. Both commands write to stdout. The weekly result has SHA-256 `b9373c8d19fc81ec8acc47d4321ba1e1d124d0f752e2a662ec96a5fc420d65a3`. The eight-row summary has SHA-256 `33aa0b80009d048e4006d813e061795df5f7bacf8d44a95faaa583fb28c0dfe9`.

```sh
python -B scripts/check_japan_paired_reporting_vintages.py \
    "$PRELIMINARY_IDWR_DIR" "$FINAL_SURVEILLANCE_DIR" "$IDWR_MANIFEST" "$IDWR_SITE_REPLAY"
python -B scripts/check_japan_paired_reporting_vintages.py \
    "$PRELIMINARY_IDWR_DIR" "$FINAL_SURVEILLANCE_DIR" "$IDWR_MANIFEST" "$IDWR_SITE_REPLAY" --summary
```

The replay checked the archive manifest and site replay digests, the 365 archived CSV hashes and all 29 final source hashes. A separate direct workbook and CSV read matched all 730 source pairs and cutoff assignments. Exact-fraction calculations matched all eight summary rows, the rate bounds and the annual maximum sets. Will can carry both vintages into the reporting sensitivity once the pilot trajectories are available. Torkel and Will can decide whether a separate comparison requires an as-of policy. [Paired replay command](../scripts/check_japan_paired_reporting_vintages.py)
