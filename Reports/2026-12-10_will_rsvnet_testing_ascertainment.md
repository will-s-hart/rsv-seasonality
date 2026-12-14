# Testing ascertainment in the 2018–19 RSV-NET timing reference

10 December 2026 · Starting GitHub main `4d856b69b3a08c794826f7118656f98f4513d8be` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A federal adult burden study estimates that **35.1–37.3%** of hospitalized adults with acute respiratory illness were tested for RSV in its four age strata in 2018–19. The estimates pool selected hospitals across the participating sites over the season. The public weekly rates divide detected, laboratory-confirmed admissions by eligible residents. They use a different denominator from the study’s testing percentages. These facts support keeping the observed 29-week curves as descriptive timing references. Testing practice by site and week remains open. [Havers et al., methods and Supplement 1, eTable 3](https://pmc.ncbi.nlm.nih.gov/articles/PMC11561688/) · [CDC rate calculation](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html#cdc_survey_profile_how_surveys_are_conducted-why-rsv-net-data-are-important) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## What the burden study measures

The supplement’s sampling methods describe a convenience sample of hospitals within each site. The study used discharge-code audits to select eligible acute respiratory illness admissions and sampled charts by month and broad age group. The adult study case definition uses molecular or rapid-antigen laboratory confirmation during admission or in the preceding 14 days. CDC’s dashboard describes a positive result in that window and lists additional laboratory test types in its current case definition. The paper’s 58-county figure explicitly describes 2022–23. CDC’s separate pediatric paper describes 65 counties or county equivalents in 2018–19. The historical roster for each public site and age series still requires provider confirmation. [Adult article Methods and Supplement 1, eMethods](https://pmc.ncbi.nlm.nih.gov/articles/PMC11561688/) · [CDC pediatric study](https://www.cdc.gov/mmwr/volumes/74/wr/mm7416a1.htm)

| Age in 2018–19 | Estimated testing frequency | Estimated probability of detection | Study multiplier (95% CI) |
| --- | ---: | ---: | ---: |
| 18–49 | 37.1% | 24.5% | 4.1 (3.2–5.7) |
| 50–64 | 37.3% | 24.7% | 4.1 (3.1–5.8) |
| 65–74 | 36.5% | 24.1% | 4.2 (3.2–6.1) |
| ≥75 | 35.1% | 23.2% | 4.3 (3.3–6.3) |

The visible all-adult fields in eTable 3 are identical for 2017–18 and 2018–19, including 36.2% tested, a 4.2 multiplier (95% CI 3.2–5.9), and an adjusted rate of 52.9 (40.4–76.8) per 100,000. The article abstract and Results both give **76.2 (55.2–122.7)** per 100,000 for 2017–18. The article’s Table 2 also gives separate national hospitalization estimates of 193,000 for 2017–18 and 135,000 for 2018–19. Treat the repeated all-adult supplement entries as unresolved. The age-specific rows above are separately printed, and supply context at their published scale. [Article abstract, Results and Table 2](https://pmc.ncbi.nlm.nih.gov/articles/PMC11561688/) · [Supplement 1 archive](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11561688/supplementaryFiles)

## What the two releases expose

Grouped metadata and catalogue fields identify rates per 100,000 and clinical percentages. The 2018–19 records at the three pilot sites all carry observed rates. The age-adjusted rate rows are at network level and separate five race or ethnicity strata. The public schema provides a point-estimate field. Underlying raw admission counts, eligible resident populations and eligible acute respiratory illness admissions tested are unavailable in these two extracts. [Dedicated CDC catalogue](https://data.cdc.gov/api/views/29hc-w46k) · [Combined CDC catalogue](https://data.cdc.gov/api/views/kvib-3txy)

| 2018–19 scope | Dedicated RSV-NET | Combined RESP-NET, RSV-NET records |
| --- | ---: | ---: |
| All records | 41,307 | 2,703 |
| Observed weekly, cumulative, and monthly rate records at CT, MI, MN | 4,092 / 4,092 / 1,056 | 93 / 93 / 0 |
| Network-wide age-adjusted weekly, cumulative, and monthly rate records | 155 / 155 / 40 | 155 / 155 / 0 |
| Demographic or clinical percentage records labeled CT, MI, MN | 0 | 0 |

Applying one positive seasonal multiplier to a single weekly series would preserve its peak dates and tied maxima. To learn whether observed peaks are affected by varying test coverage, Will can request de-identified weekly aggregates of eligible respiratory admissions, RSV tests and detected RSV-associated admissions by site, age group and assay in the 29-week window. Ask which participating hospitals and chart-sampling weights the federal estimates represent, and which eTable 3 all-adult estimates apply to each season. Use the already specified observed series and week rule for the frozen timing comparison. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## Verification and replay

Retrieved 10 December 2026. Poppler `pdftotext` and PyMuPDF independently recover the four age-specific rows and the repeated visible fields on PDF page 5. The PDF member matches the earlier project pin. The publisher article returned HTTP 403 through the scheduled runner, and Europe PMC supplied complete article XML and the publisher’s supplement. Two CDC methods HTML downloads matched. Two requests for each ordered CDC stratum projection matched byte for byte. Aggregating the stratum projections by data, estimate and rate type matched independently requested CDC groups by those fields and date type. A separate SQLite aggregation matched the pilot-site and network counts. The 223 Python fixtures and Git whitespace check passed. The source requests returned grouped keys, row counts and counts of populated estimate fields for the public CSV exports. The frozen comparison retains the weekly estimates for evaluation. CDC labels the data releases US Government Works.

| Capture | SHA-256 |
| --- | --- |
| [Adult study full text XML](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11561688/fullTextXML) | `880c78f1a59856bb8400a39735f2db8eabc3ef87a432c56e2f10f4c31a34ec38` |
| [Publisher `jamanetwopen-e2444756-s001.pdf` member](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11561688/supplementaryFiles) | `be9d940b5b5a003f696275a818475969a78d26c7dd0458d585f598d89fc86604` |
| [CDC methods HTML](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) | `d32f384f54dcb060c78fc7f261840d3003b6ebeb26ac3f1a8d2a3a337051e035` |
| Dedicated stratum projection | `1cb46212d08c97e58a70d8c2875a02b9d8644f42fd405ef61fdd6d608b987380` |
| Combined stratum projection | `9abcb62c4f4b91af33bcab83d1db36f589b52b71e691296fbf3a2a18f9ab60bf` |
| Dedicated date-type projection | `d84a8ba2f051cc5e0b92f9d5ca94005602491a7ea5c2e663c1eaae7ae3c86850` |
| Combined date-type projection | `ec3b60753ed1c9485272ff5b64c68aa4823a7d40be8adfe3046188f800f7f261` |

Select the season in the dedicated product, and also set `surveillance_network='RSV-NET'` in the combined product. The first projection includes geography, age, race, sex and type. Sum its record counts by the displayed type fields, once across all records and again for the three geography labels. Reconcile the all-record counts to the second projection by summing over date type.

```sh
mkdir -p data/raw/rsvnet
strata=state,age_category,race,sex,data_type,estimate_type,rate_type
types=data_type,date_type,estimate_type,rate_type
for id in 29hc-w46k kvib-3txy; do
    filter="season='2018-19'"
    if [ "$id" = kvib-3txy ]; then
        filter="$filter AND surveillance_network='RSV-NET'"
    fi
    curl --retry 3 --max-time 20 -fsSLG "https://data.cdc.gov/resource/$id.csv" \
        --data-urlencode "\$select=$strata,count(*) as records,count(estimate) as populated" \
        --data-urlencode "\$where=$filter" --data-urlencode "\$group=$strata" \
        --data-urlencode "\$order=$strata" --data-urlencode '$limit=20000' \
        -o "data/raw/rsvnet/$id-strata-2018-19.csv" || exit 1
    curl --retry 3 --max-time 20 -fsSLG "https://data.cdc.gov/resource/$id.csv" \
        --data-urlencode "\$select=$types,count(*) as records,count(estimate) as populated" \
        --data-urlencode "\$where=$filter" --data-urlencode "\$group=$types" \
        --data-urlencode "\$order=$types" \
        -o "data/raw/rsvnet/$id-scope-2018-19.csv" || exit 1
done
sha256sum data/raw/rsvnet/*-{strata,scope}-2018-19.csv
```
