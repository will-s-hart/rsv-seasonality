# Ontario and Quebec winter peaks across the 2014–15 reporting gap

12 December 2026 · [Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa`](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Adding the federal Figure 2 pairs for 27 December 2014 moves Ontario’s pooled three-week RSV positivity peak from 13 to 20 December. Quebec still peaks on 31 January, so Ontario leads Quebec by six weeks with the added date and seven weeks on the original comparison. The pooled peaks in HHS Regions 1 and 5 stay on 28 and 7 February. The federal archive skips the 27 December weekly link. Keep the original-report calendar for the primary descriptive comparison and use the later figure as a gap sensitivity. [Original timing comparison](2026-12-07_will_canada_training_winter_peaks.md) · [Federal archive index](https://webarchiveweb.wayback.bac-lac.canada.ca/web/20150218142429/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/index-eng.php)

## Common winter weeks

The replay uses the 29 native weeks from 11 October 2014 through 25 April 2015. One complete three-week centre requires observed pairs on all three consecutive Saturdays in the common calendar. The pooled peak maximizes total detections divided by total tests over that span. Each of the three later PHAC Figure 2 issues gives 270 detections in 2,357 tests for Ontario and 271 in 2,400 for Quebec on 27 December. These match the earliest preserved Figure 2 edition in the December audit. Quebec’s pair also matches the original INSPQ issue. [25 April Figure 2](https://web.archive.org/web/20160709095527id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/16/assets/longdesc/ld-te_f2-eng.php) · [2 May Figure 2](https://web.archive.org/web/20160709095447id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/17/assets/longdesc/ld-te_f2-eng.php) · [9 May Figure 2](https://web.archive.org/web/20160709095434id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/18/assets/longdesc/ld-te_f2-eng.php) · [December vintage audit #306](https://github.com/will-s-hart/rsv-seasonality/pull/306) · [INSPQ 27 December issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf#page=1)

| Federal provincial inputs | Common weeks / pooled centres | Ontario weekly / pooled peak | Quebec weekly / pooled peak |
| --- | ---: | --- | --- |
| Original Table 1 weeks | 28 / 24 | 13 Dec / 13 Dec | 7 Feb / 31 Jan |
| Original weeks plus the 27 December figure pairs | 29 / 27 | 27 Dec / 20 Dec | 7 Feb / 31 Jan |
| Later figures on the 28 original dates | 28 / 24 | 13 Dec / 13 Dec | 7 Feb / 31 Jan |
| Later figures on all 29 dates | 29 / 27 | 13 Dec / 20 Dec | 7 Feb / 31 Jan |

All three later editions give the peak dates shown. On the same 28 dates, the 2 and 9 May editions revise every Ontario pair and four Quebec pairs relative to the originals. Total Ontario detections and tests increase by 893 and 6,209. Total Quebec detections and tests decrease by 64 and 790. The change in the pooled peak requires restoring the holiday date among the checked scenarios. The single-week Ontario maximum depends on whether the 28 previously available dates use weekly originals or the later revisions. Keep the published diagnostic scales and report vintages attached to these descriptive peaks. [Original provincial input ledger](../data/pilots/canada-rvdss-early/) · [Recovered original reports](../data/pilots/canada-rvdss-library-archive/)

Will can ask PHAC whether it issued the missing Table 1 and request dated Ontario and Prairies submissions behind the revisions. Torkel can assess geographic weather overlap once dated assay, eligibility and patient-residence or referral records establish the comparator footprint. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Download the six pinned PHAC archive copies using the filenames in the [source ledger](../data/canada-rvdss-2014-15-winter-figure-sources.csv). The archive capture dates record the surviving copies. The comparison joins by the printed Saturday and uses the pinned weekly panel. It reads the two provinces’ positive tests as the unique integer counts consistent with the displayed percentage and test denominator. Each of the six regional or national latest-row pairs matches its same-issue Table 1 control.

```sh
python3 -B scripts/compare_canada_rvdss_2014_15_winter_vintages.py "$PILOT_BUNDLE/weekly.csv" "$FIGURES" \
    > results/canada-rvdss-2014-15-winter-figure-sensitivity.csv
```

The 40-row summary has SHA-256 `be22e927323a253e8a56560a4f629f01d13ec4becf4b1c98a59bc3dd30cac7ec`. A second run matched it byte for byte. An independent standard-library HTML parse, integer enumeration and direct joins to the original CSVs agreed on 108 bilingual figure rows, 18 same-issue controls and all 40 summary rows. A modified capture failed its hash check before output. Julia 1.11.2 setup, all 265 Python fixtures and Git whitespace checks passed.
