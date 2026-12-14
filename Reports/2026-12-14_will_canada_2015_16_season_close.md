# Canada's 2015–16 RSV season-end and catalogue counts

14 December 2026 · [Starting main `ea6a874a85271cdaefcdc0f9f5a11e7e2f747dd3`](https://github.com/will-s-hart/rsv-seasonality/commit/ea6a874a85271cdaefcdc0f9f5a11e7e2f747dd3) · [Canadian comparator #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The January 2018 FluWatch catalogue agrees with the 27 August 2016 closing figure on **50 of 52 national report weeks**. Both place the three-week pooled peak on 6 February, one week after the peak in the original weekly reports. The closing figure adds 919 detections and 8,104 tests relative to the 52 original issues. The catalogue adds three detections and 126 tests relative to the closing figure, across two August dates. [Closing Figure 2](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-34-ending-august-27-2016.html#f2) · [Catalogue provenance](../data/pilots/canada-rvdss-national/README.md)

## National publication controls

Each pair is RSV detections / tests. The calendar includes the 52 native Saturdays ending 5 September 2015 through 27 August 2016. The 27 August figure includes its current report week. The bilingual tables agree on all seven pairs per date, and the six regional pairs sum to the national figure on every date. The 27 August cumulative Table 2 covers the same native interval, beginning Sunday 30 August 2015. [English closing issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-34-ending-august-27-2016.html) · [French closing issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2015-2016/detection-isolement-virus-voies-respiratoires-semaine-34-terminant-27-aout-2016.html)

| National publication | Detections / tests | Weekly peak | Pooled three-week peak |
| --- | ---: | --- | --- |
| Original weekly Table 1 | 11,331 / 200,967 | 30 January | 30 January |
| Closing Figure 2 | 12,250 / 209,071 | 30 January | 6 February |
| Closing cumulative Table 2 | 12,250 / 209,148 | — | — |
| January 2018 catalogue | 12,253 / 209,197 | 30 January | 6 February |

The regional cumulative pairs sum to 12,250 / 209,071, which matches the closing figure. The national cumulative table gives 77 more tests. The original 27 August national Table 1 and the same issue's Figure 2 also differ by exactly 77 tests. Those two products give 5 / 450 and 5 / 373 for Ontario, respectively. The other five regional pairs agree on 27 August. The tables establish where those totals differ. They leave the reason and the dated contributing records open. [Ontario cumulative source audit](../notes/canada-rvdss-ontario-reporting-vintages.md#reconciliation-of-52-weekly-issues)

| Report week ending | Original weekly Table 1 | Closing Figure 2 | January 2018 catalogue | Catalogue minus figure |
| --- | ---: | ---: | ---: | ---: |
| 13 August 2016 | 27 / 1,453 | 28 / 1,522 | 28 / 1,520 | 0 / −2 |
| 27 August 2016 | 26 / 1,596 | 26 / 1,519 | 29 / 1,647 | +3 / +128 |

## Provincial timing

The weekly maximum uses the exact detections-to-tests ratio. The pooled maximum uses summed detections and tests across three consecutive native weeks and labels the result by the centre week. Canada, Ontario and Quebec have positive test counts for all 52 dates in the original tables and the closing figure. [Previous matched winter comparison](2026-12-12_will_canada_rvdss_2015_16_figure_vintages.md)

| Province and edition | Detections / tests | Weekly peak | Pooled three-week peak |
| --- | ---: | --- | --- |
| Ontario original weekly Table 1 | 2,969 / 59,278 | 30 January | 30 January |
| Ontario closing Figure 2 | 3,610 / 64,594 | 13 February | 6 February |
| Quebec original weekly Table 1 | 4,619 / 60,784 | 6 February | 30 January |
| Quebec closing Figure 2 | 4,635 / 61,120 | 6 February | 30 January |

Each provincial closing figure sum matches its closing cumulative Table 2 pair. On the 29 winter dates already audited through 23 April, the closing figure retains all 29 Quebec pairs and 24 Ontario pairs. The five additional Ontario changes are in March and April. The April and August figures place the weekly peak on 13 February and the pooled peak on 6 February. The catalogue supplies national pairs only. [23 April Figure 2](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-16-ending-april-23-2016.html#f2)

Will can ask PHAC for the dated 13 and 27 August catalogue inputs, for reconciliation of the 77-test cumulative and figure discrepancy, and for facility, assay and specimen-week records behind the five Ontario figure revisions. The qualification packet uses original same-issue provincial pairs. Torkel's weather footprint still needs reporting geography and residence or referral evidence. [Comparator status](2026-12-13_will_canada_december_status.md) · [Tracking issue #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Download all 52 English weekly HTML pages from 5 September 2015 through 27 August 2016 and save them under the filenames in the weekly source ledger. Save the French closing page and catalogue CSV under the filenames in the closing source ledger. Use the `first_year=2015` English catalogue CSV from the national source ledger. The replay uses section hashes for HTML, so the live page wrapper can change independently of a pinned table. The catalogue files are checked byte for byte. [Weekly source ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Closing source ledger](../data/canada-rvdss-2015-16-season-close-sources.csv) · [National catalogue ledger](../data/pilots/canada-rvdss-national/sources.csv) · [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

```sh
python -B scripts/audit_canada_rvdss_2015_16_season_close.py "$SOURCES" > "$SCRATCH/receipt.json"
sha256sum "$SCRATCH/receipt.json"
```

Two replays reproduced SHA-256 `da8825fb3ebf90b623efafa9f2a8124de987e0a472a6f573dc59551be94ec904`. The receipt gives all compared native pairs in detections / tests order. A separate standard-library HTML reader and exact integer enumeration matched 728 closing figure pairs across both languages, 156 original pairs, 104 catalogue pairs, the closing cumulative controls and all seven timing summaries. Changing a pinned original table, either closing figure, the April figure, the closing cumulative table or either catalogue file caused the replay to fail before output. Both existing winter audits reproduced their prior digests. All 356 Python fixtures, Julia 1.11.2 setup and root tests, and Git whitespace checks passed. [Replay script](../scripts/audit_canada_rvdss_2015_16_season_close.py)
