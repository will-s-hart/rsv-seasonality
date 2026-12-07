# Weekly age composition of Hokkaido RSV notifications

Hokkaido's public health institute publishes weekly age-specific counts beside the all-age table. The 2013–2016 files reproduce every weekly all-age count in the final national Hokkaido workbooks and every annual count in the 14 national age bins. This links the age composition to the exact Hokkaido training exposure in the four-location pilot. The provincial and national tables derive from the same sentinel programme. [Hokkaido archive](https://www.iph.pref.hokkaido.jp/kansen/613/hokkaido/data.html) · [National annual age comparison](japan-observation-comparability-2013-2019.md#age-mix-in-the-final-tables)

## Age composition on complete training weeks

Keep the 207 Monday–Sunday weeks wholly contained in 2013–2016. Use the Thursday midpoint to assign each whole interval to winter (December–February), spring (March–May), summer (June–August) or autumn (September–November). Treat the Hokkaido age labels through six months and through twelve months as the two disjoint national age bins 0–5 and 6–11 months. Their annual counts agree independently in each year. Keep age one separate and sum the remaining 11 age groups for ages two and older. [Diagnosis dates and cutoff rule](modelling-methodology.md#retrospective-surveillance-cutoffs)

| Midpoint season | Complete weeks | 0–5 months | 6–11 months | Age one | Ages two and older | All ages | Under two |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Winter | 51 | 1,499 | 1,674 | 2,842 | 2,930 | 8,945 | 67.2% |
| Spring | 52 | 288 | 403 | 571 | 557 | 1,819 | 69.4% |
| Summer | 52 | 397 | 655 | 962 | 771 | 2,785 | 72.3% |
| Autumn | 52 | 1,276 | 1,884 | 3,286 | 3,178 | 9,624 | 67.0% |
| All | 207 | 3,460 | 4,616 | 7,661 | 7,436 | 23,173 | 67.9% |

The summer share under two exceeds the autumn share in each of the four source years. The pooled difference is 5.34 percentage points. This describes reported cases from the same sentinel network. Estimating age-specific ascertainment would require testing and coverage denominators by age.

## Timing within observed age groups

Within each source year, divide the weekly count for each group by the same observed Table 14-1 site count and report all maximizers over the complete training intervals. The all-age and under-two peaks agree in all four years. In 2016 the group aged two and older peaks seven weeks earlier. Both 2016 comparison weeks used 142 sites. Week 41 had 84 reports in the older group, and week 48 had 72. The under-two count rises from 118 to 165 across those two dates. [Weekly exposure source](weekly-observations-2013-2019.md#columns)

| Diagnosis year | All-age peak week | Under-two peak week | Ages two and older peak week |
| --- | ---: | ---: | ---: |
| 2013 | 49 | 49 | 49 |
| 2014 | 50 | 50 | 50 |
| 2015 | 47 | 47 | 47 |
| 2016 | 48 | 48 | 41 |

These age-specific rates are reported cases per all-age site. Hokkaido's observations support an age-composition sensitivity where Hokkaido is retained. A Hokkaido-blind fold still requires retained-location or independent observation inputs. A within-Japan comparison of weekly age timing needs equivalent prefecture-wide age-by-week counts for Okinawa. Its checked yearbook provides an annual age distribution and separate weekly all-age tables. Will can seek original age-by-week counts and dated testing and participation evidence before proposing a pooled age rule. [Pilot holdout protocol](pilot-geographic-holdouts.md#predictions-and-calibration) · [Okinawa yearbooks](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html)

## Replay

Download the four Hokkaido files using the [pinned receipts](../data/hokkaido-rsv-weekly-age-sources.csv) and the three final tables (8-1, 12-1 and 14-1) for each source year. The script verifies all 16 file digests, 209 age-sum and all-age matches and 56 annual age-bin counts. The two crossing weeks are verified with their source year and omitted from the 207-row training output. The audit reads 2013–2016 source years. [Final source inventory](../scripts/surveillance_sources.sha256) · [National workbook retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python3 -B scripts/check_hokkaido_training_age_mix.py "$HOKKAIDO_AGE_CSVS" "$FINAL_WORKBOOKS" \
  > results/hokkaido-training-age-mix.csv
```
