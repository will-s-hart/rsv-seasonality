# Two Ontario RSV reporting gaps in 2019

10 December 2026 · Starting GitHub main `4d856b69b3a08c794826f7118656f98f4513d8be` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

PHAC’s 9 November 2019 issue explicitly says that Public Health Ontario Laboratory data were omitted. All 11 PHO rows print `N.R.` across the weekly respiratory-virus columns. The other five labels sum to the entire provincial RSV entry of 603 tests and 14 detections. They are CHEO Ottawa, UHN/Mount Sinai, Sick Kids, Sunnybrook and St. Joseph’s London. On 16 November all 11 PHO labels again report positive RSV test denominators. [9 November English issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2019-2020/respiratory-virus-detections-isolations-week-45-ending-november-9-2019.html) · [9 November French issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2019-2020/detection-isolement-virus-voies-respiratoires-semaine-45-terminant-9-novembre-2019.html) · [16 November issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2019-2020/respiratory-virus-detections-isolations-week-46-ending-november-16-2019.html)

On 18 May, Thunder Bay reports zero RSV tests and detections alongside three influenza tests. Its RSV cumulative count rises by six tests and two detections from the 11 May issue. The other ten PHO labels have positive RSV denominators. The published provincial pair reconciles to the printed contributor rows on all six dates. [18 May issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-20-ending-may-18-2019.html) · [11 May issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-19-ending-may-11-2019.html)

| Native Saturday | PHO weekly RSV tests / detections | Hospital weekly RSV tests / detections | Provincial weekly RSV tests / detections | Provincial cumulative change beyond weekly tests / detections |
| --- | ---: | ---: | ---: | ---: |
| 11 May | 541 / 7 | 374 / 5 | 915 / 12 | — |
| 18 May | 602 / 3 | 328 / 4 | 930 / 7 | +17 / +2 |
| 25 May | 548 / 13 | 509 / 12 | 1,057 / 25 | +456 / +6 |
| 2 November | 663 / 9 | 305 / 6 | 968 / 15 | — |
| 9 November | Unavailable | 603 / 14 | 603 / 14 | +196 / +3 |
| 16 November | 643 / 18 | 701 / 21 | 1,344 / 39 | +980 / +24 |

The 9 November cumulative table carries forward the 2 November totals at every PHO label. CHEO Ottawa and St. Joseph’s London account for the full 196 tests and three detections beyond their printed weekly counts. On 16 November the 11 PHO labels account for the entire excess of 980 tests and 24 detections over the provincial weekly pair. The cumulative tables disclose the size and contributor of these changes. The native weeks affected by the changes are unknown. Retain the 18 May zero pair and the 9 November unavailable pairs. Preserve the weekly provincial values as issued and record the hospital-only scope of the 9 November aggregate. [Archive and vintages](../notes/audits/canada-rvdss-ontario-reporting-vintages.md)

Will can ask PHAC and PHO for the submitting-lab and native-week rows behind the 16 November PHO increases and Thunder Bay’s 18 and 25 May cumulative changes. The earlier 9 November reporting gap could be reconciled by checking whether any of those PHO submissions explicitly refer to 3–9 November. Assay, care setting and patient-residence or referral margins remain needed before Torkel can evaluate the comparator’s weather footprint. The check used published report metadata and surveillance counts for source reconciliation. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the checks

Save the six English pages using the original [PHAC archive manifest](../data/pilots/canada-rvdss/sources.csv) and the six French pages from the [bilingual table pins](../data/canada-rvdss-ontario-2019-gap-sources.csv). Use separate ignored input directories and name each file `YYYY-MM-DD.html`. The units are reported tests and detections. PHAC provides the RVDSS source under the Open Government Licence – Canada. [RVDSS archive subset](../data/pilots/canada-rvdss/) · [Licence](https://open.canada.ca/en/open-government-licence-canada)

```sh
python -B scripts/audit_canada_rvdss_ontario_2019_gaps.py "$PHAC_EN" "$PHAC_FR" \
  > results/canada-ontario-2019-reporting-gaps.csv
```

All six retained English files match the existing whole-page SHA-256 pins. Fresh English downloads had changed whole-page hashes and identical pinned Table 1 and Table 2 hashes. French links came from the English alternate-language metadata. The pinned replay verifies 24 table digests, compares 204 bilingual Ontario rows, and exports 102 weekly and cumulative reconciliation rows with SHA-256 `6c615eb66b82f3a3afd819ccbc3c490f79b4300270e04ace324d16883579f676`. A separate standard-library HTML parse and SQLite calculation reproduced all 102 reconciliations. An altered French footnote and an altered English cumulative cell both failed before output. The replay used Python 3.12 and lxml 6.1.1. All 223 Python fixtures and Julia 1.11.2 setup passed.
