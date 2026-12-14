# Ontario and Quebec reporting support on the pilot calendar

The original weekly PHAC Table 1 reports provide eligible provincial test and detection pairs on 205 of 208 complete training weeks in both Ontario and Quebec. The September 2015–December 2016 crosswalk verifies 70 complete training weeks for both fixed cohorts. The earlier original-report replay adds 126 jointly eligible complete training weeks. Keep the two analyses separate because the provincial totals and fixed contributors represent different reporting populations and time coverage. [Archive recovery](../../Reports/2026-12-06_will_canada_rvdss_library_archive.md) · [Fixed-contributor reconciliation](../../Reports/2026-12-06_will_canada_rvdss_lab_crosswalk.md) · [Canada qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Complete native weeks

Use the original Sunday–Saturday PHAC intervals and the pilot’s complete-interval rule. The interval ending 5 January 2013 starts before the training window, and the interval ending 6 January 2018 straddles tuning and evaluation. Both remain in the calendar with an unassigned role. The latter is available for all four streams, so the two fixed-cohort evaluation counts each decrease by one from the crosswalk’s original Saturday-year assignment. The federal archive corroborates the native 5 April 2014 ending for report `201414`. [Week-date reconciliation](../../Reports/2026-12-06_will_canada_rvdss_library_archive.md) · [Pilot cutoffs](../modelling-methodology.md#retrospective-surveillance-cutoffs)

| Native interval role | Calendar weeks | Ontario original provincial | Quebec original provincial | Both provincial | Ontario fixed 8 | Quebec fixed 4 | All four streams |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Training, 2013–2016 | 208 | 206 | 205 | 205 | 70 | 70 | 70 |
| Tuning, 2017 | 52 | 52 | 52 | 52 | 49 | 52 | 49 |
| Evaluation, 2018–2019 | 103 | 103 | 102 | 102 | 97 | 102 | 96 |
| Unassigned | 2 | 2 | 2 | 2 | 1 | 1 | 1 |

Eligibility requires a numeric detection count between zero and the positive test denominator, paired within the same original issue. The aggregate archive lacks the original reports for 21 December 2013 and 27 December 2014. Quebec’s provincial pair is printed as `0/0` on 28 December 2013 and 1 September 2018, so those dates have no provincial positivity estimate. The API contributor crosswalk starts on 5 September 2015. Its coverage appears in the fixed cohort columns above. Each of the eight Ontario or four Quebec labels must supply an eligible original pair for that province’s fixed-cohort result. The data preserve the complete native calendar, with unavailable observations omitted from any score. Dates common to the compared streams define paired comparisons. [Original provincial releases](../../data/pilots/canada-rvdss-early/) · [Later releases](../../data/pilots/canada-rvdss/) · [Fixed cohort selection](canada-rvdss-delphi-vintages.md#contributor-labels-and-matched-weekly-coverage)

## Earlier fixed contributor support

The original 97 bilingual PHAC PDFs and 40 federal archive tables add coverage between January 2013 and August 2015. The replay uses the fixed Ontario and Quebec labels selected from the pinned September 2015–December 2016 Delphi snapshot. It evaluates the older rows without changing the selection. A second copy of report `201414` matches all 12 selected counts under the earlier Kingston, Thunder Bay and Toronto spellings and preserves the corroborated 5 April 2014 date. [Earlier contributor replay](../../Reports/2026-12-08_will_canada_early_contributor_support.md) · [Selection rule](canada-rvdss-delphi-vintages.md#contributor-labels-and-matched-weekly-coverage)

| Complete training support | Native weeks | Ontario fixed 8 | Quebec fixed 4 | Both cohorts |
| --- | ---: | ---: | ---: | ---: |
| Before September 2015 | 138 | 129 | 132 | 126 |
| September 2015–December 2016 | 70 | 70 | 70 | 70 |
| Full 2013–2016 training window | 208 | 199 | 202 | 196 |

The 126 earlier shared dates account for 89,332 of 144,358 original provincial tests in the Ontario cohort, or 61.88%, and 86,336 of 116,368 in the Quebec cohort, or 74.19%. The three-winter comparison has 27 of 29 dates with both cohorts eligible in each of the two earlier windows. In 2014–2015 this drops 11 April 2015 from the provincial support because the issue marks the Ontario contributor counts unavailable. Use these common dates for an original-report contributor sensitivity. The checks identify published reporting labels and preserve missing issues, unavailable counts and printed zero denominators. Stable assay eligibility, laboratory membership and patient catchments still require dated records. [Three-winter provincial comparison](../../Reports/2026-12-07_will_canada_training_winter_peaks.md)

## Proposed comparison

Use same-issue original provincial pairs for a long-span descriptive comparison. Keep the fixed contributors as a separate, shorter sensitivity, and compare it with the provincial pair on their common native weeks. Keep genuine zero detections when tests are positive. Retain flags for missing reports, zero denominators and incomplete cohorts. Keep later revisions and cumulative totals as separate vintages and leave unavailable weeks blank. Use the published all-assay reporting scale for each province. [Ontario vintage audit](canada-rvdss-ontario-reporting-vintages.md) · [Quebec assay and reporting regions](canada-rvdss-early-regions.md#quebec-reporting-regions-and-rsv-assay-mix)

These masks describe reporting support. Will can seek dated laboratory participation, diagnostic eligibility and patient-residence or referral data to define a defensible exposure geography. Once that evidence is available, Torkel can assess training weather support for the proposed geography. Using reporting-lab locations would answer a separate laboratory-footprint question. [Quebec lab geography](canada-rvdss-quebec-lab-location.md) · [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

### Denominators on the matched cohort calendar

The [paired denominator replay](../../Reports/2026-12-10_will_canada_paired_denominators.md) verifies the original provincial and fixed cohort test totals on 196 training, 49 tuning and 96 evaluation dates. The selected Ontario labels account for 62.93%, 57.52% and 45.76% of provincial tests on those dates. Quebec’s corresponding test shares are 73.39%, 71.18% and 76.62%. Keep the original denominator for each stream and retain the date-level flags. Will can ask PHO and PHAC for weekly tests by facility, assay and setting and dated changes in the reporting roster, beginning with the documented 18 May and 9 November 2019 gaps. Torkel can evaluate weather support once the observation geography is defensible.

The [contributor breakdown](../../Reports/2026-12-10_will_canada_contributor_denominators.md) sums tests for each selected label on the identical 196, 49 and 96 shared dates. All eight Ontario labels account for a smaller share of provincial tests in evaluation than in training. In Quebec, increased shares for three labels offset a 13.50 percentage point decline for Montréal–Laval. Use the dated facility and assay crosswalk to assess what these changes mean for the reporting footprint.

### Timing over three training winters

The [three-winter timing check](../../Reports/2026-12-07_will_canada_training_winter_peaks.md) extended the 2015–2016 comparison to the two earlier training winters. On matched observed weeks, Ontario and Quebec pooled peaks matched in 2013–2014 and 2015–2016. Ontario peaked seven weeks earlier than Quebec in 2014–2015. The two earliest windows have missing original reports or zero tests, so their estimates describe the common observed support. Will can retain both provinces as candidates for reporting review and require a verified footprint before Torkel evaluates winter weather.

The [matched fixed-cohort replay](../../Reports/2026-12-09_will_canada_matched_cohort_timing.md) compares both provincial totals, both contributor cohorts and US PCR on 83 common weeks. Ontario’s fixed cohort moves the pooled peak by one week in two winters. Quebec’s fixed cohort preserves all three provincial pooled peaks. Use the original provincial pairs for descriptive timing and the cohorts as a matched-date sensitivity. Will can reconcile dated eligibility and patient-geography records to the original pair totals before Torkel checks weather support.

## Replay

Use the three committed original-report subsets and reproduce the weekly `--by week` output of the contributor crosswalk at its published SHA-256. The command writes a 365-row receipt with archive, role and eligibility fields. It exports no detection values or positivity and fits no model. [Crosswalk replay](../../Reports/2026-12-06_will_canada_rvdss_lab_crosswalk.md#replay)

```sh
python -B scripts/audit_canada_rvdss_week_support.py "$PHAC_CROSSWALK_WEEKLY" \
  > results/canada-rvdss-native-week-support.csv
```
