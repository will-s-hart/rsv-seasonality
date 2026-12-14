# Contributor weeks at the edges of CDC’s archived PCR tables

11 December 2026 · [Starting main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Under the centered arithmetic reconstruction, the first label in each of nine precise CDC tables for HHS Regions 1 and 5 requires the week before the displayed calendar. The last label in each table matches a two-week average. Reconstructed tests increase at all five former endpoints that appear in later editions. A cutoff ledger needs both the actual contributor dates and the edition of each displayed value. [Published CDC method](https://web.archive.org/web/20191214214049id_/https://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [Nine input tables and digests](../data/nrevss-hhs-pcr-trend-captures.csv)

## First displayed weeks

The interior reconstruction gives the first two printed dates' weekly pairs without using the first printed value. A two-week mean fails both the tests and positivity displays in every edition. With positive integer tests, integer detections and the centered three-week rule, each first row allows one predecessor pair at the printed precision. Five predecessor weeks appear in earlier editions of the same regional table. All seven earlier-edition comparisons agree on both counts. [Pinned interior reconstruction](https://github.com/will-s-hart/rsv-seasonality/blob/76fab79accc439e7c09a0fe50dc4996630cb7506/Reports/2026-12-11_will_nrevss_precise_dashboard_weekly_pairs.md)

| Region | Archived capture UTC date | First displayed week ending | Implied preceding week ending | Tests | Detections | Earlier editions checked |
| --- | --- | --- | --- | ---: | ---: | ---: |
| 1 | 19 Jun 2019 | 16 Jun 2018 | 9 Jun 2018 | 330 | 2 | 0 |
| 1 | 18 Jul 2019 | 21 Jul 2018 | 14 Jul 2018 | 254 | 0 | 1 |
| 1 | 6 Aug 2020 | 10 Aug 2019 | 3 Aug 2019 | 251 | 2 | 0 |
| 1 | 22 Oct 2020 | 19 Oct 2019 | 12 Oct 2019 | 791 | 9 | 1 |
| 1 | 27 Oct 2020 | 26 Oct 2019 | 19 Oct 2019 | 771 | 13 | 2 |
| 5 | 19 Jun 2019 | 16 Jun 2018 | 9 Jun 2018 | 1,793 | 24 | 0 |
| 5 | 6 Aug 2020 | 10 Aug 2019 | 3 Aug 2019 | 1,457 | 30 | 0 |
| 5 | 19 Oct 2020 | 19 Oct 2019 | 12 Oct 2019 | 3,650 | 83 | 1 |
| 5 | 27 Oct 2020 | 26 Oct 2019 | 19 Oct 2019 | 3,784 | 122 | 2 |

## Last displayed weeks and later revisions

The two-week averages match both last-row fields in all nine tables. Five last rows have no possible positive integer count of tests for a third week. In the other four, the test displays allow a third week's denominator, but the positivity displays leave no integer detection count. The archived source timestamps also place each file's modification before the Saturday after its final label. [Source timestamps](../data/nrevss-hhs-pcr-dashboard-timing.csv)

| Region | Former endpoint week ending | Earlier tests / detections | Earliest checked later tests / detections | Change in tests |
| --- | --- | ---: | ---: | ---: |
| 1 | 8 Jun 2019 | 401 / 2 | 453 / 2 | +52 |
| 1 | 1 Aug 2020 | 97 / 0 | 123 / 0 | +26 |
| 1 | 10 Oct 2020 | 309 / 0 | 430 / 0 | +121 |
| 5 | 1 Aug 2020 | 596 / 1 | 2,695 / 6 | +2,099 |
| 5 | 10 Oct 2020 | 900 / 3 | 2,672 / 4 | +1,772 |

In Region 5 on 1 August 2020, the earlier two contributor weeks average 742.5 tests. The October edition's revised counts on those same two dates average 2,791.5. Including the following week yields the October displayed mean of 2,290. This edition comparison separates the +2,049 test change on the common support from the −501.5 test contribution of expanding the averaging window. The reconstruction identifies the changed counts under the arithmetic rule. CDC's reason for the change and its underlying reporting cohort remain open. [August capture](https://web.archive.org/web/20200806112027id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.htm) · [October capture](https://web.archive.org/web/20201019181757id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.htm)

## Reproduction and next evidence

Regenerate the reconstruction JSON from the nine SHA-verified HTML bodies and the historical CDC export. Its SHA-256 is `8bbfbb458aeff83abb410ba52206dca73333414b9e0cf925d04c28af82b73916`. Then run the edge audit with Python and `lxml` available. [Pinned PR #291 recipe](https://github.com/will-s-hart/rsv-seasonality/blob/76fab79accc439e7c09a0fe50dc4996630cb7506/Reports/2026-12-11_will_nrevss_precise_dashboard_weekly_pairs.md#reconstruction-and-verification)

```sh
python3 -B scripts/audit_nrevss_pcr_dashboard_edges.py \
  "$ARCHIVED_TABLE_DIRECTORY" "$PINNED_RECONSTRUCTION_JSON" > "$EDGE_AUDIT_JSON"
```

The edge receipt SHA-256 is `0d6721e58e23c1d76a8d334008ee0b9f2539bd4e4a6559c67c0877772276bd89`. A second HTML parser and independently enumerated, decimal-rounded averages matched all 18 edge rows, seven predecessor comparisons and seven later-edition comparisons across the five endpoint dates. The edge audit itself takes only the historical display tables and the pinned reconstruction. [Replay script](../scripts/audit_nrevss_pcr_dashboard_edges.py)

Will can ask CDC whether the documented centered rule includes one earlier week outside the printed range and truncates the newest label to the two available weeks. The request can specify the original contributor dates, exact unsmoothed tests and detections, contributor eligibility and first release or correction dates for the pilot cutoffs. Will and Torkel still own the historical availability rule. The primary retrospective split continues to use complete local observation intervals. [Cutoff decision and open evidence](https://github.com/will-s-hart/rsv-seasonality/issues/34)
