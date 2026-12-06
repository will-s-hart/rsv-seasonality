# Check contributor coverage and issue alignment in the Canadian API

6 December 2026 · Started from live main `2cc96f9401fea105c107abee5e86f5f91feca8f0`.

A contributor cohort selected on training weeks has complete positive-test support on 49 of 52 tuning weeks and 90 of 104 holdout weeks in the pinned Delphi V5 snapshot. The same snapshot omits all contributor rows on 11 August 2018 and 23 November 2019. PHAC's original PDFs show six Quebec and sixteen Ontario contributor rows on each date. Regional scoring on a fixed contributor panel needs a rule for those gaps and documented links between the published labels and catchment. [Delphi source and geographic codes](https://cmu-delphi.github.io/delphi-epidata/api/rvdss.html#geography) · [PHAC archive source receipts](https://github.com/will-s-hart/rsv-seasonality/pull/87)

## Selection and reporting support

The four V5 snapshots use `snapshot_date=2020-01-15` and `fill_method=source`, with separate test and positive detection signals at `lab` and `province` resolution. The covered Saturdays run from 5 September 2015 to 28 December 2019. All 5,350 test and detection rows at `lab` resolution match by Saturday, contributor label and exact `report_time`. Across 26 labels, 5,067 pairs have positive test denominators. Another 280 are zero tests and zero detections. Three have zero tests and positive detections, and the same values appear in the contemporaneous PHAC Table 1 releases. The replay records those as inconsistent. [Snapshot receipts](../data/canada-rvdss-lab-sources.csv) · [V5 snapshot documentation](https://cmu-delphi.github.io/delphi-epidata/api/v5_api_queries.html#snapshot-parameters)

The rule selects contributor labels with a positive denominator and a compatible detection count for every one of the 70 available training Saturdays through 31 December 2016. This yields 13 labels before evaluating the 2017 tuning or 2018–2019 holdout calendar. A provider label can represent a regional group of contributing laboratories. The fixed labels describe test reporting support. Clinical eligibility, facility membership and ascertainment still need external evidence. [Published Canadian lab geography and name changes](https://cmu-delphi.github.io/delphi-epidata/api/geographic_codes.html#canada-laboratories)

| Period | Complete Saturdays | Saturdays with all 13 fixed labels supported | Saturdays with no API contributor rows |
| --- | ---: | ---: | ---: |
| Training | 70 | 70 | 0 |
| Tuning | 52 | 49 | 0 |
| Holdout | 104 | 90 | 2 |

| Date absent from the API lab table | Published PHAC contributor rows, Quebec / Ontario | PHAC tests, Quebec / Ontario | API provincial tests, Quebec / Ontario |
| --- | ---: | ---: | ---: |
| 11 August 2018 | 6 / 16 | 368 / 341 | 368 / 461 |
| 23 November 2019 | 6 / 16 | 2,004 / 1,287 | 2,004 / 1,287 |

The PHAC rows include two Ontario labels with zero tests on 11 August 2018. The API provincial test totals for that date come from its 23 August issue. The figures for 23 November 2019 come from its 5 December issue. Across all provinces, the separate test and detection snapshots share 2,896 province-date keys, and their issue timestamps differ on 340 of them. Use common issues when comparing provincial counts and keep the official PDFs on their own vintage. [11 August 2018 PDF](https://www.canada.ca/content/dam/phac-aspc/documents/services/surveillance/respiratory-virus-detections-canada/2017-2018/respiratory-virus-detections-isolations-week-32-ending-august-11-2018/pub-eng.pdf) · [23 November 2019 PDF](https://www.canada.ca/content/dam/phac-aspc/documents/services/surveillance/respiratory-virus-detections-canada/2019-2020/respiratory-virus-detections-isolations-week-47-ending-november-23-2019/RVDSS_EN_wk47.pdf)

## Replay

Save the four snapshot URLs from the source ledger in an ignored local directory with the recorded filenames. Each mode verifies all four SHA-256 digests and prints one CSV. The weekly and label outputs show support counts. The province output lists only location-dates with differing issue timestamps.

```sh
for grouping in week label province-issue
do
    python -B scripts/check_canada_rvdss_lab_support.py "$DELPHI_RVDSS_DIR" --by "$grouping"
done
```

A separate keyed replay matched all 226 weekly rows, 26 label rows and 340 province issue differences. Direct PDF table and text extraction agreed on the contributor counts and test totals for both gaps. Will can verify the mapping between API labels and original contributor rows, then decide whether to recover missing weeks from the pinned originals or use a predefined common support. Continuous weighted weather and case selection evidence remain dependencies for any Canadian model assessment. [Replay command](../scripts/check_canada_rvdss_lab_support.py)
