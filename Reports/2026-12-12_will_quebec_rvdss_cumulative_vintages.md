# Quebec’s 2015–16 weekly and cumulative RSV reporting

12 December 2026 · [Starting main `26bb25159785e6d8fdd9c0d040df94a5a3fbc1f5`](https://github.com/will-s-hart/rsv-seasonality/commit/26bb25159785e6d8fdd9c0d040df94a5a3fbc1f5) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 6 February 2016 PHAC issue records 26 RSV detections in 79 tests for Ouest du Québec. The original provincial issue gives 16 in 55. The federal cumulative series takes up the federal weekly pair in the same issue. A separate federal revision adds 10 detections and 49 tests in the 27 February issue, all in Québec–Chaudière–Appalaches. The updated federal figure for Quebec assigns that increase to the native week ending 13 February. [6 February PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-5-ending-february-6-2016.html) · [6 February INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-05.pdf#page=1) · [27 February PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-8-ending-february-27-2016.html#f2)

## What the February issues establish

Ouest du Québec’s federal cumulative pair rises from 120 detections in 616 tests on 30 January to 146 in 695 on 6 February, exactly its original federal weekly increment. The same-date INSPQ pair sits in the provincial antigen column, with dashes in its culture and RT-PCR columns. The federal all-assay tables leave the assay and facility attribution of the extra 10 detections and 24 tests open. The English and French figures retain 286 in 1,490 for the entire province’s 6 February week in all four February editions checked. [30 January PHAC issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-4-ending-january-30-2016.html) · [6 February INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-05.pdf#page=1)

On 13 February, the original Quebec province pair is 296 in 1,909 in both publications. The 20 February federal figure preserves it. The 27 February figure prints 15.63% on 1,958 tests, which is compatible with exactly 306 detections at the displayed precision. In that issue, the Québec–Chaudière–Appalaches cumulative pair rises from 473 in 4,025 to 559 in 4,754. Its current weekly pair of 76 in 680 leaves a net increase of 10 in 49, matching the figure change. A dated group-level revision keyed to specimen and report week would verify the record assignment. [13 February INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=1) · [20 February PHAC figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-7-ending-february-20-2016.html#f2) · [27 February PHAC figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-8-ending-february-27-2016.html#f2)

## Full-season cumulative check

The six Quebec group pairs sum to the provincial pair in all 52 weekly tables and all 52 cumulative tables. Subtract the prior issue’s cumulative pair and the current issue’s weekly pair from the current cumulative pair. The first issue starts the federal series on 30 August 2015 and uses a prior pair of zero. The net changes below are in detections and tests. Six issues have nonzero changes. The six cumulative-change dates and seven original weekly provincial-disagreement dates share only 26 September 2015. [Full-season INSPQ comparison](2026-12-12_will_quebec_2015_16_full_season_assays.md) · [Final federal issue and both tables](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-34-ending-august-27-2016.html)

| Issue ending | Quebec net detections / tests | Reporting groups with a nonzero net change |
| --- | ---: | --- |
| 12 September 2015 | +1 / +28 | Centre-du-Québec 0 / +5, Montréal–Laval +1 / +23 |
| 26 September 2015 | 0 / +11 | Montréal–Laval 0 / +11 |
| 27 February 2016 | +10 / +49 | Québec–Chaudière–Appalaches +10 / +49 |
| 4 June 2016 | +5 / +215 | Région Nord-Est +4 / +69, Montréal–Laval +1 / +146 |
| 23 July 2016 | 0 / +18 | Montréal–Laval 0 / +18 |
| 6 August 2016 | 0 / +15 | Montréal–Laval 0 / +15 |

The 52 original federal weekly pairs sum to 4,619 detections in 60,784 tests. The last federal cumulative pair gives 4,635 in 61,120. Keep the original weekly pairs for the current comparator and use the cumulative increments to trace publication changes. Will can request the 6 February Ouest du Québec outbound aggregate and the separate 27 February Québec–Chaudière–Appalaches revision with laboratory, assay, specimen and report week, and revision date. Torkel’s weather assessment depends on the patient-residence or referral records needed to establish a reporting footprint. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Download the 52 PHAC HTML issues and the 52 INSPQ PDFs under the names in their source ledgers. The PHAC dates run from 5 September 2015 to 27 August 2016. The replay verifies both federal table digests, all INSPQ PDF digests and the earlier Quebec original weekly export. The current English full pages differ from the historical full-page pins. Both pinned table sections match in all 52 issues. Provider material and generated receipts stay in ignored local directories. [PHAC weekly source ledger](../data/pilots/canada-rvdss-early/sources.csv) · [PHAC cumulative table pins](../data/canada-rvdss-ontario-cumulative-sources.csv) · [INSPQ winter ledger](../data/canada-rvdss-quebec-assay-sources.csv) · [INSPQ shoulder ledger](../data/canada-rvdss-quebec-2015-16-shoulder-sources.csv) · [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

```sh
python3 -B scripts/audit_canada_rvdss_quebec_cumulative.py "$INSPQ_PDFS" "$PHAC_REPORTS" \
  > results/canada-rvdss-quebec-2015-16-cumulative.csv
```

The 364-row receipt reproduced at SHA-256 `9e4bca222c6b83887172804bf77cfa971ee8c0309bba21dce426419239c07762`. An independent standard-library HTML parse and integer comparison verified every weekly and cumulative federal pair and every issue-to-issue residual. The French 6, 13, 20 and 27 February issues matched 56 Table 1 and Table 2 group or province rows and seven relevant Figure 2 pairs. I obtained the French versions through the language links on the pinned English issues on 12 December 2026. In issue order, their full-page SHA-256 values are `df58c8540db8fa2f6052ccbd4ff91f3a02ea05076a808f1a5023e66e38598441`, `0d53b3fd029ba42659f95f766af34b60efa44c6d1dfcb8a365c50891b1d6fbf2`, `2ebe69fff9a63187a099ed54581659c868f91fbf81428c7099fbf1c52bdfd5aa` and `547643c1b9918cece83ee064e252668d7d765dd7075b50ec5fb13c63ba22f5c2`. A one-count edit in the 27 February cumulative table failed its pin before output. Julia 1.11.2 setup, all 294 Python fixtures and Git whitespace checks passed.
