# RSV-NET timing reference for the US pilot

CDC’s public RSV-NET export supplies a candidate winter hospitalization timing reference for selected catchments in Connecticut, Michigan and Minnesota. Only Minnesota’s adult series reaches the pilot training and tuning periods. NREVSS laboratory participation, catchment and target observation scale remain unresolved. [CDC export and field metadata](https://data.cdc.gov/api/views/29hc-w46k) · [RSV-NET methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html)

## Match to the pilot weeks

The coverage check selects observed weekly rates per 100,000, all races and both sexes, for four aggregate age groups. It matches the published Saturday labels to the pinned historical NREVSS PCR calendar. For assignment, each Saturday represents the preceding Sunday through Saturday under the project’s complete-local-interval rule. The grouped provider query returns row counts and counts of non-null estimate fields. The 3,751 selected keys each had one row and one non-null estimate field. The coverage calculation uses week labels and field presence. [Retrospective split](../modelling-methodology.md#retrospective-surveillance-cutoffs) · [NREVSS reporting calendar](surveillance-audit-2013-2019.md#us-historical-nrevss)

| RSV-NET state label | HHS comparator | RSV-NET age coverage | Train | Tune | Holdout | Crossing | Outside 2013–2019 |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Connecticut | Region 1 | All ages, adults, ages 0–17 and 0–4, each | 0 | 0 | 44 | 0 | 18 |
| Michigan | Region 5 | All ages, adults, ages 0–17 and 0–4, each | 0 | 0 | 44 | 0 | 18 |
| Minnesota | Region 5 | Adults 18 and older | 13 | 31 | 61 | 1 | 18 |
| Minnesota | Region 5 | All ages, ages 0–17 and 0–4, each | 0 | 0 | 44 | 0 | 18 |

These are the only three RSV-NET state labels in the two regions for the seasons checked. Every observed state–age series in a season has the same 31 consecutive week endings as the network reference. Minnesota adults cover 8 October 2016–6 May 2017 and 7 October 2017–5 May 2018 before the other strata start. The week ending 6 January 2018 starts on 31 December 2017 and is excluded from scoring. For 2018–19 the full published interval runs 6 October 2018–4 May 2019. The next season runs 5 October 2019–2 May 2020, with only its first 13 weeks on the 2019 panel. Keep empty periods outside the coverage window missing. [HHS regions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html)

For 2018–19 the dedicated RSV-NET release `29hc-w46k` supplies all four pilot age groups at the three sites. The combined RESP-NET release `kvib-3txy` supplies only the `Overall` weekly age label for those sites. Its 93 site-week keys align with the dedicated release’s all-age keys after mapping state names to postal codes. The two releases carry different platform row timestamps. The dedicated release also has a May 2019 monthly label for each of the 12 site–age series. A 2022 RSV-NET methods abstract describes October–April surveillance in 2018–19. Will can ask RESP-NET how it assigned the May label and which admission days contribute to the two edge weeks. Retain the dedicated release for the four-age comparison under the prespecified complete-week calendar. [Release replay and pins](../../Reports/2026-12-09_will_rsvnet_release_support.md) · [Common-winter protocol](rsvnet-common-winter-protocol.md)

Two archived CDC methods pages specify 1 October–30 April as the nominal season. The October 2022 edition documents occasional extensions. The weekly and monthly keys from 2016–17 through 2025–26 show that the month of a Saturday label cannot determine the monthly series: in 2020–21, 2021–22 and 2025–26 all 12 site–age series have a final Saturday in October and a final monthly label in September. For the 2018–19 timing reference, Will can ask for the date field used to assign each period and a site-specific daily coverage calendar for the first and last weeks and the May label. [Boundary audit and replay](../../Reports/2026-12-09_will_rsvnet_week_month_boundaries.md)

## Use in validation

RSV-NET assigns laboratory-confirmed hospitalizations to the residents of its surveillance catchments. CDC uses catchment population denominators and describes the observed rates as unadjusted for undertesting or variation in testing sensitivity and practice. The state labels group participating counties, and their coverage can change by season. NREVSS reports tests from voluntary laboratories over whole regions, with unknown patient residence and repeat tests. The public releases leave the admissions-to-tests linkage unresolved. A hospitalization peak can differ from a specimen-testing peak because of differences in delay, age and severity. [CDC case and denominator definitions](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [CDC historical catchment analysis](https://www.cdc.gov/mmwr/volumes/74/wr/mm7416a1.htm) · [Adult surveillance analysis and seasonal catchments](https://pmc.ncbi.nlm.nih.gov/articles/PMC11561688/)

Will can define a descriptive timing comparison on a common winter interval after verifying the historical county and age coverage and the hospitalization week convention. Specify a tie rule for peak weeks and flag peaks at the common interval boundary. Comparisons using pediatric strata or Connecticut and Michigan occur entirely in held years, so freeze the comparison and model before reading their values. The 2018–19 window supports a full within-panel season comparison, while the 2019–20 window is truncated at the end of the joint panel. The blind NREVSS observation scale and stable-contributor question remain open.

## Reproduce the coverage check

The CDC catalogue identifies the dataset as US Government Works and reported a dataset-level row update of 3 December 2026 at 18:44:08 UTC. On 6 December 2026 the following projection returned 201,167 bytes with SHA-256 `3f2655bcc7e2b3ef50490b5f525af57390c793ef18ca556e9aaccc8dc0f573fe`. Keep the projection and generated results in ignored data directories. CDC may update the live release. [CDC metadata](https://data.cdc.gov/api/views/29hc-w46k) · [NREVSS source pin](../../scripts/surveillance_sources.sha256)

```sh
mkdir -p data/raw/rsvnet
rsvnet_filter="season in('2016-17','2017-18','2018-19','2019-20') AND date_type='Week Ending Date' AND data_type='Weekly Rate' AND estimate_type='Rate per 100,000' AND rate_type='Observed' AND race='All' AND sex='All' AND age_category in('≥18 years (Adults)','0-17 years (Children)','0-4 years','All')"
curl --fail --silent --show-error --location --get \
    --data-urlencode '$select=season,date,state,age_category,count(*) as records,count(estimate) as non_null_estimates' \
    --data-urlencode "\$where=$rsvnet_filter" \
    --data-urlencode '$group=season,date,state,age_category' \
    --data-urlencode '$order=season,date,state,age_category' \
    --data-urlencode '$limit=5000' \
    'https://data.cdc.gov/resource/29hc-w46k.csv' -o data/raw/rsvnet/coverage.csv
sha256sum data/raw/rsvnet/coverage.csv
python -B scripts/check_rsvnet_timing_support.py data/raw/rsvnet/coverage.csv \
    data/raw/surveillance-audit/nrevss.csv
```
