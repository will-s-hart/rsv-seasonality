# Final Japan surveillance cutoff replay

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · PR base `5ec58735f74282a0706fa8d6b2eb517f2bc2f38c`

This runner reached the JIHS archive after the earlier proxy failure and recovered all 28 final workbooks. Their SHA-256 digests and the ordered CDC export matched the existing pins. The source audit and joint export passed. The cutoff diagnostic examined 24,455 rows and left 134 unassigned under the complete-interval rule. Of those, 94 are Japan prefecture-weeks from 2013 W01 and 2016 W52. They contain 3,605 final RSV notifications and 6,132 paediatric sentinel site-weeks. Pooled Japan training reports per site-week rise from 0.641176 to 0.641678. [Full replay](../notes/audits/weekly-observations-2013-2019.md#final-nesid-cutoff-replay).

A separate workbook read reproduced each national case and sentinel total from the 47 prefectures. The archived preliminary CSVs give eight fewer reports for 2013 W01 and 22 fewer for 2016 W52. These vintage differences matter if the project later evaluates what was known at the cutoffs. [Release provenance](../notes/audits/surveillance-audit-2013-2019.md#japan-release-provenance).

Will proposes complete local observation intervals for the retrospective comparison and source labels for sensitivity. Torkel can confirm this fits the two-country calendar implementation and say whether any derived stream needs different handling. Both owners can record the final policy in issue #34. [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34).
