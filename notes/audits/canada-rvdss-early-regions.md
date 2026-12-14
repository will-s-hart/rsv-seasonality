# Canadian regional RVDSS RSV archive through August 2017

The PHAC weekly archives supply regional RSV counts for 201 of 243 Saturday endings from 5 January 2013 to 26 August 2017. Directly accessible bilingual PDFs recover 97 of the 139 pre-September 2015 weeks. All 104 English HTML week reports from 5 September 2015 to 26 August 2017 are available. The [later regional subset](https://github.com/will-s-hart/rsv-seasonality/pull/87) supplies another 122 dates. Taken together, original weekly releases cover 323 of the 365 dates in 2013–2019. The [seasonal national releases](https://github.com/will-s-hart/rsv-seasonality/pull/88) provide national counts for the earlier gaps with different reporting vintages. [Preserved inputs and provenance](../../data/pilots/canada-rvdss-early/)

## Source discovery and dates

The PHAC catalogue links the English and French season indices for 2013–14 and 2014–15. During the 6 December 2026 check, only the French 2014–15 index opened and all 52 report links in that index returned HTTP 404. The bilingual PDF files stored under the official PHAC content archive supplied the recoverable weeks, including week 53 ending 3 January 2015. The PDF route returned HTTP 404 for the first 38 weeks from 5 January to 21 September 2013 and for 21 December 2013, 27 December 2014, 14 March 2015 and 4 July 2015. The [source ledger](../../data/pilots/canada-rvdss-early/sources.csv) records every date and its checked URL. The index lists the provider’s route for requesting earlier reports. [RVDSS catalogue](https://open.canada.ca/data/en/dataset/6a045376-71df-4221-b059-ba452b70c46f) · [French 2014–15 index](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2014-2015.html) · [Example 2013–14 PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/39/assets/pdf/rvdi2013-39.pdf)

The PDF for `201414` prints 1 April 2014 in both language headings and the cumulative table. Its native week code maps to Saturday 5 April under the archive calendar. Keep both dates and treat the interval as unresolved pending provider confirmation. The HTML page title and link for `201730` use 30 July 2017. Its Table 1 heading gives Saturday 29 July, which matches the report code. [Week 201414 PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/14/assets/pdf/rvdi2014-14.pdf) · [Week 201730 HTML](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-30-ending-july-30-2017.html)

## Geography and reconciliation

| Geography | Numeric dates through August 2017 | Numeric dates with the 2017–2019 subset | Positive test denominators through 2019 |
| --- | ---: | ---: | ---: |
| Atlantic | 201 | 323 | 323 |
| Quebec | 201 | 323 | 321 |
| Ontario | 201 | 323 | 323 |
| Prairies | 201 | 323 | 323 |
| British Columbia | 199 | 321 | 321 |
| Territories | 103 | 225 | 225 |
| Canada | 201 | 323 | 323 |

All 97 PDF reports lack a separate Territories row. The 5 September 2015 HTML report also lacks it. The first directly observed Territories row is 12 September 2015. The 2015–16 archive initially describes NT and NU specimens in the Territories subtotal and notes where YT, NT and NU specimens are processed. The subsequent season explicitly describes specimens identified as originating in all three territories. Treat these as reporting geographies with changing participation and a possible change in territorial scope. [September 2015 posting](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-36-ending-september-12-2015.html) · [October 2016 bilingual report](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2016-2017/40/assets/pdf/rvdi_divr40.pdf)

Published regional sums reproduce the national counts on 200 of the 201 available dates when summed over numeric rows. In 98 of those weeks the Territories row is absent. British Columbia reports unavailable counts on 4 April and 7 November 2015 and Quebec reports zero tests and detections on 28 December 2013. The 8 October 2016 Canada row shows 2,753 tests and 41 detections against 2,597 tests and 41 detections summed across all six regional rows. The bilingual PDF and French HTML confirm the discrepancy without identifying how to allocate the 156 tests. Official alternate publications also confirm the absent Territories row on 5 September 2015 and the unavailable British Columbia counts on 7 November 2015. A zero arithmetic residual on a date with a missing row gives no separate count for that geography. [April 2015 PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/13/assets/pdf/rvdi2015-13.pdf) · [September 2015 PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2015-2016/35/assets/pdf/rvdi2015-35.pdf) · [November 2015 PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2015-2016/44/assets/pdf/rvdi2015-44.pdf)

## Compare national release vintages

On the 97 dates recovered from bilingual PDFs, at least one national count differs on every date from the corresponding catalogued seasonal release. The comparisons use matching report weeks. Counts come from weekly Table 1 and the seasonal RSV test and positive fields. They show why national seasonal rows and original weekly regional totals need separately identified vintages. [Seasonal source pins and comparison](https://github.com/will-s-hart/rsv-seasonality/blob/57a796f7f3dd388126ab3a6d1918c2d19583639d/notes/canada-national-rvdss-vintages.md)

| Season | Overlapping weeks | Test differences | Detection differences | Seasonal minus weekly tests | Seasonal minus weekly detections |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2013–14 | 47 | 47 | 40 | +5,233 | +905 |
| 2014–15 | 50 | 50 | 40 | +8,528 | +1,319 |

To replay the comparison, join the national rows in the early regional subset to the catalogued seasonal subset by `week_end` and check that their `report_week` codes agree. Select weeks with a PDF receipt. Count changes to the two fields separately and sum the seasonal counts minus Table 1 counts over the same dates in each source season.

Will can use the continuous Atlantic, Ontario and Prairies streams from September 2015 to December 2019 for a defined monitoring comparison after checking laboratory participation and patient catchment. Quebec shares the dates and includes the 2018 zero-test week. Earlier regional training still needs the 42 unavailable reports and a decision on the `201414` interval. The vintage rule, local timing for multi-zone regions and weather inputs remain open before a model comparison.

## Quebec reporting regions and RSV assay mix

The 29-week winter 2015–2016 replay matches 169 of 174 Quebec reporting-group RSV count pairs and 25 of 29 provincial pairs in the original federal and provincial publications. The Institut national de santé publique du Québec assigns each group by the regions of its reporting laboratories. Its testing mix spans culture, antigen and nucleic acid amplification, with positive NAAT test totals for all four fixed groups on five common weeks. Quebec changed the boundary between Montérégie and Estrie on 1 April 2015, so a longer comparison needs dated boundaries and reporting assignments. The Public Health Ontario historical business plan identifies the eight fixed Ontario labels’ laboratory cities. A weekly Ontario assay and eligibility mapping and a patient-residence denominator for either province still require source evidence. Will can preserve the two Quebec releases separately and extend the same assay and coverage checks before proposing a geographic footprint for Torkel’s weather comparison. [Checks and source pins](../../Reports/2026-12-06_will_canada_rvdss_quebec_assays.md) · [Comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)
