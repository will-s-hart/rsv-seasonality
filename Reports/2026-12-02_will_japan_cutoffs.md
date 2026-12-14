# Final Japan surveillance cutoff replay

2 December 2026 · Starting commit `5ec58735f74282a0706fa8d6b2eb517f2bc2f38c`

Complete-interval assignment leaves 94 of 17,155 Japan prefecture-week observations unassigned. The 2013 opening week accounts for 1,733 final RSV reports and 3,014 paediatric sentinel-site weeks. The 2016 train–tune boundary week accounts for 1,872 reports and 3,118 site-weeks. Both weeks have training labels. The pooled training rate rises by 0.00050 reports per site-week, with every tuning and holdout assignment retained. [Replay and results](../notes/audits/weekly-observations-2013-2019.md#final-nesid-cutoff-replay)

The official JIHS downloads returned HTTP 200 after the earlier run's proxy HTTP 403. All 28 workbooks and the cached historical CDC export matched their SHA-256 pins. The surveillance audit, full weekly export, cutoff diagnostic and 131 Python fixtures passed. A separate read of the case and sentinel sheets matched the export's 94 affected rows and both workbook national controls. The verified downloads identify the final bytes used in the replay. Their first posting dates remain undocumented. [Source provenance](../notes/audits/surveillance-audit-2013-2019.md#japan-release-provenance)

Will and Torkel can now decide whether to use complete local observation intervals for the common-date evaluation and retain source-week labels as a sensitivity. [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## 6 December refresh

The accepted cutoff audit contains the two national rows. I independently read the original files and compared the 94 affected prefecture rows to the export. Both national sums matched. The pooled training totals were 421,771 notifications and 657,808 site-weeks by source label, and 418,166 and 651,676 by complete interval. The single cutoff audit now includes the row-level check and summation recipe. The retrospective rule applies to the staged native pilot and leaves historical as-of scoring pending a separate release policy. [Accepted cutoff audit and replay](../notes/audits/weekly-observations-2013-2019.md#final-nesid-cutoff-replay) · [Reporting decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7457106003)
