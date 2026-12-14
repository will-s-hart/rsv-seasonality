# Dated labels in CDC’s historical PCR trend graphics

9 December 2026 · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Eight archived CDC graphics preserve 416 labeled weekly PCR trend points for HHS Regions 1 and 5. The SVGs carry the displayed test averages and percent positive as literal text. The two 15 June 2019 graphics match all 104 dated pairs in the June tables at the graphics’ one-decimal display precision and preserve them four calendar dates earlier than those table captures. The respective CDC modification timestamps are within two seconds of each other. The September and December 2019 graphics and March 2020 graphics add six dated displays. [Graph source pins](../data/nrevss-hhs-pcr-graph-captures.csv) · [Previously pinned December graphics and June table dates](../data/nrevss-hhs-pcr-dashboard-timing.csv)

## Source dates and weekly labels

Each axis marks alternating Saturdays. The weekly bars and both sets of numeric labels align on the same 52 equally spaced positions. The rightmost bar sits one week after the last printed axis date. The file dates below come from the preserved CDC response headers and the archive capture. Each CDC modification date comes before the Saturday following the final bar’s label.

| First and final weekly labels | CDC modification date | Archive capture date | Region 1 and Region 5 graphics |
| --- | --- | --- | --- |
| 16 June 2018 to 8 June 2019 | 11 June 2019 | 15 June 2019 | [Region 1](https://web.archive.org/web/20190615123409id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.svg) · [Region 5](https://web.archive.org/web/20190615123422id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) |
| 29 September 2018 to 21 September 2019 | 24 September 2019 | 25 September 2019 | [Region 1](https://web.archive.org/web/20190925020153id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.svg) · [Region 5](https://web.archive.org/web/20190925015948id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) |
| 15 December 2018 to 7 December 2019 | 10 December 2019 | 14 December 2019 | [Region 1](https://web.archive.org/web/20191214214709id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.svg) · [Region 5](https://web.archive.org/web/20191214214530id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) |
| 16 March 2019 to 7 March 2020 | 10 March 2020 | 11 March 2020 | [Region 1](https://web.archive.org/web/20200311233418id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.svg) · [Region 5](https://web.archive.org/web/20200311233418id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) |

## Changes between dated displays

The comparison follows the last label of each earlier graphic into the interior of the next available graphic for the same region. It compares common interior labels separately. Changes occur at every earlier final label and in every interior comparison.

| Earlier final label | Region | Earlier tests / percent positive | Later tests / percent positive | Common interior labels with either field changed |
| --- | ---: | ---: | ---: | ---: |
| 8 June 2019 | 1 | 465 / 0.6% | 472.3 / 0.6% | 35 of 35 |
| 8 June 2019 | 5 | 1,839.5 / 1.0% | 2,355.3 / 1.0% | 13 of 35 |
| 21 September 2019 | 1 | 467 / 1.2% | 552.3 / 1.0% | 24 of 39 |
| 21 September 2019 | 5 | 1,620 / 1.5% | 2,557 / 1.4% | 10 of 39 |
| 7 December 2019 | 1 | 1,039 / 12.4% | 1,233 / 14.7% | 5 of 37 |
| 7 December 2019 | 5 | 3,691 / 20.8% | 5,885 / 18.2% | 9 of 37 |

For example, 30 November 2019 sits inside both the December and March windows. Region 5’s displayed average at that label changes from 4,005.3 tests and 18.2% positive to 5,354.7 tests and 16.2% positive. The published centered rule assigns the same three nominal contributor weeks to that label in both displays. A change limited to the newest plotted point cannot account for interior changes. The source records leave the actual contributing reports, cohort and processing changes unresolved. [Published centered rule and dated response audit](2026-12-09_will_nrevss_dashboard_update_timing.md)

All 400 interior test labels are compatible with thirds at the display precision. Two of the eight final test labels rule out a mean of three integer counts, including the newly checked 8,188.5 tests for Region 5 at 7 March 2020. Both values are compatible with a two-integer mean. The actual endpoint contributor weeks remain a question for CDC. Will can request those dates and the original unsmoothed weekly values and correction history for Regions 1 and 5. A historical as-of comparison also needs dated predictor vintages and an agreed availability lag. [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Verification

The replay checks all eight SVG hashes and their archived original dates. It reads literal labels and checks their weekly positions. A separate standard-library SVG calculation reconciles the test labels against bar heights and axis coordinates within 0.23 test units and verifies the weekly coordinates and the six overlap summaries. Both June text fields match the pinned numeric tables on every label, including the edges. Two retrievals reproduced receipt SHA-256 `24c1f7b40fdeae5b21fe57d09b16753115ca677138a8fe5c0ba918d86a07d4cd`. Mutating either a chart body or a date header failed verification before receipt output. Julia 1.11.2 setup, 223 Python fixtures and the whitespace check passed. The reports establish dated public smoothed values. The pilot uses the agreed final-vintage inputs and complete native weeks. [Replay instructions](../notes/audits/surveillance-audit-2013-2019.md#literal-weekly-labels-from-archived-pcr-graphics) · [June Region 1 table](https://web.archive.org/web/20190619014431id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.htm) · [June Region 5 table](https://web.archive.org/web/20190619014441id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.htm)
