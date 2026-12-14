# Canadian winter timing with fixed reporting contributors

9 December 2026 · Starting main `cc793aa23854900812343f364c732eb87a81f95e` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The three training winters provide 83 common native weeks for original Ontario and Quebec provincial totals, their fixed reporting cohorts, and HHS Regions 1 and 5. Ontario’s fixed cohort moves the pooled positivity peak one week earlier in 2013–2014 and one week later in 2015–2016. Quebec’s fixed cohort preserves the provincial pooled peak in all three winters. Both fixed cohorts preserve the seven-week Ontario–Quebec separation in 2014–2015. The result supports using the original provincial series for descriptive timing and the fixed cohorts for a matched-date sensitivity. [Earlier provincial comparison](2026-12-07_will_canada_training_winter_peaks.md) · [Contributor selection and archive](../notes/audits/canada-rvdss-native-week-support.md#earlier-fixed-contributor-support)

| Training winter | Common weeks / pooled centres | Ontario provincial → fixed pooled peak | Ontario fixed tests / province | Quebec provincial → fixed pooled peak | Quebec fixed tests / province | HHS 1 / HHS 5 pooled peak |
| --- | ---: | --- | ---: | --- | ---: | --- |
| 2013–2014 | 27 / 23 | 1 Mar → 22 Feb | 25,635 / 40,994 (62.53%) | 1 Mar → 1 Mar | 22,690 / 30,180 (75.18%) | 8 Feb / 22 Feb |
| 2014–2015 | 27 / 21 | 13 Dec → 13 Dec | 29,952 / 44,627 (67.12%) | 31 Jan → 31 Jan | 30,976 / 41,146 (75.28%) | 28 Feb / 7 Feb |
| 2015–2016 | 29 / 27 | 30 Jan → 6 Feb | 29,218 / 44,739 (65.31%) | 30 Jan → 30 Jan | 31,464 / 45,755 (68.77%) | 30 Jan / 30 Jan |

Use the same 29-week winter windows as the provincial comparison. Each included date has valid original test and detection pairs for both provinces and all eight Ontario and four Quebec selected labels, plus both US PCR regions. Pools require three adjacent included weeks and use the maximum ratio of summed detections to summed tests, keeping all tied dates. The test shares use the sums on those same common dates. They measure the share of published tests contributed by the fixed labels. The 2014–2015 restriction removes 11 April 2015 and three possible pooled centres because the Ontario cohort lacks eligible pairs. The four previously published provincial and US pooled peaks stay on their original dates. [Calendar, gap and eligibility rules](../notes/audits/canada-rvdss-native-week-support.md#proposed-comparison)

Preserve the two unavailable PHAC issues on 21 December 2013 and 27 December 2014 and Quebec’s printed zero-test pair on 28 December 2013. The available Quebec INSPQ pair on 27 December 2014 is suitable for a separately labelled provincial vintage check. The common federal comparison leaves that date unavailable. Keep original weekly pairs separate from revised API estimates, seasonal sums and diagnostic subsets. For both provinces the published tests span reporting assays. HHS counts use PCR, and Japan counts notifications per site. The matched peaks describe timing on the respective reporting scales. [PHAC archive](2026-12-06_will_canada_rvdss_library_archive.md) · [Quebec’s 27 December report](2026-12-09_will_quebec_2014_15_assay_receipt.md) · [API vintages](../notes/audits/canada-rvdss-delphi-vintages.md)

## Qualification and next evidence

- **Ontario.** Retain the provincial series for long-span descriptive timing and the eight Public Health Ontario Laboratory labels for a contributor sensitivity. The historical notices date a scheduled seasonal switch on 2 November 2015 and a policy change on 7 November 2016. Will can ask PHO for dated facility-level implementation, assay and care-setting denominators, and patient-residence or referral data on native weeks. Keep hospital-based contributors and their eligibility explicit when reconciling province totals. [Ontario eligibility and roster](2026-12-09_will_ontario_testing_eligibility.md)
- **Quebec.** Retain original provincial pairs for long-span timing and the four reporting groups for the matched sensitivity. The groups describe laboratory location. Will can ask LSPQ for the dated RSV facility and assay roster, specimen and report weeks, and patient-residence or referral margins. The continuous surveillance study’s seasonal counts supply a separate retrospective control. Its exact calendar and revision crosswalk need the study team’s weekly extract. [Quebec reporting geography](../notes/audits/canada-rvdss-quebec-lab-location.md) · [Continuous study controls](2026-12-09_will_quebec_continuous_rsv_season_controls.md)

Will can reconcile the returned test and positive totals to original same-issue pairs, with duplicate-test, late-report and missing-versus-zero rules recorded. Then Torkel can assess retained-winter temperature and specific-humidity support against the two US regions on the defined footprint and local reporting clocks. A laboratory-location weighting answers a laboratory-footprint question. Resident weighting requires residence or referral evidence. Winter climate support and any expansion decision remain open in #107. [Steering decision](2026-12-06_steering_committee.md#decisions-and-votes)

## Reproduce the comparison

Build the [verified pilot staging bundle](../notes/modelling-methodology.md#first-pilot-inputs). Generate the [earlier fixed-cohort audit](2026-12-08_will_canada_early_contributor_support.md) and the [later PHAC/API crosswalk](2026-12-06_will_canada_rvdss_lab_crosswalk.md#replay) with `--by pair` for the latter. The timing command checks the weekly panel and both cohort input digests and restricts the comparison to the three training winters.

```sh
python3 -B scripts/compare_canada_rvdss_training_winters.py "$PILOT_BUNDLE/weekly.csv" \
  --fixed-cohorts "$EARLY_COHORTS" "$CROSSWALK_PAIRS" \
  > results/canada-matched-cohort-timing.csv
```

Replaying the source audits on available PHAC reports and pinned Delphi snapshots reproduced both cohort files byte for byte. A separate SQLite join used the pinned CDC source directly and matched all 18 summary rows, 498 common stream-weeks, test denominators, and weekly and pooled peaks. It also verified on every common date that each fixed cohort’s test and detection counts fit within its province’s same-issue pair. The extended CSV reproduced at SHA-256 `03da272c8fb099abd0bda12daa633cff817098a1eb6ee239240349173220d0b2`. The existing province-only output retained SHA-256 `26699053d8eb1f5b46959f1ff3001cf289993cbb78e2d2eddbbdc58b10c06b59`. Altering either cohort file failed the digest check before the command wrote any rows. All 223 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. The timing, support and exposure calculations use training dates only.
