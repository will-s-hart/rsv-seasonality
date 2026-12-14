# Canadian comparator qualification on one common training winter

6 December 2026 · Starting main `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5` · [Comparator tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Ontario and Quebec are candidates for further reporting review. In the 2015–2016 winter overlap, observed Ontario and Quebec positivity peaked within a week of both US PCR regions. Fixed-label Ontario peaked a week later than the original province aggregate. Regina and the Prairies aggregate peaked at the comparison boundary. The Japan–US pilot can proceed under its agreed scope while Canadian catchment, assay mix, eligibility and winter climate support are assessed. [Steering decision](2026-12-06_steering_committee.md#decisions-and-votes)

## Recorded timing

Use the complete native weeks through the October–April overlap. Canadian and US reporting weeks end on Saturday. Japan retains its Monday–Sunday weeks and the comparison labels them with the Saturday immediately before the native end. The 29 common Saturday labels run from 10 October 2015 through 23 April 2016. Compare each location's own reported detections per test or notifications per sentinel site. The three-week result pools the numerators and denominators from adjacent weeks. A boundary flag identifies a peak on the first or last available centre. The complete-window rule leaves British Columbia's timing unresolved because the original 7 November report gives unavailable values. [Pilot calendar](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [PHAC source audit](../notes/audits/canada-rvdss-early-regions.md#geography-and-reconciliation)

| Stream | Complete weeks | Denominator sum in available weeks | Weekly peak Saturday | Three-week peak centre |
| --- | ---: | ---: | --- | --- |
| Original PHAC Atlantic | 29 | 7,268 tests | 26 Mar 2016 | 2 Apr 2016 |
| Original PHAC British Columbia | 28 | 11,736 tests | — | — |
| Original PHAC Ontario | 29 | 44,739 tests | 30 Jan 2016 | 30 Jan 2016 |
| Original PHAC Prairies | 29 | 40,175 tests | 23 Apr 2016, boundary | 16 Apr 2016, boundary |
| Original PHAC Quebec | 29 | 45,755 tests | 6 Feb 2016 | 30 Jan 2016 |
| Fixed Ontario, eight labels | 29 | 29,218 tests | 6 Feb 2016 | 6 Feb 2016 |
| Fixed Quebec, four labels | 29 | 31,464 tests | 6 Feb 2016 | 30 Jan 2016 |
| Fixed Saskatchewan, Regina label | 29 | 10,848 tests | 23 Apr 2016, boundary | 16 Apr 2016, boundary |
| Historical NREVSS Region 1 | 29 | 12,218 PCR tests | 6 Feb 2016 | 30 Jan 2016 |
| Historical NREVSS Region 5 | 29 | 92,818 PCR tests | 6 Feb 2016 | 30 Jan 2016 |
| Final NESID Hokkaido | 29 | 4,118 site-weeks | 21 Nov 2015 | 14 Nov 2015 |
| Final NESID Okinawa | 29 | 986 site-weeks | 23 Apr 2016, boundary | 16 Apr 2016, boundary |

## Proposed use and evidence gaps

For the fixed-label sensitivity, use the original PHAC weeks throughout and require a numeric detection count and positive compatible denominator for every selected label. Keep an incomplete native week in the calendar with missing observation support. Compare alternative streams on the common eligible dates. The 226-week replay supports all selected Ontario labels on 98 of 104 evaluation dates and all selected Quebec labels on 103. Their complete fixed-label totals cover 65% and 69% of the respective published province tests in this one winter. Those percentages measure recorded tests within the selected labels. Patient residence and staffing or eligibility changes need separate verification. The broader aggregate series retains the two unavailable reports from 2013–2014. [Contributor crosswalk](https://github.com/will-s-hart/rsv-seasonality/pull/113) · [Earlier archive gaps](https://github.com/will-s-hart/rsv-seasonality/pull/104)

Ontario's earlier linked RVDSS study describes multiplex PCR and a reporting network of 11 public health and six hospital laboratories, with the study series ending in 2013. Public Health Ontario records a change in multiplex test volume in 2018–2019. INSPQ describes a weekly hospital-laboratory stream passed to PHAC. Its separate 2016–2017 hospital study shows a provincial sentinel RSV curve beside its own inpatient sampling. These sources establish historical testing context. An assay- and eligibility-specific denominator linked to each retained PHAC label and week remains unverified. Keep the Canada counts as reported RSV tests, with a separate observation model from US PCR and Japanese sentinel reports. [Ontario RVDSS study](https://pmc.ncbi.nlm.nih.gov/articles/PMC8141702/#sec2) · [PHO testing timeline](https://www.publichealthontario.ca/-/media/Event-Presentations/2021/beyond-flu-trends-respiratory-infection-outbreaks.pdf?rev=9e06d51fad6c4b7db61245212604887c&sc_lang=en#page=17) · [INSPQ laboratory surveillance](https://www.inspq.qc.ca/lspq/surveillance-en-laboratoire-des-infections) · [INSPQ 2016–2017 report](https://www.inspq.qc.ca/sites/default/files/publications/2352_hospitalisations_complications_influenza_2016_17.pdf#page=14)

Will can verify the historical denominator and eligibility for the Ontario and Quebec candidates and define which weekly counts apply to which geography. Torkel can then compare resident-weighted winter temperature and specific humidity with both US regions using an independently justified geography and civil-clock rule. The timing overlap observed here supplies one winter of reporting evidence. The weather contrast remains unmeasured.

## Replay

Build the verified [Japan–US staging bundle](../notes/modelling-methodology.md#first-pilot-inputs) and generate the contributor `--by pair` CSV from the [crosswalk replay](https://github.com/will-s-hart/rsv-seasonality/blob/06559f3b960ad74af33b768387d92e265c02add7/Reports/2026-12-06_will_canada_rvdss_lab_crosswalk.md#replay). The timing command checks both input digests and the committed early PHAC extract.

```sh
python -B scripts/compare_canada_rvdss_winter_timing.py "$PILOT_BUNDLE/weekly.csv" \
    "$PHAC_CONTRIBUTOR_PAIRS" > results/canada-winter-timing.csv
```

The independent table join and rolling-ratio calculation matched all 12 rows, the 347 available location-weeks and each peak and boundary flag. The result reproduced at SHA-256 `db00ad568825b2b90eada734855f7fed3630cf52528c0ece22bbbcda185795fc`. The Japan–US tuning and evaluation windows stayed reserved.
