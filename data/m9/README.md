# Analysis inputs for Japan and the US

M9 prepares 47 prefectures and 10 HHS regions for the case series in part A and the renewal-model analyses in parts B–E. This is the version 1 format for the prepared bundle under `data/processed/m9/`. The two geography tables in this directory are copied into the bundle. All other files below are produced by staging.

Write comma-separated UTF-8 files with the listed headers and one row per key. Sort by key, with HHS regions in numeric order. IDs, source codes and native week labels are text. Dates are ISO `YYYY-MM-DD`. Use decimal numbers without digit grouping and empty fields for missing values. A measured zero is `0`. Keep the expected keys when data are missing so the reader can locate gaps by date.

## Geography

| File | Header in order | Primary key |
| --- | --- | --- |
| [`locations.csv`](locations.csv) | `location_id,country_code,location_name,source_region_id,source_calendar` | `location_id` |
| [`hhs_members.csv`](hhs_members.csv) | `location_id,state_id,state_name` | `location_id,state_id` |

One model location is a prefecture (`JP-01` to `JP-47`, with the two-digit NESID prefecture code) or an HHS region (`hhs1` to `hhs10`, with CDC region codes `1` to `10`). The geography tables list places sought even when their inputs cannot be prepared. Each of the 50 states and the District of Columbia belongs to one region. Members use `US-` plus the two-digit Census state or district FIPS code, the same IDs used in the population tables. DC (`US-11`) is in Region 3 and the project's state/DC population and birth sources cover it. [Population sources](../demographic-sources.toml) · [Birth sources](../natality-sources.toml) · [Ten-region HHS listing](https://www.hhs.gov/ohrp/education-and-outreach/educational-collaboration-with-ohrp/ohrp-educational-events-by-hhs-region/index.html)

