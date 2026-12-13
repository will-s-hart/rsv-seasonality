# Quebec’s fixed reporting groups and RT-PCR coverage in 2014–15

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 28 available 2014–15 Quebec issues give no week with positive reported RT-PCR denominators in all four fixed reporting groups. Ouest du Québec and Montérégie supply 1,187 and 1,069 all-assay tests, respectively, all of them antigen. Ouest prints 27 RT-PCR dashes and one `0/0` on 17 January. Montérégie prints a dash in all 28 issues. The first checked 2015–16 issue with positive RT-PCR denominators in both groups is 13 February 2016, with five tests in Ouest and 121 in Montérégie. The full four-group RT-PCR overlap is five weeks that winter. Keep the fixed cohort on its original all-assay scale for the matched winter comparison. [17 January 2015 issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2015-02.pdf#page=1) · [13 February 2016 issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=1) · [2015–16 assay reconciliation](2026-12-06_will_canada_rvdss_quebec_assays.md)

## Published assay support

| Sentinel reporting group | Culture tests | Antigen tests | RT-PCR tests | Positive RT-PCR denominators out of 28 issues |
| --- | ---: | ---: | ---: | ---: |
| Nord-Est | 0 | 341 | 5,214 | 25 |
| Québec–Chaudière–Appalaches | 1,707 | 2,194 | 1,672 | 28 |
| Centre-du-Québec | 173 | 1,811 | 4,676 | 27 |
| Montréal–Laval | 1,916 | 1,053 | 20,609 | 28 |
| Ouest du Québec | — | 1,187 | 0 | 0 |
| Montérégie | — | 1,069 | — | 0 |
| Quebec | 3,796 | 7,655 | 32,171 | 28 |

A dash in a weekly assay cell stays blank in the receipt. The sum of printed numeric cells accounts for the published all-assay total. Montréal–Laval supplies 64.06% of provincial RT-PCR tests in the available 2014–15 issues and 55.34% in 2015–16. The 2013–14 source branch records 86.59%. The published group shares describe laboratory reporting. The health-region boundary and any changes in facilities and patient referral geography require separate evidence. [2014–15 source ledger](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv) · [2013–14 group evidence at open PR #219](https://github.com/will-s-hart/rsv-seasonality/blob/435904cb70a9ddb554838045bfbed9bbe781a8b3/Reports/2026-12-09_will_quebec_2013_14_assay_footprint.md) · [Boundary and geography definitions](2026-12-06_will_canada_rvdss_quebec_assays.md)

## Same-issue reconciliation

All 196 INSPQ group and province totals match their printed assay counts. The province totals also reconcile by assay on all 28 dates. Among the 189 federal all-assay pairs on 27 shared dates, all positive counts and 185 complete pairs agree. The four differences are the two known group discrepancies and their corresponding province totals. [Provincial pair audit](2026-12-09_will_quebec_2014_15_assay_receipt.md)

| Original week end | Reporting group | INSPQ positive / tests | PHAC positive / tests |
| --- | --- | ---: | ---: |
| 13 December 2014 | Québec–Chaudière–Appalaches | 20 / 164 | 20 / 283 |
| 3 January 2015 | Nord-Est | 9 / 1,181 | 9 / 559 |

The 27 December INSPQ issue remains a provincial-only observation. The 14 February federal issue supplies the seven same-issue group and province pairs while the INSPQ issue remains unavailable. The Wayback index for the exact provincial URL records eight HTTP 404 captures from December 2018 to March 2022. The July 2024 capture lists HTTP 200 and PDF MIME metadata, and its body reads `Page introuvable` on replay. Keep the original matched federal calendar and the separately sourced assay support. [27 December INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf#page=1) · [14 February PHAC issue](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/06/assets/pdf/rvdi2015-06.pdf#page=1) · [Archive capture](https://web.archive.org/web/20240714174557id_/https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2015-06.pdf)

Will can ask LSPQ for the facility and assay-week definitions behind Ouest’s numeric zero, both groups’ printed dashes and their first concurrent positive denominators in the checked archive. The original 14 February INSPQ issue and dated facility and residence or referral margins remain open. Torkel can assess the catchment-specific weather coverage once the dated observation geography is available. The replay uses the prespecified training-winter window. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Stage the 28 named INSPQ PDFs, the 27 matching-window federal bilingual PDFs and the 14 March 2015 federal archived Table 1. The command checks the INSPQ full-file hashes, the printed group arithmetic and the pinned province totals. It verifies the direct federal PDF hashes, the archived table digest and the original federal dates. The [compact transcription](../data/canada-rvdss-quebec-2014-15-assay-group-rows.csv) keeps the 21 assay cells and seven separately printed totals per available issue. [INSPQ source ledger](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv) · [Federal PDF ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Federal archive ledger](../data/pilots/canada-rvdss-library-archive/sources.csv)

```sh
python -B scripts/audit_canada_rvdss_quebec_2014_15_groups.py \
  "$INSPQ_RVDSS_2014_15" "$PHAC_PDFS" "$PHAC_LIBRARY" \
  > results/quebec-2014-15-group-assays.csv
```

The 203-row receipt has SHA-256 `46b36a4bcab9c292ada1f71f7edcb08b0de1bc2b8a1dffd33d9ee00423a73c0c`. A fresh publisher download matched all 28 INSPQ pins and reproduced the receipt byte for byte. Poppler raw text agreed with the MuPDF glyph extraction on all 21 text issues. A grid-clipped OCR check of the seven scanned issues recovered 164 of 168 numeric cells, and direct image readings verified the remaining four. SQLite reproduced the published test sums, completeness and pair counts. A substituted provincial PDF and a changed federal archive cell both failed before emitting any rows. All 223 Python fixtures and Julia 1.11.2 setup passed.
