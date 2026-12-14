# Okinawa’s recovered weeks tighten the age-share bounds slightly

8 December 2026 · Starting main `cfdf605ff6f859d0da132665c853bf8e806cc3b7` · [Retrospective reporting issue](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Fixing Okinawa’s archived age counts for 2016 W01–W09 raises the lower bound on the pooled 2013–2016 summer-minus-autumn under-two share from **−26.80 to −26.09 percentage points**. The upper bound remains **+100 percentage points**, and allocations with either sign are feasible. This calculation assumes the archived age assignments carry over to the reconciled final counts. The published all-age controls agree on each week, and the final age assignments and release histories remain open. [Recovered archive and release evidence](2026-12-08_will_okinawa_legacy_workbook.md) · [Age margin and calendar methods](../notes/audits/okinawa-training-age-support.md)

| Season | Complete weeks | All-age reports | Under-two counts from final margins | Under-two counts conditional on archived weeks |
| --- | ---: | ---: | ---: | ---: |
| Winter | 51 | 549 | 0–549 | 123–536 |
| Spring | 52 | 2,412 | 1,621–2,412 | 1,634–2,404 |
| Summer | 52 | 2,951 | 2,160–2,951 | 2,181–2,951 |
| Autumn | 52 | 489 | 0–489 | 0–489 |

Assign the same 207 complete Monday–Sunday diagnosis intervals by Thursday midpoint. Retain the two crossing intervals in their source-year margins. The eight recovered winter weeks contain 123 under-two and 13 older reports. The one spring week contains 32 under-two and eight older reports. Fixing the nine rows leaves 1,341 under-two and 162 older reports to allocate among the other 2016 weeks. Their 21 older reports reduce the maximum that can go into summer by 21 while the 2016 autumn weeks can still be filled entirely with under-two reports at the lower contrast endpoint. The contrast bounds are exact at `−770/2951` and `1`. Seasonal bounds in the table each optimize one season at a time. [Complete interval policy](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

## Sources and replay

The optional command verifies the legacy ZIP and its workbook, reconciles the nine all-age totals to the pinned 2016 prefectural and national weekly controls, and checks each archived age total against its final annual margin before reducing the available capacities. The final-only replay and the all-age weekly replay matched their previous output bytes. The conditional replay matched on repetition, with SHA-256 `a206d8446e4293a4318fb265f8b1639cdb15e95c728d6ed5d5211585cf3d6b2c`. A modified ZIP failed verification before emitting bounds. An independent integer optimization allocated all 14 ages directly to each of the 209 weekly margins and matched every seasonal and contrast endpoint under both specifications. [Command and required originals](../notes/audits/okinawa-training-age-support.md#replay) · [Yearbook pins](../data/okinawa-rsv-training-age-sources.csv) · [National workbook pins](../scripts/surveillance_sources.sha256)

| Source added to the final-margin replay | SHA-256 |
| --- | --- |
| Archived `syuuho2809.zip` | `c88ce8624731584f837186887a5f711ddded01e71233d2667d1f417cf864ce86` |
| Embedded `syuuho2809.xlsx` | `aceabddd1356b895bb123af99c5c4e754183eb096f2de39b97398cd549e5dc6f` |
| Prefectural weekly control `ok-2016-03.zip` | `af68dd3ee768cdbd6d0d743c1690db58278da2721ea7681a35597254d409de99` |

All 207 Python fixtures, Julia 1.11.2 setup and `git diff --check` passed.

Will can request the revised or final 2013–2016 weekly age tables and compare the nine age allocations across releases. The recovered weeks constrain annual allocations under the stated assumption. Estimating the observed seasonal contrast for comparison with Hokkaido and assessing an age-mix adjustment still require Okinawa's weekly age counts. [Requested fields and native dates](../notes/audits/okinawa-training-age-support.md#how-to-obtain-the-weekly-age-table)
