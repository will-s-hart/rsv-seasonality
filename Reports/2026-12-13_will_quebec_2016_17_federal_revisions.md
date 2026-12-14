# Quebec’s 27 May RSV denominator in the federal reporting history

13 December 2026 · [Starting main `d1b42c463b638f1ee744086ce4c491cc15a998d7`](https://github.com/will-s-hart/rsv-seasonality/commit/d1b42c463b638f1ee744086ce4c491cc15a998d7) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 3 June 2017 federal issue revises the **27 May Quebec denominator from 779 to 780 tests**. Its RSV figure keeps 11 detections, matching the original INSPQ provincial total. The 3 June issue adds exactly one more test to the cumulative total than appears in that issue’s weekly pair. The extra test is in the Québec–Chaudière-Appalaches reporting label. The federal figure keeps the revised 11/780 pair through the 26 August season-end issue. English and French editions agree on these pairs. [Original 27 May issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-21-ending-may-27-2017.html) · [3 June issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-22-ending-june-3-2017.html) · [3 June French edition](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/semaine-22-terminant-3-juin-2017.html) · [INSPQ assay audit](2026-12-13_will_quebec_2016_17_provincial_assays.md)

| 3 June federal reconciliation | Detections | Tests |
| --- | ---: | ---: |
| Quebec cumulative increase from 27 May | 9 | 710 |
| Quebec 3 June Table 1 pair | 9 | 709 |
| Québec–Chaudière-Appalaches cumulative increase | 0 | 82 |
| Québec–Chaudière-Appalaches 3 June Table 1 pair | 0 | 81 |
| Quebec 27 May revised figure pair | 11 | 780 |

Across the 52 native weeks, the original federal pairs sum to 7,009 detections in 69,812 tests. The 26 August figure resolves all 52 weekly numerators uniquely and sums to 7,095 in 70,904, exactly matching cumulative Table 2. Twenty-two final weekly pairs differ from the original issues, including nine numerator changes. The 24 December federal figure settles at 231/1,808 after temporarily printing 1,809 tests alongside 12.78% in five editions from 4 March to 1 April. No integer numerator matches that combination at the printed precision. Those five figures each sum to one test above cumulative Table 2. Twenty figures from 4 March to 15 July label native week 40 as 9 October. The report code and its original Table 1 place it on Saturday 8 October, and the 22 July figure restores that printed date. [Federal season-end issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-34-ending-august-26-2017.html) · [Earlier winter-vintage check](2026-12-11_will_canada_rvdss_2016_17_figure_vintages.md)

Use 11/779 for the original federal issue, 11/780 for the original provincial issue, and 11/780 for the federal sensitivity from 3 June onward. Will can ask for the dated facility and assay record behind the Québec–Chaudière-Appalaches increase and the specimen and report weeks, and retain the provider’s revision date with that evidence. Torkel can assess a candidate weather footprint when facility and referral coverage is established. [Federal and provincial comparison rules](../notes/audits/canada-rvdss-native-week-support.md) · [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Save the 52 English issues under the `YYYY-MM-DD.html` filenames in the [federal source ledger](../data/canada-rvdss-quebec-2016-17-federal-revision-sources.csv). The two new section hashes and the existing Table 1 pins verify all 156 sections. The audit compares the seven reporting rows and retains each figure’s reported date and integer numerator bounds. Unattainable percentages retain empty bounds. The English replay uses `lxml` 6.1.1. [Original weekly pins](../data/pilots/canada-rvdss-early/sources.csv)

```sh
python3 -B scripts/audit_canada_rvdss_quebec_2016_17_revisions.py "$PHAC_ISSUES" \
  > results/quebec-2016-17-federal-revisions.json
sha256sum results/quebec-2016-17-federal-revisions.json
```

Two replays matched JSON SHA-256 `836e99ad68c72215aeb7ad612d881ef99e21e43c98fa345008e6981931ad3fa9`. A standard-library HTML parser and integer enumeration independently matched 728 Table 1 and Table 2 pairs and 1,378 figure rows, and the French editions of 27 May, 3 June and 26 August matched six provincial table pairs and 131 figure rows. All 29 earlier winter figure pins matched. An altered cumulative table and an altered figure each failed their digest check before emitting a report. Julia 1.11.2 setup, all 341 Python fixtures and Git whitespace checks passed. [French 27 May issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/semaine-21-terminant-27-mai-2017.html) · [French 26 August issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/detection-isolement-virus-voies-respiratoires-semaine-34-terminant-26-aout-2017.html)
