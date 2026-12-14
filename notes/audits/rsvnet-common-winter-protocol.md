# Common-winter timing comparison for the US pilot

The 2018–19 season supplies 29 complete October–April weeks inside the evaluation panel for the RSV-NET sites labeled Connecticut, Michigan and Minnesota. Compare the timing of each site's observed hospitalization rates with that of weekly NREVSS PCR positivity in its HHS region. Use the published adult group as the primary comparison. Repeat separately for all ages, ages 0–17, and ages 0–4. The age groups overlap and Michigan and Minnesota share the same PCR comparator. Report each pair separately. [RSV-NET coverage audit](https://github.com/will-s-hart/rsv-seasonality/pull/84) · [Retrospective split](../modelling-methodology.md#retrospective-surveillance-cutoffs)

## Comparison calendar

Match the published RSV-NET Saturday label to the historical NREVSS Saturday label. Apply the project's Sunday–Saturday complete-local-interval convention and keep weeks wholly within both October 1–April 30 and the assigned period. The October–April dates follow pre-pandemic RSV-NET surveillance methods. For 2018–19, the first published label, 6 October, has a nominal start on 30 September. The last label, 4 May, has a nominal end after 30 April. Both are excluded from the primary comparison. This rule uses the calendar because the export supplies week-ending dates and leaves the number of contributing admission days in the edge weeks undocumented. [CDC RSV-NET methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [Pre-pandemic surveillance methods](https://jamanetwork.com/journals/jamanetworkopen/fullarticle/2826104)

| Published season and sites | Week endings inside October–April | Pilot assignments for those weeks | Use |
| --- | --- | --- | --- |
| 2016–17, Minnesota adults | 8 October 2016–29 April 2017 | 13 training, 17 tuning | Coverage context |
| 2017–18, Minnesota adults | 7 October 2017–28 April 2018 | 13 tuning, one crossing, 16 evaluation | Coverage context |
| 2018–19, Connecticut, Michigan, Minnesota | 13 October 2018–27 April 2019 | 29 evaluation per site and age group | Complete-winter comparison |
| 2019–20, Connecticut, Michigan, Minnesota | 12 October 2019–25 April 2020 | 12 evaluation and 17 outside the pilot per site and age group | Optional date-labeled October–December trajectory through 28 December 2019, with seasonal peak omitted |

