# Quebec’s RT-PCR reporting support across the 2016–17 cutoff

10 December 2026 · Starting GitHub main `e3731c9fd19e6f7ad02e22d2301b005c9c1284bf` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

All four fixed Quebec reporting groups have positive published RT-PCR test counts on 10 of 13 training weeks and all 16 tuning weeks in the 2016–17 winter. Requiring their four all-assay count pairs to agree with the same federal issues leaves 9 training weeks and all 16 tuning weeks. The earlier 2015–16 winter had five weeks with positive RT-PCR counts for all four groups, four of them with matching federal count pairs. The 2016–17 audit uses complete Sunday–Saturday intervals, with training through 31 December and tuning from 1 January. [INSPQ winter archive](https://www.inspq.qc.ca/influenza/archives/2016-2017) · [2015–16 comparison](2026-12-06_will_canada_rvdss_quebec_assays.md)

| Reporting group | Training weeks with RT-PCR tests | Training RT-PCR / all tests | Tuning weeks with RT-PCR tests | Tuning RT-PCR / all tests |
| --- | ---: | ---: | ---: | ---: |
| Centre-du-Québec | 13/13 | 1,075 / 1,363 | 16/16 | 6,732 / 7,321 |
| Montréal–Laval | 13/13 | 6,482 / 7,534 | 16/16 | 13,657 / 15,543 |
| Ouest du Québec | 13/13 | 425 / 685 | 16/16 | 1,759 / 2,361 |
| Montérégie | 10/13 | 1,176 / 1,338 | 16/16 | 3,297 / 3,297 |
| **Quebec, all six groups** | **13/13** | **11,038 / 13,798** | **16/16** | **36,295 / 41,854** |

Montérégie prints RT-PCR dashes on 8 October, 15 October and 26 November. Its reported tuning tests are all RT-PCR. Montréal–Laval accounts for 58.72% of provincial RT-PCR tests in training and 37.63% in tuning. Among the four fixed groups, its share drops from 69.53% to 53.67% on the subset with positive RT-PCR denominators and exact federal pair matches in all four groups. Continuous tuning coverage establishes when the four published labels can be used together. Test mix, clinical eligibility, facilities and patient referral footprint still need separate evidence. [8 October issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-40.pdf#page=1) · [31 December issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-52.pdf#page=1) · [7 January issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2017-01.pdf#page=1)

## The 24 December difference

INSPQ’s printed assay and group totals reconcile for all 29 weeks. Across the six groups and province, 197 of 203 all-assay pairs agree with the matching PHAC issue. Five groups and the province differ on 24 December. INSPQ prints 227 positives in 1,750 tests for the province. PHAC prints 174 in 1,275 in the English and French HTML and in the bilingual PDF. [INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-51.pdf#page=1) · [PHAC English issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-51-ending-december-24-2016.html) · [PHAC French issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/detection-isolement-virus-voies-respiratoires-semaine-51-terminant-24-decembre-2016.html) · [Bilingual PDF](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2016-2017/51/assets/pdf/rvdi_divr51.pdf#page=1)

On 31 December the PHAC provincial cumulative pair rises by 368 positives and 2,711 tests. Subtract its contemporaneous 315 positives and 2,236 tests to obtain 53 and 475, the exact 24 December difference. The same calculation agrees for each of the six groups. The additional records’ original report and specimen weeks still need provider confirmation. Keep the original pairs with their published dates. [31 December PHAC Tables 1 and 2](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-52-ending-december-31-2016.html)

| Reporting group | 24 December INSPQ minus PHAC | 31 December PHAC cumulative increase minus printed weekly pair |
| --- | ---: | ---: |
| Nord-Est | 0 / 21 | 0 / 21 |
| Québec–Chaudière–Appalaches | 21 / 197 | 21 / 197 |
| Centre-du-Québec | 18 / 107 | 18 / 107 |
| Montréal–Laval | 5 / 84 | 5 / 84 |
| Ouest du Québec | 9 / 66 | 9 / 66 |
| Montérégie | 0 / 0 | 0 / 0 |
| **Quebec** | **53 / 475** | **53 / 475** |

Will can ask LSPQ and PHAC whether the 31 December increase includes submissions attributable to the 24 December issue and request the performing facility, assay, specimen and reporting weeks, and revision issue for those records. The original matched comparison keeps the federally published provincial and fixed-cohort denominators. Torkel can assess a geographic weather footprint when dated facility and patient-residence or referral margins are available. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Use the [29 INSPQ PDFs](../data/canada-rvdss-quebec-2016-17-assay-sources.csv) and the corresponding HTML files in the [early PHAC source ledger](../data/pilots/canada-rvdss-early/sources.csv). The script checks every INSPQ full-file digest and PHAC Table 1 digest before output. All 29 freshly served PHAC pages match the ledger’s Table 1 digests and have new full-file digests. The holiday option also checks the two pinned Table 2 digests. The [image transcription](../data/canada-rvdss-quebec-2016-17-assay-image-rows.csv) preserves printed dashes and numeric zeros.

```sh
python -B scripts/audit_canada_rvdss_quebec_2016_17_assays.py "$INSPQ_RVDSS" "$PHAC_HTML" \
  > results/quebec-2016-17-group-assays.csv
python -B scripts/audit_canada_rvdss_quebec_2016_17_assays.py "$INSPQ_RVDSS" "$PHAC_HTML" --holiday-adjustment \
  > results/quebec-2016-17-holiday-adjustment.csv
```

The main receipt has 203 rows and SHA-256 `85f0e86060010a104266d534c12603baa58bc73183fb237633faed3b12b65b08`. The holiday receipt has seven rows and SHA-256 `94e027013fec0f233ca8f9fb5b5bf2ac3a0d2c84e940fb32f330a5537076228a`. The 29 PDF digests match an earlier official download. MuPDF independently matched all 252 extracted values in the nine text tables. Grid-clipped OCR initially matched 489 of 499 numeric cells in the 20 image tables. Direct inspection of the page crops resolved the ten differences and verified the 61 dashes. A separate federal HTML extraction matched all 203 native pairs and a separate SQLite summary reproduced the period support. The existing 2015–16 receipt reproduced byte for byte. An altered INSPQ PDF and an altered PHAC cumulative cell each failed before output. All 244 Python fixtures and Julia 1.11.2 setup passed.
