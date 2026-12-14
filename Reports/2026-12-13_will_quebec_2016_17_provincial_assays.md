# Quebec’s provincial RSV assay coverage across 2016–17

13 December 2026 · [Starting main `ff036c34c70d4b8c08f96f3bdb2c52207a1959a4`](https://github.com/will-s-hart/rsv-seasonality/commit/ff036c34c70d4b8c08f96f3bdb2c52207a1959a4) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 23 original Quebec issues outside the audited winter complete the provincial assay series from 3 September 2016 to 26 August 2017. The archive reports a positive RT-PCR test denominator on all 52 Saturdays, including 18 complete training weeks and 34 tuning weeks. RT-PCR accounts for 59,206 of 70,288 published provincial RSV tests. The provincial all-assay pair matches the original federal Table 1 on 50 of 52 dates. The two sources give the same detection count on 27 May and report 780 and 779 tests, respectively. [INSPQ archive](https://www.inspq.qc.ca/influenza/archives/2016-2017) · [Earlier group-level winter audit](2026-12-10_will_quebec_2016_17_group_assays.md)

| Window | Weeks | INSPQ all-assay detections / tests | INSPQ RT-PCR detections / tests | RT-PCR share of tests | Exact PHAC all-assay matches |
| --- | ---: | ---: | ---: | ---: | ---: |
| 3 September – 1 October | 5 | 18 / 2,512 | 13 / 1,781 | 70.90% | 5 |
| 8 October – 22 April | 29 | 6,827 / 55,652 | 5,670 / 47,333 | 85.05% | 28 |
| 29 April – 26 August | 18 | 217 / 12,124 | 182 / 10,092 | 83.24% | 17 |
| Full season | 52 | 7,062 / 70,288 | 5,865 / 59,206 | 84.23% | 50 |

The 23 added issues contribute 195 detections in 11,873 RT-PCR tests and 40 detections in 2,763 culture or antigen tests. The 5 August issue reports zero antigen tests and zero antigen detections, with 63 culture and 375 RT-PCR tests. All three INSPQ assay pairs reconcile to the printed provincial total on each added date. On 27 May, INSPQ prints 0/76 for culture, 2/44 for antigen and 9/660 for RT-PCR, summing to 11/780. The original federal table gives 11/779. The previously documented 24 December difference remains 227/1,750 versus 174/1,275. Keep the original pairs and apply the common-date rule if exact federal agreement is prespecified. [5 August INSPQ](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2017-31.pdf#page=1) · [27 May INSPQ](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2017-21.pdf#page=1) · [27 May PHAC](http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2016-2017/21/rvdi_divr21-eng.php) · [24 December replay](2026-12-10_will_quebec_2016_17_group_assays.md#the-24-december-difference)

Use the PDF heading and the dated federal Table 1 to align native weeks. The INSPQ archive displays `1er septembre 2016` on its Week 39 link. The linked PDF prints 1 October and gives the same 5/585 all-assay pair as PHAC's 1 October issue. On the federal 2017 Week 30 page the URL uses 30 July, while the native report and Table 1 give 29 July. [Week 39 INSPQ](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-39.pdf#page=1) · [Week 39 PHAC](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-39-ending-october-1-2016.html) · [Week 30 PHAC](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-30-ending-july-30-2017.html)

## Qualification status

The full-season provincial counts extend the assay evidence for the 20 December review. The fixed-cohort qualification remains on its existing same-issue all-assay basis. The added assay verification covers the provincial total. Performing facilities, weekly referral and patient-residence coverage, and specimen versus report-week allocation remain open. The separate missing federal originals are 21 December 2013 and 27 December 2014. Preserve the earlier original-report flags and keep the reconstructed vintage evidence separately labelled. Will can request the one-test 27 May reconciliation and dated assay and contributor counts by performing facility. Torkel can assess weather coverage once the observation footprint is defensible. [Native-week support](../notes/audits/canada-rvdss-native-week-support.md) · [Comparator evidence #224](https://github.com/will-s-hart/rsv-seasonality/pull/224) · [20 December handoff](https://github.com/will-s-hart/rsv-seasonality/issues/107#issuecomment-7671813437)

## Reproduction

Save the 29 existing [winter PDFs](../data/canada-rvdss-quebec-2016-17-assay-sources.csv) and the 23 [additional PDFs](../data/canada-rvdss-quebec-2016-17-shoulder-province-sources.csv) under their publisher filenames. Save the corresponding 52 PHAC HTML issues under the dated filenames in the [early federal source ledger](../data/pilots/canada-rvdss-early/sources.csv). The audit checks the PDF hashes and the original Table 1 digests and report dates. It uses the pinned transcriptions for scanned rows and Poppler for text tables.

```sh
python3 -B scripts/audit_canada_rvdss_quebec_2016_17_province.py "$INSPQ_PDFS" "$PHAC_REPORTS" \
  > results/quebec-2016-17-provincial-assays.csv
```

The 52-row CSV reproduces SHA-256 `72f90fbbd3b29cdd3c2ba2ca9f1cc1f764b1a20456096005f00cd8acf28395d7`. Poppler and MuPDF confirmed the issue dates and provincial count pairs for the 23 added dates, including direct inspection of the 20 scanned issues. The independent read matched the 115 INSPQ and federal count pairs, and the pinned broader federal archive reproduced all 52 federal pairs. The existing 203-row winter receipt reproduced byte for byte. A changed PDF and a changed federal Table 1 failed before output. An inconsistent scan transcription also failed. All 341 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed.
