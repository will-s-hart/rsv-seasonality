# Use complete local weeks for the retrospective surveillance split

2 December 2026 · Source commit `1c12d8c57f96e5c9898887b272c49446321777e8` · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

**Yes.** Use complete local observation intervals for the primary Japan–US comparison. Train from 1 January 2013 through 31 December 2016, tune from 1 January through 31 December 2017, and hold out 1 January 2018 through 31 December 2019. Assign a row only when one period contains both endpoints, inclusive. Keep crossing weeks in the export with their original counts, denominators and coverage flags. Leave them unassigned for primary fitting, tuning and scoring. Retain the native week codes and repeat the comparison by source-week year as a sensitivity analysis. [Methodology](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

| Source and week | Inclusive local dates | By source-week year | Primary assignment |
| --- | --- | --- | --- |
| Japan 2013 W01 | 31 Dec 2012–6 Jan 2013 | Train | Unassigned at opening |
| US 2013 W01 | 30 Dec 2012–5 Jan 2013 | Train | Unassigned at opening |
| Japan 2016 W52 | 26 Dec 2016–1 Jan 2017 | Train | Unassigned at train–tune boundary |
| Japan 2017 W52 | 25–31 Dec 2017 | Tune | Tune, ends on the cutoff |
| US 2018 W01 | 31 Dec 2017–6 Jan 2018 | Holdout | Unassigned at tune–holdout boundary |

Will’s replay of the pinned CDC export found **40 of 7,300 US grid rows** unassigned. The two affected MMWR weeks each account for ten HHS regions and two assay streams. This counts grid rows, including any absent observations. [Pinned US replay on the review branch](https://github.com/will-s-hart/rsv-seasonality/blob/2c6a401bb042450029fb670b5bb8501150ce5c59/notes/weekly-observations-2013-2019.md#historical-nrevss-cutoff-replay)

For Japan, Will found **1,725 national RSV notifications in 2013 W01** and **1,850 in 2016 W52** in the contemporaneous IDWR tables. The 47 prefectures sum to the national total in each table. The preliminary postings were dated 15 January 2013 and 13 January 2017, nine and twelve days after the respective weeks ended. JIHS can revise these figures. They provide cross-checks for final case counts. Establishing what was available at a historical cutoff requires dated releases matched to the versions used. [2013 W01, p. 46](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2013/idwr2013-01-02.pdf#page=46) · [2016 W52, p. 44](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2016/idwr2016-51-52.pdf#page=44) · [Release audit](../notes/surveillance-audit-2013-2019.md#japan-release-provenance)

**Integration.** Use the same dated rows for separate, shared and partially pooled UDE comparisons. Aggregate daily predictions on the native Japan diagnosis week or US reporting week and align weather on the corresponding local dates. Continue the daily model through excluded weeks with the history needed for weather lags and observation delays. For a derived observation, require inclusive `contributor_start` and `contributor_end` spanning all source observations used. For example, a centred value labelled by the week ending 30 December 2017 includes the week ending 6 January 2018 and is unassigned. An unknown contributor span also precludes scoring. [Weekly export and contributor diagnostic](../notes/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Daily observation link](../src/observation_link.jl)

**Blocker and next action.** The four pinned final Japan workbooks needed for these weeks are absent from the supplied stage. Will can replay cases (table 8-1) and paediatric sentinel network sizes (table 14-1) for 2013 W01 and 2016 W52, report the affected final notifications and sentinel-site weeks separately, and reconcile the case totals with the weekly publications. Torkel can use the interval assignments when joining weather and model output. This decision uses the supplied audits and issue evidence. No source replay or model fit was run here. [Analysis plan](../notes/analysis-plan.md#decision-gates-and-immediate-actions) · [Workbook pins](../scripts/surveillance_sources.sha256)

## Publication record

Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-34-retrospective-surveillance-cutoffs` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/34. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-34-retrospective-surveillance-cutoffs?expand=1).

- Added `Reports/2026-12-02_2_torkel_codex.md`
- Edited `data/analysis-inputs.toml`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