The US climate and demography footprint follows this membership. Region 2 has New Jersey and New York. Region 9 has Arizona, California, Hawaii and Nevada. The historical NREVSS positives and PCR tests are published at the full reporting-region level. For Regions 2 and 9 the published counts can include reports from places outside the modeled footprint. State or territory contributions are unavailable in the export, so retain the counts and tests as published and carry this mismatch into interpretation. [Location decision](../../notes/decisions.md#locations-28-december-2026) · [Historical NREVSS data](../../notes/data-sources.md#us-historical-nrevss--recommended-winter-comparator)

## Weekly surveillance

`weekly.csv` has key `location_id,week_start` and header

```csv
location_id,week_start,week_end,source_week_year,source_week_code,count,denominator,source_outlier,coverage,split
```

Start and end are inclusive local dates. There is one observation stream per location. Japan uses NESID Monday–Sunday diagnosis weeks (`japan_diagnosis`), with RSV notifications from Table 8-1 and weekly paediatric sentinel sites from Table 14-1. The count and the denominator are integers. The denominator supplies the reporting exposure in the negative-binomial model. The US uses CDC Sunday–Saturday MMWR weeks (`cdc_mmwr`) with RSV PCR positives and total PCR tests from historical NREVSS `52kb-ccu2` for the same week. The count and the denominator are integers with `0 <= count <= denominator` and the denominator is the number of trials. Store the original week code as text, including the Japanese sheet label or four-character US `YYWW`. Use the four-digit week year in `source_week_year`.

The full calendar has 261 native week rows per location, even if a count or denominator is unavailable. The prepared files use source week years 2013–2017. Each location's opening week starts in December 2012.

| Calendar | First row starts | Last row ends | `train` | `tune` | Blank `split` |
| --- | --- | --- | ---: | ---: | ---: |
| Japan diagnosis | 2012-12-31 | 2017-12-31 | 207 | 52 | 2 |
| US MMWR | 2012-12-30 | 2017-12-30 | 208 | 52 | 1 |

Assign `train` when the entire week lies in calendar years 2013–2016 and `tune` when it lies in 2017. Leave `split` empty for weeks that cross a cutoff. Preserve the dates and propagate the model through them outside the likelihood. These split labels support the preliminary validation design. The final model description will set cross-validation within the 2013–2017 analysis period. The input bundle ends with the weeks listed above. Use date-bounded CDC input and the 2013–2017 NESID workbooks for staging. [Native-week assignment](../../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [Use of 2018–2019 outcomes](../../notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026)

Set `coverage` to `present` if both numbers are published, `absent` if the source has no row, `suppressed` if either is suppressed, and `incomplete` if the source row has another gap. Leave unavailable numbers empty and retain any published number in the other field. A week can contribute to the preliminary likelihood if its split is set, the count is available and the denominator is positive. Preserve the CDC `source_outlier` value as `0` or `1` when supplied. Leave it empty in Japan and when unavailable. An outlier flag or a zero outcome with positive exposure does not remove an otherwise eligible week under the working defaults. [Observation and screening defaults](../../notes/decisions.md#provisional-defaults-before-the-freeze)

Stage the weekly table from the six-column historical CDC PCR export filtered to
MMWR codes `1301`–`1752` and the finalized NESID workbooks already available locally.

```sh
python3 -B python/stage_m9_weekly.py \
  --cdc-pcr "$CDC_PCR_2013_2017" --nesid-dir "$NESID_DIR" \
  --output data/processed/m9/weekly.csv
```

Install [the staging dependencies](../../python/requirements-demography.txt) to read
the NESID workbooks. The command reads Tables 8-1 and 14-1 from `2013-8-1.xls`
and `2013-14-1.xls`, then the corresponding `.xlsx` files through 2017.
Omit `--nesid-dir` to stage the supplied CDC data with empty Japanese
observations. When one Japan workbook is missing, each row keeps the available
number and week label from the other workbook. When both are missing, the week
label is blank and the native dates identify the row.

When the Japanese workbooks are unavailable, supply the saved pilot
training and tuning files with one `--nesid-pilot-export` argument per
file. This fills the eligible final NESID observations in Hokkaido and
Okinawa. Dates outside 2013–2017 are rejected. Any supplied annual
workbook takes precedence for its year. Weeks outside the saved exports,
including boundary weeks, retain their missing values.

## Daily weather

`weather_daily.csv` has key `weather_id,date` and header

```csv
weather_id,date,temperature_c,specific_humidity_g_kg,precipitation_mm
```

Use a prefecture's `location_id` or a US member's `state_id` as `weather_id`. Store one row per date from the calendar's first week start through 2017-12-31 for all 47 prefectures and 51 US members. There is one additional US day after the last complete US week. The modeled region gets weather through its members.

Use the pilot's final hourly ERA5 snapshot, including 2 m temperature, 2 m dewpoint, surface pressure and precipitation. Compute specific humidity from dewpoint and pressure for each hour and cell before averaging. Temperature and specific humidity are local-day means in degrees Celsius and grams per kilogram. Precipitation is the local-day total in millimetres. ERA5 precipitation values accumulate over the hour ending at their timestamp, so include values ending after the opening midnight and at or before the closing midnight. [ERA5 and precipitation conventions](../../notes/data-sources.md#hourly-precipitation-at-reporting-week-boundaries)

Use one gridded population dataset and one set of boundaries across both countries to allocate residents within each prefecture or state. For each cell and civil-clock stratum, aggregate its own local day, including the proper 23 or 25 UTC hours around a clock change. Then take the resident-weighted mean of those contributions within each prefecture or state for the same local date. Use `Asia/Tokyo` for Japan and the applicable local clocks for US grid contributions, including in states with more than one clock. Join weather and demography on the local date, then join model days to surveillance by the inclusive native week bounds. If a field lacks required contributing hours or cells for a day, leave that field empty. Preserve measured zero rainfall. Record the spatial weights, boundaries, civil-clock definitions and ERA5 pin in the provenance. [M9 staging plan](../../notes/analysis-plan.md#m9-data-for-57-locations)

## Daily demography and US member populations

| File | Header in order | Primary key |
| --- | --- | --- |
| `demography_daily.csv` | `location_id,date,population,births` | `location_id,date` |
| `state_population_daily.csv` | `state_id,date,population` | `state_id,date` |

Use the same dates as weather plus 2018-01-01, the terminal population needed to step through the final model day. `population` is the resident count at the start of the day, in persons, and is strictly positive where available. `births` is the number of births allocated to that day and can be fractional. Leave terminal births empty. Use total resident population and monthly residence births from the documented national sources. Interpolate the published population between October 1 (Japan) or July 1 (US) annual anchors and spread monthly births uniformly across the actual days in each month. The existing demography convention holds the first anchor flat and uses the same calendar month in the nearest available year when opening inputs are unavailable. Record any boundary treatment in the manifest. Later demographic anchors may supply interpolated population near the end of 2017. [Daily demography method](../../notes/modelling-methodology.md#daily-renewal-implementation) · [Population sources](../demographic-sources.toml) · [Birth sources](../natality-sources.toml)

Store each US state's or DC's population separately using the documented Census State Characteristics Intercensal Estimates for all residents (`population_total` in the source adapter). The committed pilot subset provides real July 1 anchors for Regions 1 and 5. For example, Connecticut (`US-09`) had 3,610,238 residents on 2013-07-01. At staging, apply the same source definition to the full state/DC panel and sum the member populations and daily births to obtain regional demography. Where a required member value is missing, leave the corresponding regional sum empty. The gridded resident counts used within each prefecture or state for weather aggregation and the official daily population estimates used between states have separate roles. [Committed pilot anchors](../pilots/demography/us-population.csv) · [Population adapter](../../scripts/build_daily_demography.jl)

## Reading the bundle for fitting

From the repository root, load the prepared bundle with Julia:

```julia
include("scripts/read_m9_bundle.jl")
using .M9FittingInputs

bundle = read_m9_bundle(ENV["M9_BUNDLE"])
locations = available_locations(bundle)
for location in locations
    demography = renewal_demography(location)
    for week in location.weeks
        week.split === :train || continue
        observation = weekly_observation(location, week)
        ismissing(observation) && continue
        # Use week.days to index the daily trajectory for the observation.
    end
end
```

`bundle.locations` includes every location in `locations.csv`, and
`bundle[id]` retrieves an individual location. `available_locations` uses the
staged coverage status. Pass `rainfall=true` to require complete precipitation
as well. Each location exposes its coverage row, native dates, counts,
denominators, source week labels and outlier flags. A blank split is `missing`.
Select the weeks separately for each fitting fold. `weekly_observation` returns
`missing` if the count is missing or the denominator is missing or zero.

`location.dates` indexes model days, births, weather and member population
shares. The population vectors for the location and its members have one
extra entry for the terminal day start (2018-01-01). The US date series
includes 2017-12-31 even though the last US surveillance week ends the day
before. Each Japanese location has one weather member and each US region
has its listed states or district. The reader preserves missing fields and
returns missing shares for the whole region-day if any member population is
missing.

Join each modeled US region to its members and each member to its own weather and population for the same date. Use the daily state share `P_state(date) / sum(P_member(date))` as its weight. Evaluate the chosen climate function on the state weather using the region's fitted context, where applicable. The M10 working default is the population-weighted mean of the resulting state log climate effects, which enters the regional log reproduction number alongside the regional baseline. Japan evaluates the response once per prefecture and day. If a member lacks weather used by the model or population, the region's climate response for that date is unavailable. Renormalizing over observed states would change the modeled footprint. [Proposed choice of response scale](../../notes/decisions.md#proposed)

Store variables in the physical units above. Fit the weather scales and response centre inside each fold using weather from training locations and dates only. The preliminary split uses 2013–2016 weather for scaling. Give each retained location equal total weight and give its dates equal weight. For a US location-day, distribute that day's weight across the state weather rows by the same population shares. In rainfall arms using the pilot transform, apply `log1p` to rainfall in millimetres before scaling. Use the fitted reference for all weather evaluated by that fit. [Training reference](../../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Pilot rainfall transform](../../notes/decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026)

## Geographic validation

Use `geographic_fold_inputs(bundle, fold)` with a fold from
`RSVSeasonality.geographic_folds()`. It returns `retained` fitting locations
and outcome-free `targets`. The outer scoring window includes each native
week wholly within 2013–2017. The preliminary split labels can be used within
the retained locations to choose smoothing before fitting all retained weeks.

For each model, pass these inputs to `predict_geographic_fold`. Supply a fit
function that takes only the retained locations and returns the shared model
and a dictionary of `GeographicLocalParameters` by retained location ID.
Keep the retained weather reference, selected smoothing and observation
dispersion with the shared model. The prediction function applies that
model's climate effect to each target, using the transferred local parameters.
It can call `geographic_renewal_predictions` to propagate daily infections
and obtain native-week forecast distributions. After both prediction sets
are complete, pass `geographic_observations(bundle[target.id])` and the two
predictions for the target to `score_geographic_predictions`.

Run the worked example with
`julia --startup-file=no --project=. test/geographic_validation.jl`. It uses
constructed weather and surveillance weeks with prescribed model parameters.
See the [geographic validation proposal](../../notes/decisions.md#proposed)
for the group definitions and parameter transfer rule.

## Provenance and coverage

`manifest.toml` records integer `schema_version = 1`, `data_kind` of `empirical` or `synthetic`, string keys `preparation_command` and `code_revision`, and a `[files]` table mapping every CSV filename to its SHA-256. Use a `[[sources]]` entry per source to record version, URL, download date, attribution, coverage, transformations and input checksums as in the [data conventions](../README.md).

`coverage.csv` has key `location_id` and header

```csv
location_id,weeks_present,weeks_with_exposure,temperature_missing_days,humidity_missing_days,rainfall_missing_days,population_missing_days,births_missing_days,population_2017_07_01,status,reason
```

Include all 57 locations. Over the 261 native rows, count weeks with `coverage=present` and weeks with a positive denominator, respectively. Count missing weather days when a required member field is missing for US regions, and count missing daily demography against the expected dates, including terminal population and excluding terminal births. Report the resident population at the same 2017-07-01 day start for all locations. Use `available` when temperature, humidity, population and births are complete and at least one surveillance week has an available count and positive exposure within a split. Otherwise use `unavailable` and give the reason. Leave `reason` empty for available locations. Record missing rainfall separately for use in the rainfall comparisons. Exclusions reflect missing inputs, never outbreak patterns.
