# Quebec RSV assay mix and Ontario reporting laboratories

6 December 2026 · Starting main `4c2e349a7aac41f57ed45da24f121e77059a1c3a` · [Canada comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The provincial and federal reports match both RSV counts for 169 of 174 Quebec reporting-group weeks and 25 of 29 provincial weeks in the common 2015–2016 training winter. Quebec’s provincial reports identify the groups as sentinel laboratory regions and publish culture, antigen and nucleic acid amplification test (NAAT) counts. The eight Ontario labels selected in the contributor audit match laboratory cities in Public Health Ontario’s historical service roster. [INSPQ winter archive](https://www.inspq.qc.ca/influenza/archives/2015-2016) · [PHAC source audit](../notes/audits/canada-rvdss-early-regions.md) · [Fixed contributor cohort](https://github.com/will-s-hart/rsv-seasonality/pull/113)

## Quebec's reporting geography and assay composition

The 29 Saturday endings run from 10 October 2015 through 23 April 2016. The dates match the winter qualification comparison. Each provincial report attributes its records to the location of the reporting sentinel laboratories. The region codes in the table are those printed in the reports. The provincial legend identifies its NAAT column as RT-PCR. The assay proportions use each group’s full 29-week provincial test sum. The agreement column compares both all-assay counts against the original federal Table 1 for the same group and Saturday. [Winter comparison](https://github.com/will-s-hart/rsv-seasonality/pull/115) · [Example INSPQ report](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=1)

Quebec's statistical agency lists 32 municipal codes transferred from health region 16 (Montérégie) to 05 (Estrie) effective 1 April 2015. The two codes belong to different INSPQ reporting groups in this replay. A geography comparison spanning the change requires date-specific boundaries and evidence on when the surveillance reporting assignments used them. The bulletin PDF was verified on 6 December 2026 at SHA-256 `b74ab10abc98d421664210f26dbc9611204e983e48087163e12f828eefe2bcb0`. [Quebec territorial bulletin, PDF page 4](https://statistique.quebec.ca/statistiques/divisions-territoriales/bulletins/modifications-municipalites-mai17.pdf#page=4)

| PHAC label | Quebec health region codes | Exact count pairs, out of 29 | INSPQ tests | Culture | Antigen | NAAT | Weeks with NAAT tests |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Région Nord-Est | 01, 02, 09, 10, 11, 17, 18 | 28 | 4,592 | 0.0% | 3.9% | 96.1% | 29 |
| Québec-Chaudière-Appalaches | 03, 12 | 28 | 9,664 | 17.4% | 14.6% | 68.0% | 29 |
| Centre-du-Québec | 04, 05, 14 | 28 | 4,596 | 2.2% | 33.5% | 64.3% | 28 |
| Montréal-Laval | 06, 13 | 28 | 22,736 | 11.3% | 6.3% | 82.4% | 29 |
| Ouest du Québec | 07, 08, 15 | 28 | 1,284 | 0.0% | 95.6% | 4.4% | 8 |
| Montérégie | 16 | 29 | 2,673 | 0.0% | 57.8% | 42.2% | 7 |
| Province of Québec | All codes above | 25 | 45,545 | 9.6% | 16.1% | 74.3% | 29 |

The provincial table groups both positive results and denominators by assay. Its own totals reconcile in all 29 reports. The original federal provincial total is 45,755 tests and 4,320 detections over these weeks, compared with 45,545 and 4,304 in the provincial releases. The four dates below account for the difference. The published counts alone leave the cause of each discrepancy unresolved. Keep both source vintages when an assay attribution depends on an exact match. [10 October example](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-40-ending-october-10-2015.html) · [Pinned dates](../data/canada-rvdss-quebec-assay-sources.csv)

| Week ending | Reporting groups with differing pairs | PHAC minus INSPQ tests | PHAC minus INSPQ detections |
| --- | --- | ---: | ---: |
| 10 October 2015 | Centre-du-Québec | +32 | 0 |
| 26 December 2015 | Région Nord-Est, Québec-Chaudière-Appalaches | +35 | 0 |
| 6 February 2016 | Ouest du Québec | +24 | +10 |
| 19 March 2016 | Montréal-Laval | +119 | +6 |

The four fixed Quebec groups have positive all-assay denominators in both sources on all 29 dates, with exact count pairs for all four on 26 dates. Only five weeks have positive provincial NAAT denominators across all four, and four of those weeks also have four exact provincial-to-federal all-assay count pairs. A PCR-only common support would therefore remove most of this winter. The all-assay stream needs its own observation assumptions alongside the US PCR stream. Patient residence, weekly facility participation and changes in clinical eligibility still require evidence. [INSPQ surveillance description](https://www.inspq.qc.ca/lspq/surveillance-en-laboratoire-des-infections)

## Ontario laboratory identity and testing scope

The 2015–18 PHO business plan identifies the Toronto, Hamilton, Kingston, London, Orillia, Peterborough, Sudbury and Thunder Bay laboratories in its 11-laboratory system. All 232 label-weeks in the original PHAC winter reports have positive denominators, summing to 29,218 tests. The PHO plan describes the network serving hospitals, public health units, community laboratories, long-term care and clinicians. The historical outbreak study documents a respiratory multiplex PCR panel at the provincial laboratory from 2010 and differentiates specimen submission in hospitals and long-term care. The PHO presentation records multiplex test-volume changes in 2018–2019. The patient populations, assay-specific RVDSS counts and weekly clinical eligibility for all eight labels still need verification. [PHO business plan, PDF page 12](https://www.publichealthontario.ca/-/media/documents/A/2016/annual-business-plan-2015-18.pdf#page=12) · [PHO outbreak study](https://www.canada.ca/en/public-health/services/reports-publications/canada-communicable-disease-report-ccdr/monthly-issue/2021-47/issue-5-6-may-june-2021/respiratory-outbreak-healthcare-ontario-2007-2017.html) · [PHO testing timeline, PDF page 17](https://www.publichealthontario.ca/-/media/Event-Presentations/2021/beyond-flu-trends-respiratory-infection-outbreaks.pdf?rev=9e06d51fad6c4b7db61245212604887c&sc_lang=en#page=17)

Verified on 6 December 2026, the PHO business-plan PDF SHA-256 is `d74feb40a3f3a44264196ac71d60f4bcb7b967dbaa8d8d97b818ff77e136c8d1`. The PHO slides PDF SHA-256 is `1c0dd751199cf4c43f716d025abc841f98ef6f3de6eccf8df1f041d889b83ef2`.

Will can extend the assay reconciliation to later provincial releases and seek stable contributor rosters, testing eligibility by setting and patient-residence coverage for either candidate. Torkel can assess winter climate support once the observation geography and its boundaries are defined. [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Download the 29 INSPQ PDFs by `url` and `filename` in the [source ledger](../data/canada-rvdss-quebec-assay-sources.csv) and the corresponding PHAC HTML from the [early archive ledger](../data/pilots/canada-rvdss-early/sources.csv) into separate ignored local directories. The checker uses the exact INSPQ PDF digests and existing PHAC Table 1 content digests. The PHAC reader uses `lxml` and `pdfplumber`. Poppler reads the embedded text on 27 pages. Two image-only pages use the [numeric transcription](../data/canada-rvdss-quebec-assay-image-rows.csv) in the displayed order of the six groups and province total. Blank assay results in the output preserve printed dashes. A reported `0/0` stays numeric. The method and geography totals sum only the published numeric pairs. Keep the raw provider PDFs and generated comparison in the ignored directories.

```sh
python -B scripts/check_canada_rvdss_quebec_assays.py \
    "$INSPQ_RVDSS" "$PHAC_EARLY" > results/canada-quebec-assays.csv
```

Freshly downloaded PHAC reports reproduced the 203 rows at SHA-256 `097cd13824e860e9c18250bce07f7b511febe52528cc75bafc31aa9707f39a43`. A separate `pdfplumber` table extraction matched the 189 rows with embedded text. I visually checked both image rows against the pinned original pages. The previously staged contributor pairs and committed province export independently matched all 203 federal pairs. The replay uses only the Canadian common training winter.
