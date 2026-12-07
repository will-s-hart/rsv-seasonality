# Quebec RSV reporting by sentinel-laboratory region

Page 2 of the INSPQ weekly reports supplies all-assay RSV tests and detections for each of Quebec’s 18 health regions, identified by the location of the reporting sentinel laboratories. It gives a finer reporting geography than the six groups audited on page 1. The 29 common-winter Saturdays run from 10 October 2015 through 23 April 2016. Summing the individual regions reproduced every page 2 provincial total and all 203 page 1 group and provincial pairs. The [separate federal reconciliation](canada-rvdss-early-regions.md#quebec-reporting-regions-and-rsv-assay-mix) still applies because it compares the two publications. [Example regional table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2)

## Reporting coverage

- All 522 region-weeks have a published numeric pair. On 402, the test denominator is positive. Each week has positive tests in 10 to 15 regions.
- Seven regions have positive tests throughout. They are Bas-Saint-Laurent, Capitale-Nationale, Mauricie et Centre-du-Québec, Montréal, Laval, Lanaudière and Montérégie. Nord-du-Québec, Nunavik and Terres-Cries-de-la-Baie-James show `0/0` on all 29 dates. A printed `0/0` gives an unavailable positivity estimate. The tables leave the cause of a zero test count unresolved.
- Montréal accounts for 22,536 of 45,545 provincial tests (49.48%) and 22,536 of 22,736 Montréal–Laval tests (99.12%). Laval contributes 200 tests. These shares describe reported tests assigned to laboratory regions. Page 2 does not identify the separate RSV assay counts within each region.

The LSPQ activity report for April 2015 through March 2016 describes weekly aggregate submissions from 45 sentinel hospital laboratories in 16 of 18 health regions, and confirms that LSPQ passed respiratory surveillance aggregates to PHAC. On the 29 weekly pages, the separately labeled influenza detail shows between 42 and 46 of 46 sentinel laboratories. The report and weekly pages provide different counts and scopes. A dated lab roster and RSV-specific weekly submissions are needed to reconcile participation. The LSPQ report was retrieved at SHA-256 `80fa841ac68fe7aa43794f24f677d67f00d6a7045d00d043d72c49135853f9a7`. [LSPQ activity report, section 2.6.1](https://www.inspq.qc.ca/sites/default/files/publications/2212_rapport_activites_laboratoire_sante_publique.pdf#page=25)

Will can use these results to define a candidate surveillance sensitivity based on laboratory location, leaving it distinct from a population-weighted exposure. For a catchment comparison, Will needs a dated lab-to-region roster, treatment of absent and zero submissions, and aggregate patient residence or referral flows by performing laboratory. Those data would let Torkel assess winter weather support on a defined footprint. The Québec comparison remains part of the contingency or expansion qualification. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## RT-PCR support by reporting region

Page 1 gives counts by assay for six groups, and page 2 gives counts across all assays for the 18 individual regions. The reports call the nucleic acid amplification test (NAAT) RT-PCR. For each group and week, first split both published tables into positive and negative test counts. In a given region, let `R` be its all-assay count in either result category, `G` the group all-assay count and `P` the group's RT-PCR count. The region must supply at least `max(0, P − (G − R))` and can supply at most `min(R, P)` in that category. Positive and negative allocations are independent, so adding the two minima or the two maxima gives attainable bounds on the regional denominator. The other assays can fill the remaining margins at either endpoint. Bounds for a region over the winter add across independent weeks. Regional extrema are individual bounds, and several regions may compete for the same group counts. [Original assay table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=1) · [Original regional table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2)

Of 522 region-weeks, 169 have positive RT-PCR lower bounds, 154 have zero lower and positive upper bounds, and 199 have zero upper bounds. Those 199 include 79 with positive all-assay tests. Bas-Saint-Laurent (01), Capitale-Nationale (03) and Montréal (06) have positive lower bounds on all 29 dates, compared with seven regions with an all-assay denominator on every date. Montréal accounts for 18,538–18,738 of the province's 33,859 reported RT-PCR tests (54.75–55.34%). Its all-assay share is 49.48%. Laval (13) could account for any number from zero to 200 RT-PCR tests over the winter, and its weekly lower bound is always zero. For Montérégie (16), the group contains one region, so the denominator is identified in all 29 weeks and positive in seven. [Replay report](../Reports/2026-12-07_will_quebec_regional_rtpcr_support.md)

A printed dash contributes zero to the published arithmetic when the numeric assays already reconcile to the all-assay count. The receipt preserves the dash flag so it can be distinguished from a reported numeric zero. These bounds apply to the provincial publications and the locations of their sentinel laboratories. A more precise RT-PCR footprint needs dated assay counts by region or lab, and resident exposure weights need patient-residence or referral data. The same-week provincial-to-federal reconciliation still applies to any comparison involving the PHAC series. [Federal reconciliation](canada-rvdss-early-regions.md#quebec-reporting-regions-and-rsv-assay-mix) · [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the audit

Use the 29 PDF filenames, URLs and SHA-256 values in the [existing INSPQ source ledger](../data/canada-rvdss-quebec-assay-sources.csv). Poppler reads the PDF text. The [transcription for the two image-only pages](../data/canada-rvdss-quebec-region-image-rows.csv) records the RSV pairs in RSS order 01–18 and the separately printed total. The checker validates the full PDF pin before reading either page and checks the page 2 province and the corresponding page 1 groups. It writes the native Saturday, RSS, count pair, source filename and extraction mode. Keep the source PDFs and the generated regional comparison in ignored directories.

```sh
python3 -B scripts/check_canada_rvdss_quebec_regions.py "$INSPQ_RVDSS" \
  > results/canada-quebec-regions.csv
```

With the same PDF directory and pins, write one bound row per native week and individual region.

```sh
python3 -B scripts/audit_canada_rvdss_quebec_region_naat.py "$INSPQ_RVDSS" \
  > results/canada-quebec-regional-rtpcr-support.csv
```
