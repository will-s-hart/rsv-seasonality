# Quebec RSV reporting across the December 2014 federal archive gap

10 December 2026 · Starting GitHub main `dbbfaec5bcad0674848e51a7b34867bc1444405f` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Quebec's original 27 December 2014 issue reports **271 RSV detections in 2,400 tests**. The increase between the 20 December and 3 January federal cumulative issues, after subtracting the 3 January weekly pair, exactly matches Quebec's independent provincial issue for all six sentinel reporting groups and the province. The archived federal 27 December weekly URL still returns HTTP 404. Use the original INSPQ pair for the separately labelled Quebec sensitivity and preserve the existing matched federal calendar. [INSPQ 27 December issue, page 1](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf#page=1) · [PHAC 20 December issue](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/51/assets/pdf/rvdi2014-51.pdf) · [PHAC 3 January issue](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/53/assets/pdf/rvdi2014-53.pdf) · [Matched comparison calendar](2026-12-09_will_canada_matched_cohort_timing.md)

## Quebec cross-check

All four PHAC Table 2 issues begin on 24 August 2014. For each pair of available issues, subtract the earlier Table 2 pair and the later issue's Table 1 pair from the later Table 2 pair. The result measures the net cumulative change beyond the current printed week. Quebec's federal cumulative pair rises from 1,039 detections in 15,288 tests on 20 December to 1,575 in 20,471 on 3 January. The last issue's Table 1 gives 265 detections in 2,783 tests. Their difference is 271 detections in 2,400 tests. [Early federal report conventions](../notes/audits/canada-rvdss-early-regions.md)

| Sentinel reporting group | Federal cumulative change beyond the 3 January week, detections / tests | INSPQ 27 December, detections / tests |
| --- | ---: | ---: |
| Nord-Est | 12 / 181 | 12 / 181 |
| Québec–Chaudière–Appalaches | 20 / 393 | 20 / 393 |
| Centre-du-Québec | 87 / 588 | 87 / 588 |
| Montréal–Laval | 131 / 1,096 | 131 / 1,096 |
| Ouest du Québec | 10 / 75 | 10 / 75 |
| Montérégie | 11 / 67 | 11 / 67 |
| **Quebec** | **271 / 2,400** | **271 / 2,400** |

All six Quebec groups and the province have zero net changes beyond the printed weekly pairs on both adjacent comparisons. The 3 January INSPQ and PHAC weekly test denominators still differ by 622, entirely at Nord-Est. The exact 27 December match corroborates the provincial observation in the federal cumulative vintage. It leaves the timing of any offsetting revisions and the 3 January discrepancy open. [Original same-issue comparison](2026-12-10_will_quebec_2014_15_group_assays.md)

## Scope outside Quebec

| Federal reporting area | 13–20 December | 20 December–3 January | 3–10 January |
| --- | ---: | ---: | ---: |
| Atlantic | 0 / 0 | 10 / 178 | 0 / 0 |
| Quebec | 0 / 0 | 271 / 2,400 | 0 / 0 |
| Ontario | 33 / 153 | 243 / 1,639 | 133 / 632 |
| Prairies | 18 / 28 | 175 / 2,003 | 39 / 60 |
| British Columbia | 0 / 0 | 51 / 447 | 0 / 0 |
| **Canada** | **51 / 181** | **750 / 6,667** | **172 / 692** |

Values are net detections / tests beyond the current issue's weekly pair. The two comparisons with adjacent native weeks show positive Ontario and Prairies changes even when both weekly issues are available. The separately released national FluWatch season CSV gives **547 / 5,731** for report week `201452`, which is 203 detections and 936 tests below the federal cumulative change across the gap. Keep the non-Quebec changes as cumulative vintage differences. The episode leaves the original weekly pair unavailable outside the separate INSPQ observation. [PHAC 13 December](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/50/assets/pdf/rvdi2014-50.pdf) · [PHAC 10 January](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/01/assets/pdf/rvdi2015-01.pdf) · [Catalogue season source and pins](../data/pilots/canada-rvdss-national/)

Will can ask PHAC for the original 27 December Table 1 or the dated submission and revision extract behind the 3 January cumulative release, with specimen week, report week and submitting laboratory. Prioritize Ontario and the Prairies, where both adjacent comparisons show revisions beyond the printed weekly pairs. LSPQ can confirm the outgoing Quebec extract and the 3 January Nord-Est denominator. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Stage the four federal PDFs under the filenames for 13 and 20 December 2014 and 3 and 10 January 2015 in the [federal ledger](../data/pilots/canada-rvdss-early/sources.csv). Save the [27 December INSPQ PDF](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-52.pdf) as `2014-52.pdf`. The replay uses `pdfplumber` and Poppler `pdftotext`.

```sh
python3 -B scripts/audit_canada_rvdss_2014_holiday.py "$PHAC_PDFS" "$INSPQ_PDFS" \
  > results/canada-rvdss-2014-holiday.csv
```

All five freshly downloaded PDFs matched their committed pins. An independent Poppler extraction verified 96 distinct federal table pairs and all 36 residuals. PyMuPDF independently reproduced the seven provincial pairs. Both replay runs produced SHA-256 `863f2778cd6765a8d006d1ca5a30f12fd52c1f510d2ae10fded124b8299a7753`. Altering either a federal PDF or the INSPQ PDF failed the digest check before any CSV rows were emitted. The previously preserved original national seasonal CSV matched its official source digest after a fresh fetch returned HTTP 503. Julia 1.11.2 setup, all 261 Python fixtures and Git whitespace checks passed.
