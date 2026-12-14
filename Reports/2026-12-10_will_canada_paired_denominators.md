# Canadian comparator denominators on matched native weeks

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

On weeks shared by both Canadian provincial totals and both fixed cohorts, Ontario’s eight fixed labels account for 62.93% of original provincial tests in 2013–2016, 57.52% in 2017 and 45.76% in 2018–2019. Quebec’s four fixed labels account for 73.39%, 71.18% and 76.62%. The matched calendar retains 196, 49 and 96 weeks. In each period, restricting the shared provincial calendar to these weeks removes less than 3% of either province’s tests. The larger change in Ontario’s test share occurs within matched weeks. A single test-share adjustment estimated in training would miss that shift. [Earlier cohort selection](2026-12-08_will_canada_early_contributor_support.md) · [Native week and eligibility rules](../notes/audits/canada-rvdss-native-week-support.md)

| Complete interval period | Province | Shared provincial / shared cohort weeks | Provincial tests on shared provincial weeks | Provincial tests on shared cohort weeks | Fixed tests on shared cohort weeks | Fixed share |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Training, 2013–2016 | Ontario | 205 / 196 | 227,777 | 224,168 | 141,059 | 62.93% |
| Training, 2013–2016 | Quebec | 205 / 196 | 197,809 | 192,987 | 141,624 | 73.39% |
| Tuning, 2017 | Ontario | 52 / 49 | 65,790 | 64,136 | 36,891 | 57.52% |
| Tuning, 2017 | Quebec | 52 / 49 | 75,771 | 73,729 | 52,477 | 71.18% |
| Evaluation, 2018–2019 | Ontario | 102 / 96 | 114,873 | 111,819 | 51,168 | 45.76% |
| Evaluation, 2018–2019 | Quebec | 102 / 96 | 212,252 | 206,200 | 157,990 | 76.62% |

Every one of the 701 eligible province–cohort pairs fits within its original same-issue provincial positive and negative counts. The weekly receipt distinguishes the two missing federal issues, the two Quebec `0/0` pairs, incomplete cohorts and the two unassigned cutoff-crossing intervals. The 18 dates lost between the shared provincial and shared cohort calendars comprise nine in training, three in tuning and six in evaluation. Ontario determines all nine exclusions after training. [Original report archive](../data/pilots/canada-rvdss/) · [Three-winter timing replay](2026-12-09_will_canada_matched_cohort_timing.md)

On 18 May 2019 the original province reports give 930 Ontario tests and 1,755 Quebec tests, and Ontario’s Thunder Bay label prints `0/0`. On 9 November 2019 the province reports give 603 and 1,747 tests, while all eight selected Ontario labels are printed as unavailable. Those two dates account for 3,502 of the 6,052 Quebec tests lost between the two shared evaluation calendars. Record the eligibility flag on each date so a later reconciliation can use the same weeks and denominators. [18 May issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-20-ending-may-18-2019.html) · [9 November issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2019-2020/respiratory-virus-detections-isolations-week-45-ending-november-9-2019.html)

Keep the original provincial pairs for a long-span descriptive comparison and retain the fixed cohorts as a matched-date reporting sensitivity with their own denominators. Will can ask PHO and PHAC how the 18 May zero and 9 November unavailable entries relate to the provincial totals, and request weekly test totals by facility, assay and care setting across the change in Ontario’s matched test share. Patient-residence and referral margins are needed to connect either series to a resident-weighted geography. Torkel can check winter weather support once the reporting footprint is defined. The replay reports denominator support without evaluating held outcomes. [Ontario eligibility notices](2026-12-09_will_ontario_testing_eligibility.md) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the receipt

Use the earlier selected-label receipt and the later PHAC/API `--by pair` output at the documented SHA-256 values. The command checks both receipts, all three committed provincial count-file pins and the native week keys. The weekly CSV covers 365 dates for each province and exports test denominators and availability only. The summary reports both streams on the common dates. [Earlier cohort replay](2026-12-08_will_canada_early_contributor_support.md) · [Later crosswalk replay](2026-12-06_will_canada_rvdss_lab_crosswalk.md#replay)

```sh
python -B scripts/audit_canada_rvdss_paired_denominators.py "$PHAC_EARLY_COHORTS" "$PHAC_CROSSWALK_PAIRS" \
  > results/canada-paired-denominators-weekly.csv
python -B scripts/audit_canada_rvdss_paired_denominators.py "$PHAC_EARLY_COHORTS" "$PHAC_CROSSWALK_PAIRS" --summary \
  > results/canada-paired-denominators-summary.csv
```

| Result | Rows | SHA-256 |
| --- | ---: | --- |
| Weekly | 730 | `9b9642fa93d6d9feb06093d3043540bbf15efb899eeeb6509255d3e8699b73ae` |
| Summary | 6 | `d3291f752dd4c72361c9fd3ea440e4fd4b446e7290cdad7c0e92c1afd527ac41` |

Both contributor receipts regenerated byte for byte from the preserved source files. The replay registered a full-file hash difference in one alternate HTML copy and succeeded with the preserved pinned copy. An independent SQLite calculation reselected the labels on the 70 API training dates, rebuilt the complete-week calendar and matched all 730 weekly rows, six summaries and 701 subset checks. Altering either contributor input caused rejection before output. The earlier native week support output remained byte-identical. All 223 Python fixtures and Julia 1.11.2 setup passed.
