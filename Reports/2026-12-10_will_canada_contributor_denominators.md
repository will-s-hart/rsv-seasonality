# Canadian contributor shares on the matched reporting calendar

10 December 2026 · Starting GitHub main `9c1d7a7b1d04f8328679f82ec202b477dcaecdcc` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Ontario’s eight selected reporting labels account for 17.17 percentage points less of the provincial RSV test denominator in evaluation than in training on the same matched-calendar rule. Every selected label loses provincial share. C.P.H.L. Toronto accounts for 6.87 points of the decline, about 40%, and rises from 50.83% to 54.89% of tests within the fixed cohort. Orillia and Peterborough each lose about 2.4 points of the provincial denominator. [Matched provincial and cohort totals](2026-12-10_will_canada_paired_denominators.md)

Quebec’s fixed cohort gains 3.23 percentage points overall while its mix changes. Montréal–Laval loses 13.50 points of the provincial denominator and falls from 75.68% to 54.87% of cohort tests. The other three labels gain 16.73 points combined. Montréal–Laval and C.P.H.L. Toronto each still account for more than half of their province’s fixed-cohort tests in evaluation. This concentration matters when comparing a fixed set of reporting labels over time. [Original reporting-label crosswalk](2026-12-06_will_canada_rvdss_lab_crosswalk.md)

| Province and reporting label | Training share | Tuning share | Evaluation share | Evaluation minus training |
| --- | ---: | ---: | ---: | ---: |
| Ontario, C.P.H.L. Toronto | 31.99% | 29.56% | 25.12% | −6.87 pp |
| Ontario, Hamilton PHL | 6.33% | 5.83% | 6.19% | −0.14 pp |
| Ontario, Kingston PHL | 3.23% | 1.72% | 1.47% | −1.76 pp |
| Ontario, London PHL | 8.27% | 7.59% | 6.92% | −1.34 pp |
| Ontario, Orillia PHL | 4.24% | 4.48% | 1.86% | −2.38 pp |
| Ontario, Peterborough PHL | 4.38% | 4.23% | 1.98% | −2.39 pp |
| Ontario, Sudbury PHL | 2.40% | 2.35% | 1.40% | −1.00 pp |
| Ontario, Thunder Bay PHL | 2.10% | 1.74% | 0.81% | −1.29 pp |
| **Ontario, fixed cohort** | **62.93%** | **57.52%** | **45.76%** | **−17.17 pp** |
| Quebec, Centre du Québec | 10.77% | 13.74% | 14.60% | +3.84 pp |
| Quebec, Montréal–Laval | 55.54% | 44.92% | 42.04% | −13.50 pp |
| Quebec, Montérégie | 4.04% | 7.61% | 9.04% | +5.00 pp |
| Quebec, Ouest du Québec | 3.04% | 4.90% | 10.93% | +7.90 pp |
| **Quebec, fixed cohort** | **73.39%** | **71.18%** | **76.62%** | **+3.23 pp** |

Each share divides summed tests for the label by summed provincial tests on the original complete weeks that qualify for both provincial totals and both cohorts. The calendar retains 196 training, 49 tuning and 96 evaluation weeks per province. The changes use the unrounded shares. The label set comes from the existing training rule. Each label is an administrative reporting unit that may include a changing mix of facilities, assays and patient sources. The output provides local denominators and includes no positivity results. [Native-week rules](../notes/audits/canada-rvdss-native-week-support.md#denominators-on-the-matched-cohort-calendar)

Will can ask PHO and PHAC for the dated facility, assay, care-setting and referral composition behind C.P.H.L. Toronto, Orillia and Peterborough. LSPQ can clarify the dated facilities and assays behind Montréal–Laval and the three rising groups. The facility and patient-residence crosswalk would let Torkel assess a defensible geography for the candidate reporting streams. Keep the original provincial pairs for the descriptive comparison and the fixed cohorts on their matched native dates. [Qualification tracker #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Use the two pinned receipts from the [paired denominator audit](2026-12-10_will_canada_paired_denominators.md#reproduce-the-receipt). The command checks the source hashes and reconstructs the same matched calendar and per-week contributor totals before writing 36 period–province–label records.

```sh
python -B scripts/audit_canada_rvdss_contributor_denominators.py "$PHAC_EARLY_COHORTS" "$PHAC_CROSSWALK_PAIRS" \
  > results/canada-rvdss-contributor-denominators.csv
```

The output SHA-256 is `c7d3e61b1596a3abe4c2d75561c0b3556278c879abcaf389f5602ad32d9b7009`. An independent SQLite join against the hash-checked paired weekly receipt matched all 36 summaries and reconciled every label and summed test count on 682 province-weeks. The existing 730-row weekly denominator receipt remained byte-identical. Altering either source receipt caused rejection before writing output.

All 244 Python fixtures and Julia 1.11.2 setup passed.
