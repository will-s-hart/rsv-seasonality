# Weekly PCR counts implied by CDC’s precise historical tables

11 December 2026 · [Starting main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647`](https://github.com/will-s-hart/rsv-seasonality/commit/22e7bc4b6d3038052fcd9f17e03a7b376ab1f647) · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Each of nine archived CDC numeric tables for HHS Regions 1 and 5 admits one series of integer weekly test and detection counts under the published centered three-week rule, using arithmetic means of weekly tests and of weekly positivity. The reconstruction uses each table’s 50 interior points and recovers 52 native week pairs per table. The nine last displayed rows independently match the two-week means of their reconstructed pairs. The four December 2019 native pairs repeated in each region’s three 2020 captures all differ from the retrospective export. [CDC definition in the archived trend index](https://web.archive.org/web/20191214214049id_/https://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [Numeric source pins](../data/nrevss-hhs-pcr-trend-captures.csv) · [Original response dates](../data/nrevss-hhs-pcr-dashboard-timing.csv)

## Evidence near the December 2019 cutoff

The August and October 2020 numeric tables for each pilot region give the same implied counts at all four labels. The archive dates bound when these later table editions were served. Their weekly inputs may reflect a different reporting cohort or later revisions. The reports available at the December 2019 cutoff remain unverified. [Region 1 August table](https://web.archive.org/web/20200806111803id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.htm) · [Region 5 August table](https://web.archive.org/web/20200806112027id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.htm) · [Final export pin](../scripts/surveillance_sources.sha256)

| Week ending | Region 1, 2020 tables, tests / detections | Region 1, final export | Region 5, 2020 tables, tests / detections | Region 5, final export |
| --- | ---: | ---: | ---: | ---: |
| 7 December 2019 | 1,314 / 191 | 1,303 / 191 | 6,403 / 1,172 | 6,138 / 1,125 |
| 14 December 2019 | 1,343 / 206 | 1,337 / 206 | 6,980 / 1,287 | 6,640 / 1,205 |
| 21 December 2019 | 1,527 / 233 | 1,513 / 230 | 8,550 / 1,670 | 8,180 / 1,590 |
| 28 December 2019 | 1,839 / 314 | 1,835 / 314 | 10,393 / 1,824 | 9,962 / 1,735 |

For Region 5 on 7 December, the conditional upper bound from the December 2019 chart is 6,132 tests. The later tables imply 6,403, which exceeds that bound by 271. Holding the centered rule fixed, this rules out using the August or October 2020 dashboard pair as the input behind the earlier rendering. [December chart bounds](https://github.com/will-s-hart/rsv-seasonality/pull/282) · [Primary cutoff rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

The Region 1 June and July 2019 tables overlap on 47 native weeks. The pair changes only for 8 June, from 401 tests and two detections to 453 tests and two detections. That is the final week in the earlier table. That week contributes to the 1 June mean in both tables, and it becomes an interior point in the July table. Across the nine tables the retrospective export has 396 matching date and region rows when counted separately by edition. Forty-eight pairs match exactly. [June Region 1 table](https://web.archive.org/web/20190619014431id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.htm) · [July Region 1 table](https://web.archive.org/web/20190718073217id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.htm)

## Reconstruction and verification

The precise tables print tests and percent positive to seven decimal places. Given an interior printed test mean, exactly one integer sum of three tests lies within the rounding interval. Subtracting adjacent sums fixes the change in tests three weeks apart. Along each sequence of every third week, positive tests and the first three-week total bound all possible starting test counts. A similar subtraction constrains the changes in weekly positivity. The replay enumerates candidate integer detections between zero and weekly tests, discarding only candidates inconsistent with the rounded intervals. It then verifies every full three-week average against the original displays. A second check uses the implied total tests to ask whether the displayed positivity could instead come from pooling detections and tests across the three weeks. This ratio is incompatible with 418 of the 450 interior labels, including all 100 from the June 2019 pilot-region tables. The six older, coarser numeric tables and the plots remain separate evidence. [Existing dashboard source audit](../notes/audits/surveillance-audit-2013-2019.md#historical-dates-of-pcr-dashboard-files)

A separate HTML parser and exact-fraction solver using a modular congruence reproduced all nine unique solutions and all 468 date, test and detection pairs. Both implementations independently matched each last row to the two-week mean of tests and positivity. The dates in the response headers match the existing pins. A changed HTML body fails the source digest before reconstruction. The four new fixtures, all 269 Python fixtures, Julia 1.11.2 setup, the relative links and the whitespace check passed. [Replay](../scripts/reconstruct_nrevss_pcr_dashboard_weeks.py) · [Fixtures](../scripts/test_reconstruct_nrevss_pcr_dashboard_weeks.py)

With Python and lxml available, fetch the nine `decimal` rows from the table manifest under their capture timestamps with the `.html` extension. Use the unchanged pinned historical export for the final-vintage comparison. The replay emits the historical comparisons by archived edition and native week. The receipt SHA-256 is `8bbfbb458aeff83abb410ba52206dca73333414b9e0cf925d04c28af82b73916`. [Table URLs and hashes](../data/nrevss-hhs-pcr-trend-captures.csv) · [Final export retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python -B scripts/reconstruct_nrevss_pcr_dashboard_weeks.py \
  "$ARCHIVED_TABLE_DIRECTORY" "$PINNED_NREVSS_CSV" > results/nrevss-precise-dashboard-weeks.json
```

Will can ask CDC to confirm the centering and late-week calculation and identify which contributor, revision or eligibility records explain the four December pairs. The original first-served unsmoothed observations, complete reporting timestamps, contemporaneous predictors and the joint as-of rule remain open. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
