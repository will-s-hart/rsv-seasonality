# Quebec RSV reporting by sentinel-laboratory region

Page 2 of the INSPQ weekly reports supplies all-assay RSV tests and detections for each of Quebec’s 18 health regions, identified by the location of the reporting sentinel laboratories. It gives a finer reporting geography than the six groups audited on page 1. The 29 common-winter Saturdays run from 10 October 2015 through 23 April 2016. Summing the individual regions reproduced every page 2 provincial total and all 203 page 1 group and provincial pairs. The [separate federal reconciliation](canada-rvdss-early-regions.md#quebec-reporting-regions-and-rsv-assay-mix) still applies because it compares the two publications. [Example regional table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2)

## Reporting coverage

- All 522 region-weeks have a published numeric pair. On 402, the test denominator is positive. Each week has positive tests in 10 to 15 regions.
- Seven regions have positive tests throughout. They are Bas-Saint-Laurent, Capitale-Nationale, Mauricie et Centre-du-Québec, Montréal, Laval, Lanaudière and Montérégie. Nord-du-Québec, Nunavik and Terres-Cries-de-la-Baie-James show `0/0` on all 29 dates. A printed `0/0` gives an unavailable positivity estimate. The tables leave the cause of a zero test count unresolved.
- Montréal accounts for 22,536 of 45,545 provincial tests (49.48%) and 22,536 of 22,736 Montréal–Laval tests (99.12%). Laval contributes 200 tests. These shares describe reported tests assigned to laboratory regions. Page 2 does not identify the separate RSV assay counts within each region.

The LSPQ activity report for April 2015 through March 2016 describes weekly aggregate submissions from 45 sentinel hospital laboratories in 16 of 18 health regions, and confirms that LSPQ passed respiratory surveillance aggregates to PHAC. On the 29 weekly pages, the separately labeled influenza detail shows between 42 and 46 of 46 sentinel laboratories. The report and weekly pages provide different counts and scopes. A dated lab roster and RSV-specific weekly submissions are needed to reconcile participation. The LSPQ report was retrieved at SHA-256 `80fa841ac68fe7aa43794f24f677d67f00d6a7045d00d043d72c49135853f9a7`. [LSPQ activity report, section 2.6.1](https://www.inspq.qc.ca/sites/default/files/publications/2212_rapport_activites_laboratoire_sante_publique.pdf#page=25)

A retrospective study of the continuous surveillance system confirms year-round RSV reporting from sentinel hospital laboratories and provides nine test and positive season controls for July 2013 through March 2022. Its first six season pairs exceed sums from the pinned original federal weeks on two tested calendars, including four seasons with complete federal issue coverage. The study offers a data-request route for exact calendar bounds and weekly vintages. Dated facility and diagnostic eligibility remain open. [Published study methods](https://pmc.ncbi.nlm.nih.gov/articles/PMC12684828/#Sec3) · [Season replay](../Reports/2026-12-09_will_quebec_continuous_rsv_season_controls.md)

Will can use these results to define a candidate surveillance sensitivity based on laboratory location, leaving it distinct from a population-weighted exposure. For a catchment comparison, Will needs a dated lab-to-region roster, treatment of absent and zero submissions, and aggregate patient residence or referral flows by performing laboratory. Those data would let Torkel assess winter weather support on a defined footprint. The Québec comparison remains part of the contingency or expansion qualification. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## RT-PCR support by reporting region

Page 1 gives counts by assay for six groups, and page 2 gives counts across all assays for the 18 individual regions. The reports call the nucleic acid amplification test (NAAT) RT-PCR. For each group and week, first split both published tables into positive and negative test counts. In a given region, let `R` be its all-assay count in either result category, `G` the group all-assay count and `P` the group's RT-PCR count. The region must supply at least `max(0, P − (G − R))` and can supply at most `min(R, P)` in that category. Positive and negative allocations are independent, so adding the two minima or the two maxima gives attainable bounds on the regional denominator. The other assays can fill the remaining margins at either endpoint. Bounds for a region over the winter add across independent weeks. Regional extrema are individual bounds, and several regions may compete for the same group counts. [Original assay table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=1) · [Original regional table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2)

Of 522 region-weeks, 169 have positive RT-PCR lower bounds, 154 have zero lower and positive upper bounds, and 199 have zero upper bounds. Those 199 include 79 with positive all-assay tests. Bas-Saint-Laurent (01), Capitale-Nationale (03) and Montréal (06) have positive lower bounds on all 29 dates, compared with seven regions with an all-assay denominator on every date. Montréal accounts for 18,538–18,738 of the province's 33,859 reported RT-PCR tests (54.75–55.34%). Its all-assay share is 49.48%. Laval (13) could account for any number from zero to 200 RT-PCR tests over the winter, and its weekly lower bound is always zero. For Montérégie (16), the group contains one region, so the denominator is identified in all 29 weeks and positive in seven. [Replay report](../Reports/2026-12-07_will_quebec_regional_rtpcr_support.md)

A printed dash contributes zero to the published arithmetic when the numeric assays already reconcile to the all-assay count. The receipt preserves the dash flag so it can be distinguished from a reported numeric zero. These bounds apply to the provincial publications and the locations of their sentinel laboratories. A more precise RT-PCR footprint needs dated assay counts by region or lab, and resident exposure weights need patient-residence or referral data. The same-week provincial-to-federal reconciliation still applies to any comparison involving the PHAC series. [Federal reconciliation](canada-rvdss-early-regions.md#quebec-reporting-regions-and-rsv-assay-mix) · [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Patient residence and specimen eligibility

Page 3 of the 29 pinned weekly reports publishes patient residence for influenza A and B positives, with separate culture, antigen and RT-PCR columns and categories for residence outside Quebec or unknown. The RSV rows on pages 1 and 2 are by laboratory location. The residence page supplies influenza positive counts without tested denominators. It establishes that the publication distinguishes the two geographic definitions. [Example laboratory table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2) · [Example residence table](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=3)

Across the 58 influenza week–type pairs, provincial positives agree between the laboratory and residence tables for 42 pairs. Within these 42 pairs, 27 have different regional counts. Half the sum of absolute differences between regional counts, calculated separately for each matching week and type and then summed, is 566 of 3,239 (17.47%). In these same pairs Montréal accounts for 1,408 positives by laboratory location (43.47%) and 905 by residence (27.94%). The 16 pairs with different province totals have 38 more positives in the laboratory tables and are omitted from this calculation. The differences describe published influenza margins. Patient-level linkage, RSV residence and the residence of patients with negative tests still require separate evidence. [Replay report](../Reports/2026-12-07_will_quebec_surveillance_geography.md)

The contemporaneous INSPQ hospital study explicitly describes the hospitalized fraction of the routine sentinel stream as unknown. Its prospective study during epidemiological weeks 07–14 of 2016 names four acute-care hospitals in Chicoutimi, Rimouski, Laval and Haut-Richelieu. Its specimen eligibility covered children and adults with influenza-like illness hospitalized at least 24 hours or awaiting admission in the emergency department. The LSPQ panel included RSV. Of 1,068 patients sampled, 1,042 specimens were sent to LSPQ and 623 patients entered the main analysis. Those 623 came from Laval (297), Haut-Richelieu (128), Chicoutimi (128) and Rimouski (70). The documented eligibility and sites apply to the clinical study. [INSPQ hospital study, sections 1, 3, 4 and 6](https://www.inspq.qc.ca/publications/2235)

Will can ask the LSPQ surveillance program whether the source for the influenza residence table also recorded RSV testing by residence in 2015–2016. Request weekly positive and tested counts by performing laboratory, patient residence, assay and care setting, including out-of-province and unknown residence, and the roster and rules for absent and zero submissions. This would let Will reconcile the counts to the original laboratory-region totals and establish which testing population they describe. Torkel can check weather support once the RSV reporting footprint is defined. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Specimen collection weeks and diagnostic test coverage

The influenza detail on page 2 separates positive results reported in each issue by whether the specimen was collected before its native Sunday or during the issue week. The two counts sum to the reported total in all 29 issues. Earlier collections account for 542 of 11,316 influenza-positive results (4.79%) and occur in 20 issues. Exact earlier dates and the parallel RSV collection breakdown remain unresolved. Use the original issue date for the current comparison. A specimen-week or historical as-of sensitivity requires records of collection and reporting dates for RSV tests and positives. [Example issue, page 2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-06.pdf#page=2) · [Replay report](../Reports/2026-12-08_will_quebec_specimen_report_weeks.md)

The RSV denominator differs from both provincial influenza denominators on every date. Across 522 lab-region weeks, all three denominators were positive on 400 and zero on 90. Thirty report positive influenza test counts with zero RSV tests. Lanaudière reports the reverse for the 16 and 23 April issues. These are counts of reported tests. They leave specimen overlap, test eligibility and the reason for a zero unresolved. Will can ask LSPQ for the historical reporting instructions and aggregate RSV tests and positives keyed by both collection and report week, performing laboratory, assay, patient residence and care setting. Include late and revised submissions, missing versus zero, and the weekly active roster. [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## October 2022 reporting platform change

The LSPQ circular dated 21 October 2022 describes moving from submissions by about 40 laboratories to automated extraction from network laboratory information systems. It schedules the change for the week of 24 October and announces coverage of all network microbiology labs. Across the four issues surrounding that week, all 28 RSV group and province count pairs matched the federal tables. Three INSPQ archive display dates were two or three days later than the corresponding native Saturday end dates. The first issue with complete automated feeds and the old RSV-specific roster and date fields remain open. Keep the original 2015–2016 weekly sentinel issues as the comparator and retain the reporting epoch when qualifying any later extension. [Provider circular](https://www.inspq.qc.ca/sites/default/files/lspq/lettre_annonce_reseau_sentinelle_virus_respiratoires.pdf#page=1) · [Source checks and exact count pairs](../Reports/2026-12-08_will_quebec_reporting_transition.md)

## Earlier winter assay support

The original INSPQ PDFs for all 29 weeks of the 2013–14 training winter provide two Quebec-only RSV pairs, 58 positives in 613 tests on 21 December and 127 in 967 on 28 December. The remaining 27 dates match the original federal pairs. The 2013–14 and 2014–15 LSPQ activity reports each describe 46 hospital sentinels in 16 of 18 regions. The influenza footer lists 45 throughout the first winter and first lists 46 on 13 December 2014. Keep the two December 2013 pairs for a separately labelled provincial comparison and retain the original federal exclusions in the matched cohort. Will can ask which outbound reports and roster versions account for the two source gaps and the printed lab count change. [Source and participation replay](../Reports/2026-12-09_will_quebec_early_winter_source_support.md)

The 2014–15 archive supplies 28 of the 29 provincial winter issues and RT-PCR accounts for 73.75% of the tests across those issues. The 27 December 2014 provincial issue supplies 271 positives in 2,400 tests on the date without an original federal issue. The 14 February 2015 provincial PDF remains unavailable. All positive counts and 25 of 27 test denominators agree on the common dates. A single reporting group accounts for each discrepancy. Preserve the scope and issue date of each source. The RSV-specific laboratory roster, eligibility and patient geography still require provider records. [Earlier winter reconciliation](../Reports/2026-12-09_will_quebec_2014_15_assay_receipt.md)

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

For the influenza geography comparison, use the same pinned directory and the [two image-page transcriptions](../data/canada-rvdss-quebec-influenza-geography-image-rows.csv). The output keeps the two influenza types and both residence-only categories. The laboratory side supplies 18 regions and is padded with zeros at the two residence-only categories for the margin comparison.

```sh
python3 -B scripts/audit_canada_rvdss_quebec_geography.py "$INSPQ_RVDSS" \
  > results/canada-quebec-influenza-geography.csv
```

Group the result by `week_end` and `influenza_type`. For each group, compare the sums of `lab_positives` and `resident_positives`. For groups with equal totals, sum `abs(lab_positives - resident_positives)` over the 20 geography categories and divide by two.

The timing and diagnostic coverage replay uses the same PDF directory. It preserves both influenza denominators and uses the [page 2 image transcription](../data/canada-rvdss-quebec-specimen-image-rows.csv) for the two scanned issues.

```sh
python3 -B scripts/audit_canada_rvdss_quebec_specimen_weeks.py "$INSPQ_RVDSS" \
  > results/canada-quebec-specimen-report-weeks.json
```
