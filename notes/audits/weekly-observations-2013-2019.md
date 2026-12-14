# Weekly RSV observations for Japan and the US, 2013–2019

The export covers 47 Japan NESID prefectures and 10 US NREVSS HHS regions for source week years 2013–2019. Each Japan row is a prefecture and diagnosis week. Each US row is an HHS region, reporting week and diagnostic method. National and annual NESID rows serve as audit controls. [Source audit and download instructions](surveillance-audit-2013-2019.md).

## Generate the CSV

From the repository root, download the 29 official audit inputs to `data/raw/surveillance-audit/`. Use Python 3.9 or later with the audit's `xlrd` and `openpyxl` workbook readers. [Official download commands](surveillance-audit-2013-2019.md#reproduce-the-tabulations).

```sh
mkdir -p data/processed
python -B scripts/export_weekly_observations.py data/raw/surveillance-audit \
    --output data/processed/weekly_observations.csv
```

With `--output`, the command replaces the destination atomically after generation and a successful close. If generation fails, any previous CSV stays in place. The destination must be separate from the audit inputs, and an existing destination must be a regular file. Its read, write and execute permission bits are preserved, and a new output starts with owner-only access. Omit `--output` to write the same CSV to stdout for a pipeline. Shell redirection with `>` truncates its destination before the exporter runs.

The command validates all inputs against the audit SHA-256 manifest and parses the weekly records before writing the CSV. It writes UTF-8 with LF line endings, a single header and empty fields for null values. Row order is Japan by diagnosis week then prefecture code, followed by US PCR then antigen, each by numeric HHS region then reporting week. Keep the output under the Git-ignored `data/processed/` directory. [Audit SHA-256 manifest](../../scripts/surveillance_sources.sha256).

```sh
python -B -m unittest discover -s scripts -p 'test_*.py'
python -B scripts/check_surveillance_sources.py data/raw/surveillance-audit
```

## Stage the retrospective observation panel

Use the same pinned sources to stage all 47 candidate Japan prefectures and the selected historical NREVSS PCR regions. The first US comparison uses HHS Regions 1 and 5. Keep the full export available for separate antigen and wider geography analyses. [Retrospective split agreement](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7345166618) · [US geography agreement](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792).

```sh
python -B scripts/export_weekly_observations.py data/raw/surveillance-audit \
    --panel-us-pcr-regions 1 5 \
    --output data/processed/weekly_observation_panel.csv
```

