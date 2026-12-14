# Japan’s archived rapid posting lags and cutoff coverage

10 December 2026 · Starting GitHub main `cfe61ce190e65cdb6e74227ea90d04f04f583b02` · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

A 10-day review lag from the end of each Japan diagnosis week reaches 194 of 207 complete training weeks, 49 of 52 tuning weeks and 98 of 104 evaluation weeks in the archived rapid posting notices. At 12 days the totals rise to 200, 51 and 100. A 14-day review reaches the same weeks, and 17 days reaches all 363 complete intervals. Hokkaido and Okinawa share these national notice dates. Each eligible interval supplies one potential row per prefecture. [Pinned 365-week notice ledger](../data/japan-idwr-preliminary-2013-2019.csv) · [Complete-interval rule](../notes/audits/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs)

| Complete diagnosis intervals | Calendar weeks | ≤7 days | ≤10 days | ≤12 days | ≤14 days | ≤17 days |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Training | 207 | 0 | 194 | 200 | 200 | 207 |
| Tuning | 52 | 0 | 49 | 51 | 51 | 52 |
| Evaluation | 104 | 0 | 98 | 100 | 100 | 104 |

Each column counts an archived notice dated on or before the native Sunday end plus the stated number of calendar days. The complete-interval rules exclude 2013 W01, which begins 31 December 2012, and 2016 W52, which ends 1 January 2017. The review uses dated notices and selected bulletin colophons. Exact first-posted files, revisions and time of day still require dated evidence. [Preliminary archive audit](2026-12-03_will_japan_preliminary_vintages.md)

## Evidence at each historical cutoff

The cutoff calculation compares every complete interval’s notice date with the same local deadline. The cumulative column includes complete intervals from earlier periods. No recorded notice date equals one of these three cutoff dates. [Retrospective calendar and release history](../notes/audits/surveillance-audit-2013-2019.md#archived-preliminary-releases-across-all-365-weeks)

| Cutoff | Complete weeks with a dated notice by cutoff, ending period | Complete weeks with a dated notice by cutoff, cumulative | Complete weeks with later notice dates |
| --- | ---: | ---: | --- |
| 31 December 2016 | 206 / 207 | 206 / 207 | 2016 W51, 10 January 2017 |
| 31 December 2017 | 50 / 52 | 257 / 259 | 2017 W51, 9 January 2018, and W52, 12 January 2018 |
| 31 December 2019 | 102 / 104 | 361 / 363 | 2019 W51, 7 January 2020, and W52, 15 January 2020 |

For example, 2017 W52 qualifies at a 12-day lag and its rapid notice falls after the tuning cutoff. Both late-2019 weeks qualify at a 17-day lag and their notices fall after the evaluation cutoff. [Selected cutoff sources](2026-12-10_will_japan_boundary_bulletins.md)

## Rapid notices and printed bulletins near the two internal cutoffs

In the checked weeks at 31 December 2016, the rapid series reaches W50 and the bulletin reaches W49. W50's 9-day rapid and 19-day bulletin lags also put it on opposite sides of both the 10-day and the 17-day rules. At 31 December 2017 both editions reach W50. Its 9-day rapid and 11-day bulletin lags yield different support at 10 days even though both dates precede the cutoff. The source receipt covers selected bulletins at these boundaries. [Verified issue dates and paired sources](2026-12-10_will_japan_internal_split_bulletins.md) · [Bulletin source ledger](../data/japan-idwr-split-bulletin-sources.csv)

| Diagnosis week | Native interval end | Rapid notice (lag) | Bulletin issue (lag) |
| --- | --- | --- | --- |
| 2016 W49 | 11 December | 20 December (9 days) | 26 December (15 days) |
| 2016 W50 | 18 December | 27 December (9 days) | 6 January 2017 (19 days) |
| 2016 W51 | 25 December | 10 January 2017 (16 days) | 16 January 2017 (22 days) |
| 2017 W50 | 17 December | 26 December (9 days) | 28 December (11 days) |
| 2017 W51 | 24 December | 9 January 2018 (16 days) | 15 January 2018 (22 days) |
| 2017 W52 | 31 December | 12 January 2018 (12 days) | 15 January 2018 (15 days) |

Will can request the exact first-served rapid CSV and intervening corrections for 2016 W50 and the other boundary weeks, with their contemporaneous RSV counts and site denominators. Will and Torkel can choose the national edition, review lag and within-day rule for a separate historical sensitivity once the equivalent US releases and predictor availability at forecast origins are documented. The agreed retrospective panel uses pinned final observations and assigns them by complete diagnosis intervals. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Replay

```sh
python -B scripts/audit_japan_preliminary_posting_lags.py > results/japan-preliminary-posting-lags.json
```

The replay verifies the two committed metadata ledgers before output and reads no case or test values. The receipt SHA-256 is `4dd7d4b93cd0bd31550f483c9071802702f1637d60dfe1b4621e30a18c9e3411`. A separate SQLite query generated the 365 Sundays, reconstructed ISO weeks from their Thursdays and matched both exclusions, all 15 lag counts, six cutoff summaries and ten edition comparisons. Both ledger alterations failed the corresponding digest check. All 249 Python fixtures and Julia 1.11.2 setup passed.