The 2018–19 comparison includes 87 adult site-weeks and 348 site–age–weeks across all four age groups. Retain Sunday–Saturday weeks ending between the listed bounds inclusive, without shifting dates to align peaks. The comparison uses all complete tested PCR weeks in HHS Region 1 for Connecticut and HHS Region 5 for Michigan and Minnesota. Use the source outlier flag as annotation. The exact historical laboratory participation, test date convention and patient catchment remain open. [HHS definitions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html) · [NREVSS source audit](surveillance-audit-2013-2019.md#us-historical-nrevss)

## Peak timing

1. Before inspecting weekly estimates, record this protocol's ref, the locked model and prediction refs if used, the NREVSS origin pin, and the exact RSV-NET extraction time, dataset update time and SHA-256. Select the observed weekly rate per 100,000 with all races and sexes combined. Match exactly one finite, nonnegative rate and one PCR week for each of the 29 dates. Require positive reported tests and a detection count between zero and the test count inclusive. Keep numeric zeros. Mark a pair unavailable for a missing, duplicate, or invalid week and record the affected dates. Keep the fixed window for the other pairs.
2. Compute the unsmoothed peak of the published admission rate and the unsmoothed peak of PCR detections divided by reported PCR tests. Compare rate values as published and PCR ratios at their exact integer precision. An entirely flat series has no identifiable peak. Retain all tied maximum dates to show the effect of discrete and rounded observations.
3. Report the earliest maximum date in each series and the signed difference in weeks (admission minus PCR). Also report the minimum and maximum differences across all tied peak dates. A maximum at either endpoint of either series is an edge maximum. Show its date and mark the paired peak difference as boundary-limited. Summarize each site's difference in weeks without pooling or choosing a post hoc temporal shift.
4. If reporting a locked model comparison, apply the same calendar and peak summary to each preselected model's weekly predictive mean PCR positivity. Show its difference from the observed PCR and hospitalization summaries separately. Keep RSV-NET outside fitting, model selection and observation-scale calibration.

This comparison describes when different surveillance streams peak within one published winter. A difference can arise from age structure, clinical severity, testing and diagnosis, or where and when cases are observed. An admission-to-PCR peak difference carries no identifiable infection-to-admission interval from these sources. Anderson and colleagues examined regional windowed correlations and lags across multiple surveillance periods. Here the fixed dates and selected site labels give a paired check for this pilot's retrospective evaluation. [CDC interpretation of RSV-NET rates](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [Anderson and colleagues](https://doi.org/10.1111/irv.70284)

The federal adult burden study’s testing frequencies apply to sampled acute respiratory illness admissions across the participating sites and season. Its adjustment multipliers vary by age and season. A constant positive factor preserves each weekly series’ peak dates. Assessing time-varying ascertainment would require site-week eligible admissions and tests by age and assay. Use the published observed rates for this comparison. [2018–19 testing and export audit](../../Reports/2026-12-10_will_rsvnet_testing_ascertainment.md)

## Run the prescribed comparison after the freeze

Record the locked protocol and, for a model comparison, the prediction and model refs. Use the RSV-NET rate export with the original `season,date,date_type,age_category,race,sex,state,data_type,estimate_type,rate_type,estimate` columns. Retain the source extraction time, catalogue `rowsUpdatedAt` time and SHA-256. The tool verifies the staged rate digest and the repository's historical NREVSS digest, applies the source qualifiers above, and returns the 12 site–age pairs with the exact peak dates, edge indicators, pair-specific issues and PCR flag dates. It uses decimal admission values and exact integer PCR ratios. The output reports the earliest signed difference and the range over tied peaks. [Implementation and fixture validation](../../Reports/2026-12-08_will_rsvnet_common_winter_scorer.md)

```sh
python3 -B scripts/compare_rsvnet_common_winter.py "$RSVNET_RATES" "$NREVSS_ORIGINAL" \
    --rsvnet-sha256 "$RSVNET_SHA256" --rsvnet-extracted-at "$RSVNET_EXTRACTED_AT" \
    --rsvnet-updated-at "$RSVNET_UPDATED_AT" --protocol-ref "$PROTOCOL_REF" \
    > results/rsvnet-common-winter.json
```

The primary adult results are marked `primary_age`. Each pair receives `available`, `boundary_limited`, `flat_series`, or `unavailable`. Keep pairs with issues in the output with their dates and review the reported source stratum. The optional partial 2019–20 trace and any locked prediction comparison use the protocol above as separate checks.

## Catchment evidence

- **Connecticut.** Yale's RSV-NET team identifies southern Connecticut as the area it monitors. Connecticut's statewide hospitalization and death reporting started in October 2023. The contemporary guidance describes three planning regions for enhanced surveillance. The federal 2018–19 county and age roster remains open. [Yale RSV-NET](https://ysph.yale.edu/emerging-infections-program/projects/resp-net/rsv-net/) · [State reporting start](https://portal.ct.gov/dph/epidemiology-and-emerging-infections/ctepi/volumes/43/vol-43-no-7/october-2023-supplemental-issue-page-1) · [State enhanced surveillance](https://portal.ct.gov/dph/epidemiology-and-emerging-infections/ridrm-rvd)
- **Michigan.** MDHHS dates the state's RSV-NET start to 2018 and lists Clinton, Eaton, Genesee, Ingham and Washtenaw as its RESP-NET catchment in a 2024 presentation. A contemporaneous 2018–19 report lists the same five counties for influenza hospitalizations. Later guidance includes Livingston. The 2018–19 federal RSV-NET county membership by age group still needs confirmation. [MDHHS 2024 presentation](https://www.michigan.gov/mdhhs/-/media/Project/Websites/mdhhs/CD-Conference/2024/Respiratory-Virus-Hospitalization-Surveillance-Network-RESPNET-in-Michigan.pdf#page=10) · [2018–19 influenza notice](https://www.michigan.gov/flu/-/media/Project/Websites/mdhhs/Folder3/Folder79/Folder2/Folder179/Folder1/Folder279/MIFF_6719.pdf?hash=AE0B2501737DF6D50C96A65F4FA983A5&rev=a377a68a6dc9403eba8338102816ad17#page=4) · [Later MDHHS guidance](https://www.michigan.gov/mdhhs/-/media/Project/Websites/mdhhs/Folder1/CD_Info/A-Z/Influenza_Guidance_for_Healthcare_Providers.pdf?hash=BAC3366C438C7A544BE447ED947C21E6&rev=b0228574860848828daacc01b2fcbb73)
- **Minnesota.** A 2018 state-authored adult study places the 2016–17 and 2017–18 Emerging Infections Program work in the Twin Cities metro and records changes in hospital respiratory panel availability. A separate federal RSV-NET study includes Minnesota adult surveillance during 2016–17. The seven-county state program and published pediatric comparisons support this metro footprint. A federal county roster tied to each season and age denominator remains to verify. [Minnesota adult methods](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) · [Federal adult study methods](https://doi.org/10.1371/journal.pone.0264890) · [Minnesota catchment audit](https://github.com/will-s-hart/rsv-seasonality/pull/89)

Will can ask the provider for historic county or county-equivalent GEOIDs and effective dates by site, season and age group, the age-eligible denominator vintage, and first and last contributing dates for weekly edges. Use the federal site labels in the descriptive output while that evidence is pending. County-level attribution and matched local weather summaries depend on the verified historical roster. [CDC dataset contact and metadata](https://data.cdc.gov/api/views/29hc-w46k)

The historical footprint comparison reconciles the contemporaneous local influenza networks in Connecticut and Michigan, the Minnesota pediatric RSV catchment, and the March 2020 COVID-NET roster. The corresponding July 2019 resident shares are 6.85% of Region 1 for the Connecticut counties and 2.39% and 5.94% of Region 5 for the Michigan and Minnesota counties. These shares describe the local footprints while the county membership and age-eligible denominators of the federal RSV-NET export remain open. [Historical catchment evidence and Census replay](rsvnet-historical-catchment.md)

## Reproduce the outcome-blind date check

CDC lists dataset `29hc-w46k` as US Government Works and reported a row update of 3 December 2026 at 18:44:08 UTC. Two 6 December 2026 downloads of the projection below matched at 42,602 bytes, SHA-256 `b8223d40467c62c19c11050300fb7a7f89717c8b9cb451c842e31d86ce17d0c3`. The query returns count fields and weekly keys only. The grouped counts confirm one row and one populated estimate field for every key. The 806 rows match the corresponding subset of the wider coverage audit. The separate calendar calculation uses the region, week labels and positive reported-test denominators in the pinned historical NREVSS file. [CDC catalogue](https://data.cdc.gov/api/views/29hc-w46k) · [NREVSS pin](../../scripts/surveillance_sources.sha256) · [Wider coverage query](https://github.com/will-s-hart/rsv-seasonality/blob/645cd12281c75c61de7c0339a08477c97d43d817/notes/rsvnet-timing-support.md#reproduce-the-coverage-check)

```sh
mkdir -p data/raw/rsvnet
rsvnet_filter="season in('2016-17','2017-18','2018-19','2019-20') AND state in('CT','MI','MN') AND date_type='Week Ending Date' AND data_type='Weekly Rate' AND estimate_type='Rate per 100,000' AND rate_type='Observed' AND race='All' AND sex='All' AND age_category in('≥18 years (Adults)','0-17 years (Children)','0-4 years','All')"
curl --fail --silent --show-error --location --get \
    --data-urlencode '$select=season,date,state,age_category,count(*) as records,count(estimate) as non_null_estimates' \
    --data-urlencode "\$where=$rsvnet_filter" \
    --data-urlencode '$group=season,date,state,age_category' \
    --data-urlencode '$order=season,date,state,age_category' \
    --data-urlencode '$limit=1000' \
    'https://data.cdc.gov/resource/29hc-w46k.csv' -o data/raw/rsvnet/pilot-keys.csv
sha256sum data/raw/rsvnet/pilot-keys.csv
```
