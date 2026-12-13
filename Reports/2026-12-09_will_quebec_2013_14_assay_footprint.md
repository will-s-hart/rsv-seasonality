# Quebec’s 2013–14 RSV assay and reporting footprint

9 December 2026 · Starting GitHub main `ee2875d950921e05af75dc4ef6894bddb791ac33` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Quebec’s 2013–14 provincial RT-PCR and all-assay positivity both peak on 1 March 2014 across the 27 shared original-report dates. The assay breakdown changes the interpretation of that agreement. RT-PCR accounts for 51.70% of all tests in the 29 provincial issues, and Montréal–Laval supplies 86.59% of those RT-PCR tests. The corresponding 2015–16 shares are 74.34% and 55.34%. [2013–14 issues and pins](https://github.com/will-s-hart/rsv-seasonality/blob/fe0c0f03eb72419a5a50787b7481ade24ffe66dd/data/canada-rvdss-quebec-2013-14-sources.csv) · [2015–16 assay reconciliation](2026-12-06_will_canada_rvdss_quebec_assays.md)

## Same-issue federal check

The page 1 table reports RSV detections and tests by culture, antigen and RT-PCR for six groups of sentinel-laboratory regions and the province. I transcribed those three pairs and the printed total separately and read each issue’s native Saturday from the heading. All 203 printed totals reconcile with their assay pairs. Regional totals also reconcile to the provincial total by assay, and all 29 page 1 provincial totals agree with the previously read page 2 totals. [March 1 issue, pages 1–2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20132014/2014-09.pdf) · [Scanned page 1 transcription](../data/canada-rvdss-quebec-2013-14-assay-image-rows.csv) · [Page 2 audit #207](https://github.com/will-s-hart/rsv-seasonality/pull/207)

All 189 Quebec all-assay pairs match the original PHAC Table 1 on the 27 dates with positive denominators. The archived 5 April table also matches the direct PDF in all seven Quebec rows and corroborates its native date. The 21 December federal issue remains unavailable, and the 28 December issue prints `0/0` across all seven Quebec rows. The 21 and 28 December INSPQ reports stay available for a provincial-only check. [Original federal source ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Federal archive date control](../data/pilots/canada-rvdss-library-archive/sources.csv) · [Earlier matched-date comparison](2026-12-09_will_canada_matched_cohort_timing.md)

## Assay support

| Reporting group | All tests | Culture tests | Antigen tests | RT-PCR tests | Weeks with positive RT-PCR tests |
| --- | ---: | ---: | ---: | ---: | ---: |
| Nord-Est | 1,417 | 1 | 390 | 1,026 | 27 of 29 |
| Québec–Chaudière-Appalaches | 6,423 | 3,458 | 2,788 | 177 | 29 of 29 |
| Centre-du-Québec | 3,313 | 174 | 2,140 | 999 | 21 of 29 |
| Montréal–Laval | 18,428 | 2,758 | 1,451 | 14,219 | 29 of 29 |
| Ouest du Québec | 1,216 | — | 1,216 | — | 0 of 29 |
| Montérégie | 963 | — | 963 | — | 0 of 29 |
| Quebec | 31,760 | 6,391 | 8,948 | 16,421 | 29 of 29 |

Ouest du Québec and Montérégie print dashes in both the culture and RT-PCR columns throughout the early winter. Their all-assay totals come entirely from the printed antigen pairs. The earlier fixed cohort includes those two groups, Centre-du-Québec and Montréal–Laval. There are no dates with a positive reported RT-PCR denominator in every fixed group in 2013–14, compared with five in 2015–16. The assay ledger preserves dashes separately from numeric `0/0`. The 2015 health-region boundary change also matters when comparing geographic assignments across winters. [Fixed-cohort selection](2026-12-08_will_canada_early_contributor_support.md) · [Later assay support and boundary change](2026-12-06_will_canada_rvdss_quebec_assays.md)

## Positivity timing on common dates

| Provincial stream | Weekly maximum | Three-week pooled maximum |
| --- | --- | --- |
| All assays | 1 Mar, 222 / 1,257 (17.66%) | 1 Mar, 697 / 4,275 (16.30%) |
| RT-PCR | 1 Mar, 87 / 577 (15.08%) | 1 Mar, 263 / 2,093 (12.57%) |
| Antigen | 15 Mar, 117 / 398 (29.40%) | 8 Mar, 351 / 1,250 (28.08%) |
| Culture | 22 Feb, 25 / 314 (7.96%) | 1 Mar, 53 / 812 (6.53%) |

For each pool, sum detections and tests on the centre Saturday and its two immediate neighbouring Saturdays and then divide. The 27 shared dates supply 23 complete pools. Adding the two provincial-only December dates gives 27 pools and preserves all eight maximum dates and fractions. The result compares reported positivity under each assay’s own testing eligibility. [Common-week definition](2026-12-07_will_canada_training_winter_peaks.md)

Will can keep the original all-assay provinces on their matched dates and use Quebec’s provincial RT-PCR as a separately labelled timing check. The fixed Quebec groups support an all-assay contributor comparison. Will can now ask LSPQ whether the dashes represent absent test-specific submissions or ineligible reporting and which laboratory, method and referral changes account for the concentration difference. A dated RSV facility and eligibility crosswalk and patient residence or referral margins still gate Torkel’s assessment of the observation footprint. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Save the 29 original INSPQ PDFs under the filenames in the [pinned source ledger](https://raw.githubusercontent.com/will-s-hart/rsv-seasonality/fe0c0f03eb72419a5a50787b7481ade24ffe66dd/data/canada-rvdss-quebec-2013-14-sources.csv). Its SHA-256 is `2c77abcffd8afd4c1bc48e0dc2f9cfffc2298a102fcb254209cb37b7236f74cf`. Store the original federal PDFs and archival HTML tables under their receipt filenames. The replay checks the provincial and federal source pins, dates and row arithmetic and writes 203 rows. Keep the raw PDFs and emitted receipts in ignored local directories. [Federal PDFs](../data/pilots/canada-rvdss-early/sources.csv) · [Archive tables](../data/pilots/canada-rvdss-library-archive/sources.csv)

```sh
python3 -B scripts/audit_canada_rvdss_quebec_2013_14_assays.py \
  "$INSPQ_PDFS" "$INSPQ_SOURCE_LEDGER" "$PHAC_PDFS" "$PHAC_LIBRARY" \
  > results/canada-quebec-2013-14-assay-footprint.csv
```

The receipt SHA-256 is `e97a997f4e34d5ad4a0c2af657791aff901907fb76b163b2a918ddc93970e818`. A separate SQLite calculation reproduced the coverage, reported test shares, and weekly and pooled positivity maxima. In that calculation, `phac_pair_status = 'match'` defines the 27 shared dates and `Province of Québec` selects the provincial row. The later comparison replayed the 29 previously pinned INSPQ reports. Three fresh direct INSPQ downloads also matched the staged bytes, including the 28 December source and the 1 March peak issue. The altered ledger and a substituted source PDF each failed before writing rows. Julia 1.12.6 setup, all 223 Python fixtures and Git whitespace checks passed.