The panel retains all [source columns](#columns) and appends four assignment columns. `strict_period` uses complete local weeks within the inclusive dates 2013-01-01–2016-12-31, 2017-01-01–2017-12-31 and 2018-01-01–2019-12-31. `label_period` assigns the source week year to `train`, `tune` or `holdout` for the sensitivity analysis. `strict_status` records `assigned`, `crosses_cutoff` or `outside_window`. `crossed_cutoffs` lists the crossed boundaries and is empty for assigned rows. Unassigned observations have an empty `strict_period` and remain in the table with their original dates and values. Simulate daily states continuously through the unassigned weeks. The panel uses raw weekly counts and retrospective vintages. For derived observations, check the full contributor interval with the [cutoff diagnostic](#check-candidate-calendar-cutoffs).

| Stream | Locations | Grid rows | Train | Tune | Holdout | Unassigned | Denominator range | Zero outcomes | Native flags |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: |
| Japan NESID | 47 | 17,155 | 9,729 | 2,444 | 4,888 | 94 | 11–264 designated sites | 839 | — |
| HHS Region 1 PCR | 1 | 365 | 208 | 52 | 103 | 2 | 1–2,032 reported tests | 71 | 2 |
| HHS Region 5 PCR | 1 | 365 | 208 | 52 | 103 | 2 | 286–9,962 reported tests | 5 | 2 |

Every staged row is source-present with a positive denominator. The export retains the four native PCR flags and all 36 Region 1 weeks with fewer than 100 reported tests, all in training. Japanese zeros are zero notifications at a positive designated-site count. US zeros are zero detections at a positive reported test count. Any additional screen is an observation-design choice. The geographic folds, joined weather and demographics, reporting eligibility and historical release-time availability still require separate evidence or decisions. [Source coverage](#coverage-in-the-pinned-inputs) · [Reporting QA](weekly-reporting-qa-2013-2019.md).

## Columns

The row key is `source_id`, `region_id`, `source_week_year`, `source_week_code` and, for the US, `method`. Read IDs and week codes as strings to preserve their formatting.

| Column | Meaning |
| --- | --- |
| `source_id` | `NESID` or `NREVSS:52kb-ccu2` |
| `source_version` | `final_annual_YYYY` for the NESID workbooks or `historical_public_use_2022` for the NREVSS file |
| `source_vintage` | CDC catalogue data update date, `2022-10-21`. The exact snapshot dates of the NESID workbooks are unknown, so their fields are empty. |
| `source_calendar` | `japan_diagnosis` or `cdc_mmwr` |
| `source_week_year` | Year in the source calendar |
| `source_week_code` | NESID case workbook sheet name, e.g. `５３週`, or the four-character NREVSS `repweekcode`, e.g. `1453`. Absent antigen rows use the verified NREVSS code for the same HHS reporting week. |
| `week_start`, `week_end` | Inclusive calendar dates, `YYYY-MM-DD` |
| `region_id`, `region_label` | Japan e-Stat prefecture code `01`–`47` with the bilingual NESID label, or CDC `hhs_region` code `1`–`10` mapped to `HHS Region N` |
| `observation_type`, `method` | `rsv_case_notifications` with an empty method field for NESID, or `rsv_test_detections` with the native NREVSS `PCR` or `Antigen` method |
| `count` | NESID table 8-1 case notifications, both sexes combined, or NREVSS `rsvpos` |
| `denominator_kind`, `denominator` | `paediatric_sentinel_sites` from NESID table 14-1, sheet `小児科定点`, or `reported_tests` from NREVSS `rsvtest`. Values are integers where present. |
| `coverage` | `present` when the source has the weekly observation, including zero-test rows, and `absent` for missing antigen rows on the grid |
| `source_outlier` | Native CDC `outlier` value, `1` for a flagged observation and `0` for an unflagged observation. Empty for NESID and absent antigen rows. |
| `positivity` | NREVSS detections divided by reported tests as a fraction from 0 to 1. Defined for positive test totals, including when detections equal zero. Empty for NESID, zero-test rows and absent rows. |

The NESID denominator is the weekly number of sentinel clinics and hospitals in the paediatric reporting category for that prefecture. It describes the size of the paediatric sentinel network that week. RSV tests and the number of sites that tested for or reported RSV that week are unavailable in these tables. The NREVSS denominator counts reported tests in the specified method and region. Weekly lab participation is unavailable in the export. [JIHS final table archive](https://id-info.jihs.go.jp/surveillance/idwr/annual/2024/archive/index.html), [e-Stat prefecture codes](https://www.e-stat.go.jp/municipalities/cities/areacode), [HHS regional definitions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html), [CDC field definitions](https://data.cdc.gov/api/views/52kb-ccu2).

CDC's flag identifies extreme weekly counts of tests or detections under its three-standard-deviation rule within method, HHS region and surveillance year. Coverage records row presence independently of that flag. An absent row has empty count, denominator, flag and positivity fields. A present zero-test row retains the source's numeric zeros for detections and tests and its original flag. [CDC field definitions](https://data.cdc.gov/api/views/52kb-ccu2).

## Coverage in the pinned inputs

| Stream | Grid rows | Source-present rows | Absent rows | Zero-test rows | Flagged rows |
| --- | ---: | ---: | ---: | ---: | ---: |
| NESID | 17,155 | 17,155 | 0 | — | — |
| NREVSS PCR | 3,650 | 3,650 | 0 | 0 | 11 |
| NREVSS antigen | 3,650 | 3,569 | 81 | 8 | 33 |
| Total | 24,455 | 24,374 | 81 | 8 | 44 |

All NESID observations have a numeric case count and a positive sentinel count. The antigen gaps comprise three weeks in HHS Region 2 and 78 weeks in Region 8. Four zero-test rows occur in each of Regions 2 and 7. [Audit coverage and dates](surveillance-audit-2013-2019.md#us-historical-nrevss).

For a table by source, method, region and source week year, use the [coverage summary command and provisional reporting QA](weekly-reporting-qa-2013-2019.md).

## Week boundaries and release timing

Japan diagnosis weeks run Monday through Sunday. They use the ISO week convention in this window. US MMWR reporting weeks run Sunday through Saturday, with week 1 containing the first Wednesday of the year. Dates belong to their respective source calendars. [JIHS 2014–2018 calendar](https://id-info.jihs.go.jp/surveillance/idwr/annual/2022/archive/14-18calendar.gif), [CDC MMWR week rules](https://ndc.services.cdc.gov/wp-content/uploads/2021/02/MMWR_Week_overview.pdf), [CDC 2014–2015 calendar](https://ndc.services.cdc.gov/wp-content/uploads/2021/02/W2014-15.pdf), [CDC 2018–2019 calendar](https://ndc.services.cdc.gov/wp-content/uploads/2021/02/W2018-19.pdf).

| Source-labelled week | Inclusive start | Inclusive end |
| --- | --- | --- |
| Japan 2015 W53 (`５３週`) | 2015-12-28 | 2016-01-03 |
| US 2014 W53 (`1453`) | 2014-12-28 | 2015-01-03 |
| Japan 2017 W52 (`５２週`) | 2017-12-25 | 2017-12-31 |
| US 2018 W01 (`1801`) | 2017-12-31 | 2018-01-06 |

The fixtures check that Japan 2017 W52 and US 2018 W01 both include 31 December 2017, their only shared date. The export supports retrospective evaluation only. Establishing what data were available at a given week end requires historical release records. Japan's archived preliminary postings and annual compilation cutoffs document separate events. CDC provides catalogue timestamps for its historical public-use dataset. [Japan release provenance](surveillance-audit-2013-2019.md#japan-release-provenance), [US release provenance](surveillance-audit-2013-2019.md#us-release-provenance).

### Date support of the separate CDC averaged series

The CDC `3cxc-4k8q` product starts on 11 April 2020, after the primary analysis window. We compared its 27 November 2026 regional posting with same-week rows from the `rgnm-fkqb` dashboard dated the same day. The averaged posting contains 3,460 rows across ten regions and 346 weeks. Comparisons use the same region, the Saturday label and the surrounding weekly rows. A window is complete for a field if every required weekly value is numeric. Asterisks are left as missing. [Averaged series field definitions](https://data.cdc.gov/api/views/3cxc-4k8q) · [Same-week dashboard field definitions](https://data.cdc.gov/api/views/rgnm-fkqb).

| Regional field | Weekly contributor labels relative to Saturday `t` | Agreement on complete windows |
| --- | --- | --- |
| `pcr_percent_positive` | Previous, current and following week | 3,450 / 3,450 within 0.055 percentage points of the mean of the displayed weekly percentages |
| `pcr_tests` | Previous, current and following week | 2,787 / 2,787 within 0.05 tests of the mean |
| `pcr_detections` | Two weeks before through two weeks after `t` | 2,650 / 2,650 exactly match the mean |

The detection metadata describes the current and four preceding weeks. Among the 2,561 windows with numeric counts for both definitions, the centered mean matched 2,561 and the documented trailing mean matched 22. Restricting this comparison to April–June 2020 gave 13 centered matches and three trailing matches on 13 common windows. At the latest two Saturdays, 14 and 21 November 2026, the detections match four- and three-week means after clipping at the last published week in all ten regions. The latest Saturday's positivity and tests likewise match two-week means. These checks establish the behavior of the checked posting. Provider confirmation of the intended detection window and behavior across versions remains open.

For complete interior weeks in this posting, the inclusive contributor intervals run from `t − 13 days` through `t + 7 days` for positivity and tests, and `t − 20 days` through `t + 14 days` for detections. In a cutoff diagnostic use the full field-specific contributor intervals and retain the published vintage. The label and a value at the newest edge leave the completeness of the underlying window unverified in other releases. [Cutoff diagnostic](#check-candidate-calendar-cutoffs).

An archive query for 11 April–27 June 2020 returned 3,168 rows, with 24 distinct full posting timestamps per national or regional week and 22 distinct publication dates from July through November 2026. Two dates each contain two postings for the same region-week key. The five checked columns (`pcr_percent_positive`, `pcr_tests`, `pcr_detections`, `percent_pos_2_week`, `percent_pos_4_week`) were constant across those postings for every key. Use the full `posted` timestamp to identify releases. These retained 2026 postings establish no availability date for the original 2020 observations. [Averaged series posting metadata](https://data.cdc.gov/api/views/3cxc-4k8q).

To repeat the paired comparison, retrieve the following snapshots in an ignored data directory. Both requests returned these SHA-256 digests on 2 December 2026. The dashboard stores the publication date at midnight. The averaged series has separate full timestamps for national and regional records.

```sh
curl -fsS --get 'https://data.cdc.gov/resource/3cxc-4k8q.csv' \
  --data-urlencode '$select=mmwrweek_end,level,pcr_percent_positive,pcr_tests,pcr_detections,posted' \
  --data-urlencode "\$where=posted='2026-11-27T10:06:27.000' AND level like 'Region %'" \
  --data-urlencode '$order=mmwrweek_end,level' --data-urlencode '$limit=10000' -o centered.csv
curl -fsS --get 'https://data.cdc.gov/resource/rgnm-fkqb.csv' \
  --data-urlencode '$select=mmwrweek_end,level,percent_pos,tests,detections,posted' \
  --data-urlencode "\$where=posted='2026-11-27T00:00:00.000' AND level like 'Region %' AND pathogen='RSV'" \
  --data-urlencode '$order=mmwrweek_end,level' --data-urlencode '$limit=10000' -o raw.csv
sha256sum centered.csv raw.csv
```

The digests are `1777b0cc840ae15051471f212938a8f184f58a32e4af8ac27ed16089a0a074ea` and `ece2207e07f6da44219b29516d47d72360dcdcf490ed73f421c61b1b701e2af7`, respectively. Compare numeric windows by arithmetic means of the matched raw fields and report agreement separately on the joint numeric support of the two detection definitions.

For the repeat-posting check, query the averaged endpoint with `mmwrweek_end` between `2020-04-11T00:00:00` and `2020-06-27T23:59:59` and order by `posted,mmwrweek_end,level`. Select `level,mmwrweek_end,posted,pcr_percent_positive,pcr_tests,pcr_detections,percent_pos_2_week,percent_pos_4_week` in that order and include all geographic levels. The response SHA-256 was `6bb79dfe492d6a2324c572a14e479320e73dd332a09de34e28ec4bb34f5f9b58`.

## Check candidate calendar cutoffs

Run the read-only diagnostic on an existing export or a CSV with the same calendar, row-key and coverage columns. This example uses the calendar dates corresponding to the provisional 2013–2016 training, 2017 tuning and 2018–2019 retrospective holdout years.

```sh
python -B scripts/check_weekly_cutoffs.py data/processed/weekly_observations.csv \
    --window-start 2013-01-01 \
    --train-through 2016-12-31 \
    --tune-through 2017-12-31 \
    --holdout-through 2019-12-31
```

The diagnostic compares `source_week_year` against those provisional label years and checks each complete inclusive observation interval against the supplied dates. Each period end belongs to that period. The following period starts the next day. An interval that ends on its period's last day can be assigned to that period. An interval that starts on that day and extends into the next period crosses the cutoff. With the dates above, Japan 2017 W52 is assigned to tune under both rules. US 2018 W01 has a holdout label and is unassigned under the complete-interval rule because it includes 31 December 2017.

The JSON report counts every input row by source, method, coverage and the two assignments. `affected_rows` lists each differing or strict-unassigned row with its native key, dates, coverage and any crossed cutoffs. A strict assignment of `null` has status `crosses_cutoff` for a row spanning a boundary or `outside_window` for a row wholly outside the supplied window. Coverage remains visible in the report, including absent antigen grid rows. Reported dates describe observation intervals. Period-end availability is unknown from the interval dates and source vintage. A prospective evaluation would require separate historical release records.

For a CSV containing derived observations, add all three columns `interval_kind`, `contributor_start` and `contributor_end`. Set the interval kind on every row. A `raw` row leaves both contributor dates blank and uses its labeled week. A `derived` row declares the earliest and latest inclusive dates of the full span of contributing observations in `YYYY-MM-DD` form. That span must contain the labeled week. The strict check uses the span, while the label-year assignment still uses the labeled week. In this format, counts are grouped by interval kind and affected derived rows include both contributor dates. Partial headers, missing interval kinds, and incomplete or invalid derived intervals cause the diagnostic to exit without a report. A CSV with none of these columns uses the original raw-week rules and report format.

The standalone synthetic regression uses weeks ending 23 December 2017, 30 December 2017 and 6 January 2018, each with 100 tests. With 1, 2 and 3 positives, both middle-week values are 2%. Changing only the last week's positives to 30 yields 11% for the centered value and 2% for the raw value. Of the two middle-week observations, the 31 December cutoff flags only the derived row, whose declared contributor interval runs from 17 December through 6 January. CDC documents a centered three-week calculation in a separate NAAT product. The fixture checks date validation with invented data, and period-end availability remains unknown. [CDC metadata for the separate NAAT product](https://data.cdc.gov/api/views/3cxc-4k8q).

The primary retrospective split uses complete local intervals. Source-week labels define the sensitivity analysis. [Retrospective surveillance cutoffs](../modelling-methodology.md#retrospective-surveillance-cutoffs).

### Historical NREVSS cutoff replay

On 2 December 2026 the diagnostic was run on the US portion of the export using the dates above. The CDC file matched its [SHA-256 pin](../../scripts/surveillance_sources.sha256). The replay covered 7,300 grid rows, including 81 absent antigen rows. A separate calculation from the CDC `repweekcode` and `repweekdate` fields matched all affected keys and checked their counts, denominators and flags.

Complete-interval assignment leaves 40 grid rows unassigned. Each affected week has ten PCR and ten antigen rows with positive test totals and no native flags. The US train–tune boundary falls between complete reporting weeks. All other US rows keep their label-year assignments.

| Boundary | US reporting week and inclusive dates | Label-year assignment | PCR detections / tests excluded | Antigen detections / tests excluded |
| --- | --- | --- | ---: | ---: |
| Opening | `1301`, 2012-12-30 through 2013-01-05 | Train | 1,899 / 11,865 | 3,469 / 13,967 |
| Tune–holdout | `1801`, 2017-12-31 through 2018-01-06 | Holdout | 3,816 / 33,444 | 783 / 4,066 |

Pooled reported positivity is total detections divided by total tests within each period and method. The table shows the percentage-point change from label-year to complete-interval assignment. Both methods are unchanged in tuning.

| US geography | PCR train | PCR holdout | Antigen train | Antigen holdout |
| --- | ---: | ---: | ---: | ---: |
| All ten regions | −0.064 | −0.071 | −0.255 | −0.111 |
| Candidate HHS regions 1, 2 and 5 | −0.064 | −0.084 | −0.233 | −0.188 |

The subsequent [Japan cutoff replay](#final-nesid-cutoff-replay) verifies the two affected diagnosis weeks from the pinned workbooks.

To reproduce the US grid result without the Japanese workbooks, place the pinned `nrevss.csv` in `data/raw/surveillance-audit/` and run the following from the repository root. Use the full export and the [diagnostic command above](#check-candidate-calendar-cutoffs) when both sources are staged.

```sh
python -B - <<'PY'
import csv
from datetime import date
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

sys.path.insert(0, "scripts")
import check_surveillance_sources as audit
from check_weekly_cutoffs import report
from export_weekly_observations import Observation, nrevss_observations

directory = Path("data/raw/surveillance-audit")
source = directory / audit.CDC_EXPORT
if sha256(source.read_bytes()).hexdigest() != audit.load_pins()[audit.CDC_EXPORT]:
    raise SystemExit("NREVSS SHA-256 mismatch")
stream = StringIO(newline="")
writer = csv.writer(stream)
writer.writerow(Observation._fields)
writer.writerows(nrevss_observations(directory))
stream.seek(0)
result = report(stream, date(2013, 1, 1), date(2016, 12, 31),
                date(2017, 12, 31), date(2019, 12, 31))
print(result["rows_examined"], len(result["affected_rows"]))
PY
```

### Final NESID cutoff replay

On 2 December 2026, a fresh retrieval from JIHS and CDC matched all 29 existing surveillance SHA-256 pins. The source audit, full weekly export and cutoff diagnostic completed on those bytes. Complete-interval assignment leaves 94 of 17,155 Japan rows unassigned. Both weeks had case and site counts for all 47 prefectures. A direct read of the four boundary workbooks independently matched the exported national totals and verified that each national row equals the sum across prefectures. [Official acquisition commands](surveillance-audit-2013-2019.md#reproduce-the-tabulations) · [Input pins](../../scripts/surveillance_sources.sha256).

| Boundary | Diagnosis week and inclusive dates | Label-year assignment | Final RSV reports | Paediatric sentinel site-weeks | Preliminary RSV reports | Prefectures with revised reports |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Opening | 2013 W01, 2012-12-31 through 2013-01-06 | Train | 1,733 | 3,014 | 1,725 | 4 |
| Train–tune | 2016 W52, 2016-12-26 through 2017-01-01 | Train | 1,872 | 3,118 | 1,850 | 7 |

The two weeks account for 3,605 reports and 6,132 site-weeks. Pooled Japan training reports per sentinel site-week rise from 0.641176 (421,771 / 657,808) to 0.641678 (418,166 / 651,676). Tuning and holdout are unchanged. The training change is −0.000345 in Hokkaido and +0.007303 in Okinawa, the two provisional Japan ERA5 pilot prefectures. These ratios describe published notifications per designated paediatric sentinel site-week.

The independent prefecture-level replay matched all 94 case and site pairs directly from the four pinned boundary workbooks. Read the both-sex RSV column from each week’s Table 8-1 sheet and the same week’s column in the paediatric Table 14-1 sheet. Join the prefecture labels and compare the two values with the affected export rows keyed by diagnosis year, native week code and prefecture. The 47 prefecture counts and site counts sum to the corresponding national cells in both weeks. Sum `count` and `denominator` over the NESID rows assigned to training in each of the source-label and complete-interval columns to reproduce the pooled comparison above. [Pinned sources](../../scripts/surveillance_sources.sha256)

The provisional CSVs were compiled on 10 January 2013 and 6 January 2017. Their archive pages are dated 15 January 2013 and 13 January 2017. The final counts exceed those archived preliminary versions by eight and 22 respectively. Any analysis of what was known at the cutoff would need archived releases and a rule for their publication timing. [2013 provisional CSV](https://id-info.jihs.go.jp/niid/images/idwr/sokuho/idwr-2013/201301/2013-01-teiten.csv) · [2016 provisional CSV](https://id-info.jihs.go.jp/niid/images/idwr/sokuho/idwr-2016/201652/2016-52-teiten.csv) · [Release provenance](surveillance-audit-2013-2019.md#japan-release-provenance).

The joint replay covers 24,455 rows. It leaves 134 unassigned across the two source calendars. Will and Torkel agreed to use complete local observation intervals for the common-date comparison, retain source-week labels for sensitivity and require full contributor intervals for any derived observations. Daily model trajectories continue through unassigned weeks. [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34).
