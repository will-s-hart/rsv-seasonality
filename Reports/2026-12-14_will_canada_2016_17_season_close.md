# Canada’s 2016–17 RSV season close and later catalogue

14 December 2026 · [Starting main `a5946c768d26907d7bd45584c1a8f0fcd631185b`](https://github.com/will-s-hart/rsv-seasonality/commit/a5946c768d26907d7bd45584c1a8f0fcd631185b) · [Canada qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 26 August 2017 federal closing figure gives **22,810 detections in 245,676 tests**, exactly matching the season’s cumulative Table 2. The later national catalogue agrees on 51 of 52 Saturday pairs. For the final week it keeps seven detections and raises the denominator from **1,584 to 1,668**. Both language editions agree on each comparison. The published originals sum to 21,897 detections in 241,603 tests. [English season-close issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-34-ending-august-26-2017.html) · [French season-close issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/detection-isolement-virus-voies-respiratoires-semaine-34-terminant-26-aout-2017.html) · [Catalogue](https://open.canada.ca/data/en/dataset/4315264c-a604-432b-b2a8-e47f0608e3b1)

| Geography | Original detections / tests | Closing detections / tests | Native pairs changed |
| --- | ---: | ---: | ---: |
| Canada | 21,897 / 241,603 | 22,810 / 245,676 | 51 |
| Atlantic | 1,381 / 13,642 | 1,386 / 13,837 | 26 |
| Quebec | 7,009 / 69,812 | 7,095 / 70,904 | 22 |
| Ontario | 5,710 / 69,461 | 5,947 / 73,777 | 48 |
| Prairies | 5,658 / 60,380 | 6,244 / 61,999 | 51 |
| British Columbia | 1,827 / 25,975 | 1,812 / 23,054 | 48 |
| Territories | 312 / 2,177 | 326 / 2,105 | 35 |

The figure provides exact denominators and displayed two-decimal positivity. Each regional pair identifies a single integer numerator in the displayed rounding interval. On 21 January the national percentage alone permits 1,619 or 1,620 detections, and the six printed regions sum to 1,619. All 52 closing national pairs equal their regional sums. The original 8 October national denominator exceeds the same-issue regional sum by 156 tests. Its closing figure and catalogue agree on 41 detections in 2,957 tests, with the closing regional sum also equal to 2,957. The largest original-to-close national denominator gain is 865 on 24 December. [Original regional series](../notes/canada-rvdss-early-regions.md) · [Quebec revision detail](2026-12-13_will_quebec_2016_17_federal_revisions.md)

The pooled three-week national positivity peak stays centred on 31 December and rises from 15.67% in the original issues to 16.14% in the closing and catalogue series. Ontario’s pooled peak moves from 24 December to 11 February, consistent with the previous winter-only comparison. The Prairies pooled peak moves from 31 December to 7 January, while British Columbia’s single-week peak moves from 24 to 31 December. The three-week measure divides total detections by total tests in each window and labels it by the central Saturday. [Winter-only comparison](2026-12-11_will_canada_rvdss_2016_17_figure_vintages.md)

Will can ask PHAC for the dated contributor and specimen-week records behind the 84 post-close tests on 26 August, the 8 October aggregate difference and the closing revisions behind the regional timing changes. Torkel can compare weather coverage once the historical reporting footprints are established. The qualification comparison uses original same-issue provincial pairs and records release-vintage alternatives separately. [Native-week support](../notes/canada-rvdss-native-week-support.md) · [Canada qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Save the English and French 26 August 2017 issues as `2017-08-26.html` and `2017-08-26-fr.html`. Save the two catalogue CSVs under their listed filenames. The public sources were checked on 14 December 2026. Counts are reported tests and detections under the [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada). The replay checks the six issue sections and both CSV digests. This allows page-template changes outside the verified data sections. [English weekly and section pins](../data/pilots/canada-rvdss-early/sources.csv) · [English closing figure and cumulative pins](../data/canada-rvdss-quebec-2016-17-federal-revision-sources.csv) · [English catalogue pin](../data/pilots/canada-rvdss-national/sources.csv) · [French pins](../data/canada-rvdss-2016-17-season-close-sources.csv)

```sh
python3 -B scripts/audit_canada_rvdss_2016_17_season_close.py "$PHAC_SOURCES"
```

Two replays matched CSV SHA-256 `c71bff6bd2c09a2338e1dd760e8d784da9c5a5d410c5fe4762c59fbbbe90dd0d`. The CSV covers 364 geography-weeks. An independent standard-library HTML reader and integer rounding check matched 728 bilingual figure pairs, 28 closing weekly and cumulative pairs, and 104 catalogue pairs. Exact-fraction comparisons reproduced the peak dates. Changing a French Figure 2 value caused the verifier to reject the input before emitting rows.
