# The 2013–14 FluWatch workbooks carry different report years

14 December 2026 · [Starting main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e`](https://github.com/will-s-hart/rsv-seasonality/commit/48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e) · [Canadian comparator #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The French **2013–14** workbook under the official catalogue labels all 52 report weeks one year earlier than the English workbook. Its codes run from **201235 through 201334**, while the English workbook runs from **201335 through 201434**. All 1,092 remaining cells match by row position. All 52 RSV test and detection pairs differ from the actual 2012–13 English workbook on the French file’s printed week codes. The committed national series derives its dates from the checked English workbook. Both alternative CSVs give the 2013–14 codes and agree on all 52 national pairs. [2013–14 catalogue and resource links](https://open.canada.ca/data/en/dataset/0b2dc33b-5b9e-4b05-9d32-108e145e2297) · [2012–13 catalogue](https://open.canada.ca/data/en/dataset/178f04f7-5a3a-40ad-991f-25be84b4868c) · [Committed series](../data/pilots/canada-rvdss-national/)

## Comparison with the closing report

The bilingual Figure 2 in the 23 August 2014 issue covers the full 52-week 2013–14 calendar on its printed dates. The five regional pairs sum to the national pair every week. Each of its six final-week pairs matches the same-issue Table 1, and each season sum matches Table 2. The workbook agrees with Figure 2 on 51 weeks. Both January 2018 CSVs agree on 47. [Closing Figure 2](https://web.archive.org/web/20141018063443id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/34/assets/longdesc/ld-te_f2-eng.php) · [Closing Tables 1 and 2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/34/assets/pdf/rvdi2014-34.pdf) · [January 2018 CSV](https://health.canada.ca/apps/open-data/fluwatch/FluWatch2013-2014RespiratoryVirusDetectionsIsolations-en.csv)

| Week ending | Closing Figure 2 | Catalogue workbook | January 2018 CSV |
| --- | ---: | ---: | ---: |
| 14 December 2013 | 258 / 3,325 | 258 / 3,325 | 258 / 3,390 |
| 22 March 2014 | 556 / 4,105 | 556 / 4,105 | 571 / 4,166 |
| 12 July 2014 | 17 / 1,579 | 17 / 1,579 | 17 / 1,533 |
| 19 July 2014 | 11 / 1,551 | 11 / 1,551 | 11 / 1,474 |
| 23 August 2014 | 7 / 1,284 | 8 / 1,278 | 8 / 1,280 |
| Season totals | 11,932 / 168,599 | 11,933 / 168,593 | 11,948 / 168,598 |

Each pair gives detections / tests. All three publications give 306 / 3,624 on 21 December 2013 and 363 / 4,272 on 28 December 2013. Those pairs already appear in the January follow-up Figure 2. The official 21 December Table 1 URL returned HTTP 404 again. Exact Internet Archive queries for the original PDF, two report pages and two Figure 2 pages found no capture. The recovered values represent subsequent reporting editions. The original matched comparison retains its documented source support. [January follow-up audit](2026-12-13_will_canada_2013_holiday_figure_tables.md) · [Archive availability ledger](../data/pilots/canada-rvdss-library-archive/sources.csv)

Will can report the French workbook’s year codes to PHAC with the English and closing-report controls and request a corrected bilingual file and the native extract behind the five alternative CSV differences. The request for the original 21 December Table 1 and dated contributor record remains with Will. [Canadian status review](2026-12-13_will_canada_december_status.md)

## Reproduce

Download the five pinned files in the [audit source ledger](../data/canada-rvdss-2013-14-catalogue-sources.csv), the 2012 and 2013 English workbooks in the [catalogue ledger](../data/pilots/canada-rvdss-national/sources.csv), and the 23 August 2014 PDF in the [weekly ledger](../data/pilots/canada-rvdss-early/sources.csv) under their listed filenames. Run with Python, openpyxl, lxml and pdfplumber.

```sh
python3 -B scripts/audit_canada_rvdss_2013_14_catalogue.py "$SOURCES" > "$SCRATCH/catalogue-weeks.csv"
```

The 52-row replay has SHA-256 `2ceb3bd231675ca0639a93e7d903ccb5eb98c2a21b77c5a0014a36dc7d79cacf`. Separate XML and CSV reads matched all workbook fields and both CSV series. A second HTML parser and exact integer enumeration matched 312 pairs per capture across eight archived copies, including later French snapshots with different HTML bytes. The primary English and French bytes matched in two archive services, and the payloads matched their recorded CDX digests. Poppler matched all 12 PDF controls. All eight altered-source probes failed before output. All 344 Python fixtures and Julia 1.11.2 setup passed. The catalogue and report totals are over the same 52 native weeks. The French workbook’s original labels are retained in the receipt.
