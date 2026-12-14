# Quebec’s regional RSV testing mix across the 2016–17 cutoff

11 December 2026 · Starting main `50b69589de74d9ca2143550a1480ca4233565767` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Montréal accounted for **58.21–58.72%** of Quebec’s reported RSV RT-PCR tests during the 13 complete training weeks and **33.84–36.94%** during the 16 complete tuning weeks of the 2016–17 winter comparison. Its all-assay share fell from 54.19% to 33.86%. The Montréal row represents the location of the sentinel laboratories. The earlier page-one audit established a decline for the Montréal–Laval reporting group. The page-two counts show that the decline still holds for Montréal alone, under every allocation compatible with the published margins. [INSPQ archive](https://www.inspq.qc.ca/influenza/archives/2016-2017) · [2016–17 reporting groups](2026-12-10_will_quebec_2016_17_group_assays.md)

| Complete native weeks | Provincial RT-PCR tests | Montréal RT-PCR test bounds | Locations with a positive RT-PCR lower bound on every week |
| --- | ---: | ---: | --- |
| Training, 8 October to 31 December 2016 (13) | 11,038 | 6,425–6,482 | Capitale-Nationale and Montréal |
| Tuning, 7 January to 22 April 2017 (16) | 36,295 | 12,284–13,407 | Bas-Saint-Laurent, Capitale-Nationale, Mauricie et Centre-du-Québec, Montréal, Lanaudière and Montérégie |

Bas-Saint-Laurent has a positive lower bound on all 12 training weeks with reconcilable regional counts. One issue prevents classification on the full training calendar. For comparison, the earlier 2015–16 audit identifies positive lower bounds on all 29 weeks in Bas-Saint-Laurent, Capitale-Nationale and Montréal, with Montréal accounting for 54.75–55.34% of provincial RT-PCR tests. [2015–16 regional replay](2026-12-07_will_quebec_regional_rtpcr_support.md)

## The regional row on 24 December

Page two of the 24 December issue prints `3/1 (0.00 %)` for Saguenay–Lac-Saint-Jean (02). Those entries sum with the other six Nord-Est rows to the published page-one group total of 9 positives in 113 tests. The printed province pair also agrees between pages. A numerator above its denominator leaves no feasible allocation of positive and negative counts for the Nord-Est group. The receipt retains all seven printed regional rows and leaves their bounds blank for that week. All 515 other region-weeks reconcile. This is a separate source constraint from the previously documented INSPQ–PHAC difference on 24 December. [Original regional table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-51.pdf#page=2) · [Original assay table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-51.pdf#page=1) · [Federal comparison](2026-12-10_will_quebec_2016_17_group_assays.md#the-24-december-difference)

Keep the original same-issue PHAC pairs and matched calendar for the comparator. Will can ask LSPQ for the corrected 24 December pair, any dated revision to the Nord-Est aggregate, and weekly counts by performing laboratory, assay, care setting and verified patient residence or referral. Torkel can assess geographic weather support once those margins establish the reporting footprint. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Use the 29 INSPQ PDFs from the official archive, downloaded 11 December 2026 and verified against the existing full-file SHA-256 pins. The ledger records source version by native Saturday and the receipt records counts of reported tests and positives. The new transcription records page-two RSV pairs on the 20 image-only dates in RSS order 01–18, followed by the separately printed province total. The script verifies the existing page-one assay and all-assay margins, checks page two against them, and computes attainable endpoints separately for positive and negative allocations. Each interval applies to one region. Summing regional maxima can exceed the known group count. [Source ledger](../data/canada-rvdss-quebec-2016-17-assay-sources.csv) · [Scanned-page transcription](../data/canada-rvdss-quebec-2016-17-region-image-rows.csv) · [Bounds and interpretation](../notes/audits/canada-rvdss-quebec-lab-location.md#rt-pcr-support-by-reporting-region)

```sh
python3 -B scripts/audit_canada_rvdss_quebec_2016_17_region_naat.py "$INSPQ_RVDSS" \
  > results/canada-quebec-2016-17-regional-rtpcr.csv
```

The 522 data rows reproduce at SHA-256 `e728b7b6f9b67fcd4c8a6e056e923ab75ebebd8fe73878da812dc440e1c9ef85`. Poppler and MuPDF agree on all 171 RSV pairs across the nine text pages, including printed totals. Two grid-clipped OCR preparations read the 380 pairs on the 20 scanned pages. Source crop inspection resolved reading differences and confirmed the infeasible printed pair. An independent integer optimization matches all 2,060 endpoints and confirms the Nord-Est infeasibility. A modified final PDF failed its pin before output. Julia 1.11.2 project setup and all 265 Python fixtures passed. The source audit ends on 22 April 2017 and uses the native Sunday–Saturday intervals.
