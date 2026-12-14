# Quebec’s 2014–15 RSV assay counts and the December archive gap

9 December 2026 · Starting main `2ed2b74e86ec88b822ae06ad504b1c0806dc2db0` · [Canadian comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

INSPQ’s original issue for 27 December 2014 reports 271 RSV positives in 2,400 tests. The provincial issue supplies a Quebec observation for this date. The original federal issue remains unavailable, so the four-location comparison still has its existing 28 common weeks in 2014–15. Preserve the provincial pair as a separately sourced observation for a Quebec-only sensitivity. [INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf#page=1) · [PHAC archive gap](../notes/audits/canada-rvdss-early-regions.md) · [Four-location comparison](2026-12-07_will_canada_training_winter_peaks.md)

## Weekly availability and reconciliation

The comparison uses the existing 29-Saturday winter window from 11 October 2014 through 25 April 2015. The provincial archive supplies 28 original INSPQ PDFs. The 14 February 2015 official link and its 14 July 2024 HTTP 200 archive capture both serve a French page titled `Page introuvable` in place of a PDF. The federal issue supplies 280 detections in 1,811 tested specimens for that date. Keep the assay fields empty. [INSPQ archive index](https://www.inspq.qc.ca/influenza/archives/2014-2015) · [Archived provincial link](https://web.archive.org/web/20240714174557id_/https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2015-06.pdf) · [Federal issue](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/06/assets/pdf/rvdi2015-06.pdf#page=1)

Across the 27 dates present in both series, all positive counts and 25 denominators agree. The two denominator differences localize to one published sentinel-laboratory group each. The printed group counts reconcile to their respective province totals. The public issues leave the reasons for these differences unresolved. [INSPQ 13 December](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-50.pdf#page=1) · [PHAC 13 December](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/50/assets/pdf/rvdi2014-50.pdf#page=1) · [INSPQ 3 January](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-53.pdf#page=1) · [PHAC 3 January](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/53/assets/pdf/rvdi2014-53.pdf#page=1)

| Native Saturday | INSPQ positive / tested | PHAC positive / tested | Difference in the reporting group |
| --- | ---: | ---: | --- |
| 13 December 2014 | 253 / 2,047 | 253 / 2,166 | Québec–Chaudière–Appalaches, 164 provincial and 283 federal tests |
| 27 December 2014 | 271 / 2,400 | Issue unavailable | INSPQ has 15 regions with positive denominators |
| 3 January 2015 | 265 / 3,405 | 265 / 2,783 | Nord-Est, 1,181 provincial and 559 federal tests |
| 14 February 2015 | PDF unavailable | 280 / 1,811 | Provincial assay counts unavailable |

Page 1 of the 27 December issue allocates its 2,400 tests to culture (0 positives / 144 tests), antigen (114 / 419) and RT-PCR (157 / 1,837). The 18 individually printed laboratory-region pairs on page 2 reproduce the six group totals and the province. The page reports participation of 41 of 46 sentinel laboratories in its separate influenza detail. The RSV-specific laboratory roster, specimen and test eligibility, and patient residence remain unresolved. [December issue, laboratory-region table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf#page=2)

## Assay mix and timing on verified support

On the 28 provincial issues, each of the three assay denominators is positive and the assays sum to each printed province total. The 43,622 reported tests comprise 3,796 culture tests (8.70%), 7,655 antigen tests (17.55%) and 32,171 RT-PCR tests (73.75%). On the 27 matched dates and 21 complete three-week windows, the provincial all-assay, federal all-assay, provincial RT-PCR and provincial antigen peaks fall on 7 February for weekly positivity and 31 January for pooled three-week positivity. Culture’s maxima are 21 and 28 February, respectively. The timing results describe each published test stream under its own eligibility. [Source and count receipt](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv)

Will can keep the 2014–15 PHAC pairs for the common comparator, with INSPQ assay-specific margins and the 27 December observation available for a provincial sensitivity. Will can ask LSPQ for the missing 14 February report, original data-entry form and definitions, the dated RSV-specific laboratory roster, and the revisions behind the 13 December and 3 January denominator differences. Will can then reconcile tests and positives by assay, eligible setting, specimen and reporting week, and patient geography. Torkel can assess weather support once those records define the reporting footprint. [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the receipt

Retrieve the 28 PDFs from the checked URLs in the receipt and preserve the printed Saturday and page 1 province cells. Poppler extraction and a rendered PDF readback checked the 21 text reports. Rendered page 1 headings and cells verified the seven image-only reports. A second direct retrieval reproduced all 28 PDF digests. The original federal pairs were checked from 27 SHA-verified bilingual PDFs and the pinned 14 March 2015 archived Table 1. The script checks the provincial PDFs’ identity, the recorded assay arithmetic and the original PHAC count-file pins. It preserves the unavailable counts and writes the 29 rows without substituting a pair across sources.

```sh
python3 -B scripts/check_canada_rvdss_quebec_2014_15.py "$INSPQ_RVDSS_2014_15" \
  > results/canada-quebec-2014-15-assay-reconciliation.csv
```

The resulting receipt replayed byte for byte at SHA-256 `66022d69a86bf097416ef66f2aaae0588038a6e90b0450f6f30806f37008cf7a`. Substituting the 3 January PDF for the 27 December file failed the digest check before output. All 222 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed.
