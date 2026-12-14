# Ontario laboratory and report-week RSV revisions in February 2016

13 December 2026 · [Starting main `02824001a40e86f56124708226133dcc6c815c60`](https://github.com/will-s-hart/rsv-seasonality/commit/02824001a40e86f56124708226133dcc6c815c60) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Four Ontario hospital laboratories reported zero RSV tests and detections in the original 13 February 2016 issue. In the next issue those same labels account for all 323 net detections added to the cumulative counts beyond the new weekly pairs. The two children’s hospitals, St. Joseph’s London and Sunnybrook require separate dated extracts to trace those additions. The provincial figure assigns 256 extra detections to 13 February. The public laboratory totals and provincial report-week totals leave the individual laboratory-by-week assignments open. [13 February PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-6-ending-february-13-2016.html) · [20 February PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-7-ending-february-20-2016.html)

## Laboratory totals

For each label, subtract the preceding issue’s Table 2 and the current issue’s Table 1 from the current cumulative Table 2. Values are net detections / tests.

| Reporting label | 13 February Table 1 | 20 February net change | 27 February net change |
| --- | ---: | ---: | ---: |
| CHEO Ottawa | 0 / 0 | +109 / +272 | 0 / 0 |
| Sick Kids Hospital Toronto | 0 / 0 | +84 / +562 | +15 / +183 |
| Sunnybrook & Women’s College HSC | 0 / 0 | +9 / +85 | 0 / 0 |
| St. Joseph’s London | 0 / 0 | +121 / +121 | 0 / 0 |
| Kingston, Ottawa and Thunder Bay public health labels | 11 / 111 | 0 / −7 | 0 / 0 |
| Remaining nine labels | 123 / 1,478 | 0 / 0 | 0 / 0 |
| Ontario | 134 / 1,589 | +323 / +1,033 | +15 / +183 |

St. Joseph’s published cumulative pair rises from 67 detections in 1,456 tests to 200 in 1,643. Subtracting the 20 February weekly pair of 12 in 66 leaves the equal detection and test changes. This establishes a net adjustment in the source totals. The negative test adjustments at three public health labels establish that the tables include corrections. The specimen-level composition at St. Joseph’s remains open. Sick Kids’ 27 February adjustment equals the province’s revision to the 20 February report week. The source tables give separate laboratory and report-week margins. The underlying cross-tabulation remains open. [27 February PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-8-ending-february-27-2016.html)

## Report-week assignments and bounds

The four Figure 2 editions cover the complete season to their issue dates, starting 5 September 2015. Summing all 23, 24, 25 and 26 rows gives the Table 2 provincial control in three editions. On 20 February the figure has 1,922 detections in 28,886 tests, compared with 1,979 in 29,175 in Table 2. The missing 57 detections and 289 tests appear on 16, 23 and 30 January in the 27 February Figure 2. On 13 February the figure’s only earlier change is +18 detections in +148 tests in its 6 February row. The same issue has net changes across nine public health laboratory labels, independent of the four hospital changes in the next issue. [6 February issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-5-ending-february-6-2016.html) · [Matched-winter figure comparison, PR #326](https://github.com/will-s-hart/rsv-seasonality/pull/326)

Across the two later issues, the province adds 338 net detections, 256 assigned to 13 February and 82 assigned to five other report weeks. If all net detection changes by laboratory and report week are nonnegative, the number attributable to a laboratory with (r) additional detections lies between (max(0,r-82)) and (min(r,256)) for 13 February. The ranges are 27–109 for CHEO, 17–99 for Sick Kids, 0–9 for Sunnybrook and 39–121 for St. Joseph’s. Each range uses the published detection margins alone. The endpoints are attainable one at a time under the assumption. Offsetting corrections can invalidate the bounds. Use these ranges to check proposed attribution and retain the original observations for the comparator.

Public Health Ontario’s season summary says its weekly chart retains report-date results without late updates. Reading the blue RSV markers near weeks 4 and 6 gives approximately 16.7% on 30 January and 8.4% on 13 February. The original federal Table 1 ratios are 16.83% and 8.43%. The 27 February federal Figure 2 shows 16.98% and 17.61% on those dates. The chart is a visual check of the original series on the shared PHAC reporting source. Tracing the laboratory revisions requires the dated facility extracts. [PHO season summary, Figure 5 and notes, p. 8](https://web.archive.org/web/20170203203540id_/http://www.publichealthontario.ca/en/DataAndAnalytics/Documents/Ontario_Respiratory_Pathogen_Bulletin-Season_Summary_-_2015-16.pdf#page=8)

Will can request the dated laboratory × original report week table for the four hospital labels on 16, 23 and 30 January and 6, 13 and 20 February, including original and revised tests and detections, documented assay, specimen and report weeks, and when the corrections were applied. Ask separately about the three negative test changes and whether St. Joseph’s equal net changes represent additions or a mixture of corrections. Preserve the original federal Ontario series in the current comparator. Torkel’s weather assessment still depends on defining the reporting footprint from patient-residence or referral evidence. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Save the 6, 13, 20 and 27 February English pages under their native dates, for example `2016-02-06.html`. Follow the French link on each page and save it beside the English page as `2016-02-06-fr.html` and likewise for the other three issues. The replay verifies all 12 English Table 1, Table 2 and Figure 2 section digests. It compares all 136 Ontario laboratory and province table pairs and all 98 dated Ontario figure rows against the French editions. Printed percentages are matched to compatible integer detections at the published precision. The reports were retrieved 13 December 2026. The old full-page pins and fresh full-page digests can differ as the wrappers change. [English Table 1 source ledger](../data/pilots/canada-rvdss-early/sources.csv) · [English Table 2 pins](../data/canada-rvdss-ontario-cumulative-sources.csv) · [Canadian open government licence](https://open.canada.ca/en/open-government-licence-canada)

```sh
python3 -B scripts/audit_canada_rvdss_ontario_february_revisions.py "$PHAC_PAGES" > "$RECEIPT"
sha256sum "$RECEIPT"
```

The JSON receipt has SHA-256 `0f2ed40916fa2f945d3021257d9216eae88566849c11a74b8af8a326a872ecc9`. The PHO PDF matches the [previously pinned copy](../notes/audits/canada-rvdss-ontario-reporting-vintages.md#replay). With Poppler `pdfimages -f 8 -l 8 -j`, its chart is a 1,201 × 577 JPEG. The RSV marker centers near ((539,315)) and ((580,385)) read against gridlines at roughly row 457 for 0% and row 29 for 50%. The resulting rates are approximate. The season summary provides a published chart check using PHAC counts.

An independent standard-library HTML parse and integer enumeration reproduced the 136 table pairs and 98 dated figure pairs for both languages. An independent linear allocation check attained all 48 reported detection endpoints individually. A changed Figure 2 percentage failed its source pin before output. Julia 1.11.2 setup, all 294 Python fixtures and Git whitespace checks passed.
