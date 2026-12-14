# Weekly RSV coverage and reporting QA, 2013–2019

These are provisional QA recommendations for the pinned public aggregate weekly series. The coverage counts below come from the source audit and export verification. Some checks of the summary command used synthetic inputs only. [Source audit](surveillance-audit-2013-2019.md), [weekly export](weekly-observations-2013-2019.md), [official input verification](../archive/analysis-plan-2026-12-14.md#audited-analysis-input-manifest).

## Weekly observation flags

| Field or state | Meaning in the export | Provisional handling |
| --- | --- | --- |
| NESID `coverage=present` with a positive `paediatric_sentinel_sites` count | The final tables give weekly RSV case notifications and the size of the paediatric sentinel network. A case count of `0` means zero notifications in the final table. The tables do not measure weekly RSV testing, reporting participation or catchment. | Retain numeric reports, including zeros. Examine the site-count series within each prefecture. Investigate abrupt changes or unusual counts around holidays against dated source evidence before proposing exclusions or an adjustment. |
| NESID blank `source_outlier` and `positivity` | These fields are inapplicable. The published network size alone maps to `ReportingUnknown` in the Julia interface. `ReportingComplete` and `ReportingIncomplete` require independent evidence of participation. | Preserve unknown reporting. Only consider excluding weeks for independently documented incomplete reporting, and report those weeks separately. Any coverage-adjustment sensitivity needs dated evidence at the appropriate prefecture-week scale and an explicit rule. |
| NREVSS `coverage=absent` (`AbsentWeek`) | The exporter represents an antigen grid week with no row in the historical file. Detections, tests, flag and positivity are all blank. The reason for the absence is unknown. | Keep the week on the QA calendar and report the dates and lengths of gaps. Leave detections and positivity missing. |
| NREVSS `coverage=present`, zero tests (`ZeroTestWeek`) | The source supplied a row with numeric zero tests and zero detections. The CDC flag is retained and positivity is undefined. | Keep the source row and tally it separately from absent rows and tested weeks. Leave positivity missing. |
| NREVSS `coverage=present`, positive tests (`TestedWeek`) | Detections and tests are for the same method. Zero detections with positive tests gives observed zero positivity. | Retain tested weeks as the starting comparison set within each method. Inspect thin weekly denominators by method and region. Prespecify any volume screen and report the resulting coverage before comparing sensitivity results. |
| NREVSS `source_outlier=1` or `0` | CDC flags unusual weekly tests or detections within method, HHS region and surveillance year. A two-sided sample-standard-deviation rule reproduces all [5,220 audited flags](surveillance-audit-2013-2019.md#historical-outlier-flag-reconstruction) through the 2016–17 season. `1` means flagged and `0` means unflagged. The flag marks unusual counts, while reporting validity and completeness require separate evidence. | Compare retention with a flagged-tested-week exclusion as a separate retrospective sensitivity. A flag can depend on detections and later weeks of the same surveillance season. Report overlap with volume screens. A blank flag means the CDC field is unavailable or inapplicable for that row. |

The pinned NESID export has **17,155** present prefecture-weeks with positive site counts. NREVSS PCR has **3,650** tested region-weeks and **11** flags. NREVSS antigen has **3,569** present region-weeks, including **8** zero-test rows (four each in Regions 2 and 7), and **33** flags across present rows. Of **81** absent antigen region-weeks, Region 2 accounts for three (week endings 16–30 June 2018) and Region 8 for 78 (7 July 2018–28 December 2019). The prior totals do not tabulate the overlap of antigen flags with zero-test rows. [Pinned coverage and dates](surveillance-audit-2013-2019.md#us-historical-nrevss), [CDC field definitions](https://data.cdc.gov/api/views/52kb-ccu2), [Julia observation interface](../modelling-methodology.md#aggregate-observation-interface).

## Reporting and source changes to annotate

- **Japan.** The 2011 expansion of reimbursement for antigen testing preceded the audit window. The number of paediatric sites reporting at least one RSV case during a year grew over part of the study period. This annual information cannot establish which sites reported in a given week. The final 2013 counts supersede provisional releases. From 2018 week 9 the IDWR graph displays cases per sentinel. The export uses final counts and site denominators across that boundary, so annotate the date without screening the week on the basis of the display change. The final rate sheets include RSV in 2018–2019. Earlier ratios can be computed from the two count fields. A documented change in testing or notification practices would warrant separate review of its timing and scope. [Japan source audit](surveillance-audit-2013-2019.md#japan-idwr-and-nesid), [JIHS graph notice](https://id-info.jihs.go.jp/surveillance/idwr/graph/weekly/respiratory-syncytial-virus-infection/index.html), [NIID IASR, December 2018](https://id-info.jihs.go.jp/idsc/niid/images/idsc/iasr/39/466e.pdf).
- **US PCR and antigen.** CDC documents changes in testing practice and participation in the voluntary laboratory network. The audited export shows rising PCR test volume and declining antigen volume between 2013 and 2019. Complete PCR rows establish aggregate presence only. The public file has no weekly lab roster, lab counts or catchment information. Report the PCR and antigen test volumes and flags separately. If antigen is used as a sensitivity stream, show its full coverage and use the intersection of tested region-weeks for a paired PCR comparison. Report the weeks removed by each proposed screen, with source keys, method, inclusive dates and reasons. Changes in method mix and the antigen gaps alone cannot identify a dated reporting break or its cause. [US source audit](surveillance-audit-2013-2019.md#us-historical-nrevss), [CDC 2014–2017 analysis](https://www.cdc.gov/mmwr/volumes/67/wr/mm6702a4.htm), [CDC source metadata](https://data.cdc.gov/api/views/52kb-ccu2).

## Japan statutory holidays

The official national holiday calendar puts 127 statutory dates, including 100 Monday–Friday dates, on the 365 native NESID diagnosis weeks. The table counts holiday days and the weeks that contain them. The two crossing weeks retain their exposure and their unassigned status. This check uses source dates and the calendar alone. [Calendar subset and replay](../../data/pilots/japan-holidays/) · [Retrospective split](../modelling-methodology.md#retrospective-surveillance-cutoffs)

| Split | Diagnosis weeks | Statutory dates | Monday–Friday dates | Weeks with any holiday | Weeks with a Monday–Friday holiday |
| --- | ---: | ---: | ---: | ---: | ---: |
| Training | 207 | 67 | 57 | 53 | 48 |
| Tuning | 52 | 16 | 12 | 13 | 10 |
| Held | 104 | 42 | 30 | 32 | 24 |
| Unassigned | 2 | 2 | 1 | 2 | 1 |

The exceptional 2019 accession holidays put seven holidays on diagnosis week 18 (29 April–5 May), including all five weekdays. The substitute holiday on 6 May belongs to week 19. The government’s 27 April–6 May ten-day holiday period includes Saturday 27 April and Sunday 28 April. Clinicians’ schedules, actual testing and the timing of notification remain separate measurements. Will can use these dates to prespecify a training-only reporting sensitivity. A calendar effect would also be compatible with changing contacts or care seeking. [Cabinet Office accession coordination record](https://www8.cao.go.jp/chosei/shukujitsu/about/gaiyou/syouchoukaigi.html)

The prefectural non-RSV tables corroborate the final and preliminary site counts over the three holiday weeks. Hokkaido's site count fell from 139 to 119 and Okinawa's fell from 34 to 30 before each recovered in week 19. The four-site Okinawa decrease was split equally between Central and Naha City. These are changes in the weekly denominator. Attributing them to site closures, non-submission or another cause requires the historical site records. [Regional denominator replay](japan-regional-sentinel-denominators.md#the-2019-accession-holiday)

## US testing volumes around holidays

The SHA-pinned historical NREVSS file gives weekly counts of reported tests and detections. For each method and reporting region, compare the Sunday–Saturday week containing Thanksgiving with the mean of its preceding and following weeks. Compare the two weeks containing Christmas and New Year's Day with the mean of the two weeks on either side. The audited MMWR years support seven Thanksgiving windows (2013–2019) and six year-end windows (Christmas 2013 through Christmas 2018). The flank following Christmas 2019 extends beyond the audited grid. The holiday dates provide calendar markers. The source gives no laboratory opening hours or specimen-level dates. [US holiday dates](https://uscode.house.gov/us/usc/t5/partIII-subpartE.html) · [MMWR calendar definitions](weekly-observations-2013-2019.md#week-boundaries-and-release-timing).

Each eligible region–year contributes `100 × (holiday weekly mean / reference weekly mean − 1)`. Compute this separately for reported tests and for reported tests minus detections. Require every holiday and comparison week to have a source row and positive tests, even when the sensitivity uses one flank. A zero reference for the selected measure gives an undefined comparison. The primary summary weights eligible region–years equally and includes flagged rows. [Pinned input](../../scripts/surveillance_sources.sha256).

| Method and window | Regions | Eligible region–years | Median total test change | Median negative test change | Region–years with fewer total tests |
| --- | --- | ---: | ---: | ---: | ---: |
| PCR, Thanksgiving | All ten | 70 | −10.6% | −11.2% | 62 |
| PCR, Thanksgiving | 1, 2, 5 | 21 | −11.8% | −10.6% | 18 |
| Antigen, Thanksgiving | All ten | 68 | −0.9% | −1.3% | 35 |
| Antigen, Thanksgiving | 1, 2, 5 | 21 | −12.9% | −7.7% | 15 |
| PCR, year-end | All ten | 60 | +4.4% | +1.2% | 22 |
| PCR, year-end | 1, 2, 5 | 18 | +1.0% | −1.9% | 9 |
| Antigen, year-end | All ten | 59 | +12.8% | +9.9% | 11 |
| Antigen, year-end | 1, 2, 5 | 18 | +4.5% | +0.2% | 6 |

The Thanksgiving PCR median was lower against either flank alone (−5.9% preceding, −15.8% following), and all those windows were unflagged. Year-end PCR was higher relative to the preceding flank (+18.1%) and lower relative to the following flank (−8.9%). Excluding the single flagged PCR window changed the all-region year-end median from +4.4% to +4.2%. Antigen had two incomplete Thanksgiving windows and one incomplete year-end window, all in Region 8. No sampled week had a source row with zero tests.

The results describe tests reported in the source, with substantial differences by window and assay. They support checking calendar-local variability in reported testing volume, including negative tests. The weekly totals leave the effects of testing demand, laboratory participation, report timing and changes in testing eligibility unresolved. Will still needs linked contributor or testing-eligibility evidence to distinguish them. [US surveillance limitations](surveillance-audit-2013-2019.md#us-historical-nrevss).

```sh
python -B scripts/summarize_nrevss_holiday_volume.py data/raw/surveillance-audit/nrevss.csv
```

The command checks the pin and writes the two-flank and one-flank summaries to CSV on stdout. It reports absent windows before counting source-present zero-test windows, quartiles of the relative differences, and the median after excluding windows with any flagged week.

## PCR screen support in the two US pilot regions

The default support includes every tested PCR week whose whole local interval falls inside an assigned period. The audit applies the 25- and 100-test thresholds used in the paired assay QA to PCR alone. It compares each threshold with and without excluding the source’s outlier flag. The counts use the pinned historical export, native Sunday–Saturday reporting weeks, and the agreed retrospective cutoffs. Both crossing weeks in each region remain visible with no assignment. [Source pin](../../scripts/surveillance_sources.sha256) · [Assay sensitivities](nrevss-assay-comparability-2013-2019.md) · [Cutoff policy](../modelling-methodology.md#retrospective-surveillance-cutoffs)

| Region and period | All tested | Unflagged | ≥25 tests | ≥100 tests | Unflagged and ≥25 | Unflagged and ≥100 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Region 1 training | 208 | 206 | 191 | 172 | 189 | 170 |
| Region 5 training | 208 | 207 | 208 | 208 | 207 | 207 |
| Both regions, common training weeks | 208 | 205 | 191 | 172 | 188 | 169 |
| Both regions, common tuning weeks | 52 | 52 | 52 | 52 | 52 | 52 |
| Both regions, common evaluation weeks | 103 | 102 | 103 | 103 | 102 | 102 |

The 100-test screen removes 36 Region 1 training weeks and 1,591 of its 53,365 reported training tests. Thirty of the 36 are consecutive, with week endings from 2 March through 21 September 2013. The 25-test screen removes 17 consecutive weeks, ending from 11 May through 31 August 2013. Neither screen removes a Region 5 week or a tuning or evaluation week. Volume exclusions therefore change the early Region 1 seasonal calendar even though they remove only 3.0% of its reported training tests.

The source flags identify three distinct training weeks and one evaluation week, with zero overlap with either volume screen. Region 1 flags weeks ending 19 January 2013 and 6 February 2016. Region 5 flags weeks ending 12 January 2013 and 5 January 2019. The evaluation week had 6,758 reported tests. CDC's retrospective flag can depend on detections and the wider surveillance season. Retain it as a separately labeled sensitivity and use identical evaluation keys within each comparison. When comparing scoring methods, first state whether the screen changes the fitted sample, the evaluation sample, or both. Participant counts and patient catchment remain unobserved. [CDC field definitions](https://data.cdc.gov/api/views/52kb-ccu2)

Restricting the same three-standard-deviation calculation to native weeks ending by the training cutoff adds one detection flag on 31 December 2016 in Region 1 relative to the supplied flags on the same training weeks. Restricting the reference further to complete native training intervals changes the eligibility of the two January 2013 flagged weeks as well, because the reference then starts midseason. The comparison establishes how reference dates change the calculation. Historical availability and the original release definitions still need CDC evidence. [Cutoff replay and source pin](../../Reports/2026-12-08_will_nrevss_training_flag_reference.md)

The replay writes the exact keys, inclusive dates, reported test counts, source flags and screen membership. It reports no detections or scores.

```sh
python scripts/audit_nrevss_pcr_screen_support.py /path/to/nrevss.csv > results/pcr-screen-support.csv
```

## Reproduce the descriptive table

Generate the checksum-verified [weekly export](weekly-observations-2013-2019.md#generate-the-csv), then run from the repository root.

```sh
python -B scripts/summarize_weekly_coverage.py data/processed/weekly_observations.csv
```

The read-only command writes CSV to stdout, with one row per source, method, region and source week year. `input_rows` includes explicit absent antigen grid rows. `zero_reports` counts NESID zero notifications. For NREVSS, `zero_detection_rows` counts tested weeks with zero detections, and the two `flagged_*` columns cross the native flag with tested and zero-test coverage states. Within each stream, the positive-denominator minimum, median and maximum use paediatric sites for NESID and reported tests for NREVSS. Inapplicable fields and summaries with no positive denominator are blank. The yearly grouping uses source week labels, independent of the CDC flag's surveillance-year grouping.

The report summarizes supplied rows. Use the upstream checksum-verified exporter for the full grid and source provenance. For saved tables, record the input CSV digest, code commit and whether the input was official or synthetic. The [synthetic exporter fixtures](../../scripts/test_export_weekly_observations.py) exercise the same summary command, including a flagged zero-test row and an all-absent group. Fixture counts describe the test data. [Result conventions](../../results/README.md).

### 25 November 2026 reproducibility record

An independent read-only replay at commit `aa2523ee80e836d13c9417e1f1f53db1d55bf500` verified all 29 pinned surveillance inputs and passed all 95 Python tests. Two weekly exports were byte-identical, as were two coverage summaries. Independent calculations matched all 12 statistics in each of the 469 summary groups and reconciled seven Japan annual controls and all 7,219 source-present US rows.

The export contained 24,455 grid rows. Positivity was blank for all 81 structurally absent US antigen weeks and all eight source-present antigen weeks with zero tests. Tested weeks with zero detections had numeric zero positivity.

The replay establishes coverage for the pinned aggregate inputs. The exact release, revision and retrieval dates of the pinned Japan workbooks and historical CDC weekly posting dates remain unverified. [Japan release provenance](surveillance-audit-2013-2019.md#japan-release-provenance), [US release provenance](surveillance-audit-2013-2019.md#us-release-provenance).


## Eligibility on the staged four-location panel

The provisional baseline keeps a complete local interval with a present response and positive exposure. Exposure is the published paediatric network size for Japan and reported PCR tests for the US. Keep zero responses with positive denominators. Record crossing, absent, missing and zero-denominator rows by their native keys. The site count does not establish weekly participation. The historical NREVSS flag is a separate sensitivity and can depend on detections.

```sh
python3 -B scripts/audit_pilot_observation_eligibility.py "$PILOT_BUNDLE" > results/pilot-observation-support.json
```

Use the original [staged bundle](../modelling-methodology.md#first-pilot-inputs). The replay checks the weekly file against its staging digest, validates the native calendar, and writes the retained keys and totals by screen, site and split. The output uses response presence and source metadata and omits numeric outcome counts and positivity. For a screen comparison, intersect the eligible evaluation keys by location and native interval. Keep the source, denominator and exclusion reason attached when the output is paired with verified weather. Will and Torkel still need to settle the empirical likelihood, external inputs for blind transfer and final input and scoring freeze. [Reporting decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7457106003) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
