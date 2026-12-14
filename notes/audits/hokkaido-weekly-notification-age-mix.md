# Weekly age composition of Hokkaido RSV notifications

Hokkaido's public health institute publishes weekly age-specific counts beside the all-age table. The 2013–2016 files reproduce every weekly all-age count in the final national Hokkaido workbooks and every annual count in the 14 national age bins. This links the age composition to the exact Hokkaido training exposure in the four-location pilot. The provincial and national tables derive from the same sentinel programme. [Hokkaido archive](https://www.iph.pref.hokkaido.jp/kansen/613/hokkaido/data.html) · [National annual age comparison](japan-observation-comparability-2013-2019.md#age-mix-in-the-final-tables)

## Age composition on complete training weeks

Keep the 207 Monday–Sunday weeks wholly contained in 2013–2016. Use the Thursday midpoint to assign each whole interval to winter (December–February), spring (March–May), summer (June–August) or autumn (September–November). Treat the Hokkaido age labels through six months and through twelve months as the two disjoint national age bins 0–5 and 6–11 months. Their annual counts agree independently in each year. Keep age one separate and sum the remaining 11 age groups for ages two and older. [Diagnosis dates and cutoff rule](../modelling-methodology.md#retrospective-surveillance-cutoffs)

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

These age-specific rates are reported cases per all-age site. Hokkaido's observations support an age-composition sensitivity where Hokkaido is retained. A Hokkaido-blind fold still requires retained-location or independent observation inputs. A within-Japan comparison of weekly age timing needs equivalent prefecture-wide age-by-week counts for Okinawa. Its checked yearbook provides an annual age distribution and separate weekly all-age tables. Will can seek original age-by-week counts and dated testing and participation evidence before proposing a pooled age rule. [Pilot holdout protocol](../pilot/pilot-geographic-holdouts.md#predictions-and-calibration) · [Okinawa yearbooks](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html)

## Peak sensitivity to the notification age mixture

For each source year, use the same complete weeks and observed site exposures. Divide each weekly under-two count by its annual under-two total and its weekly site count. Do the same for ages two and older. With under-two weight `w`, combine the first profile at weight `w` and the second at `1 − w`. At the observed annual under-two share, this weighted profile equals the original all-age rate divided by that year's all-age total, so it has the same peak. This is a descriptive sensitivity to reweighting notifications. Age-specific testing and catchment information would be needed for a population-standardized estimate. [Age groups and exposures](#age-composition-on-complete-training-weeks)

Each weekly profile is linear in `w`. Find the interval of weights for which a given week has a value at least as large as every other week, including ties. The 2013, 2014 and 2015 peak weeks remain W49, W50 and W47, respectively, for every weight from zero to one. Three weeks can lead in 2016.

| 2016 peak week | Under-two weight for that peak |
| --- | --- |
| W41 | Zero to `6345/17593` (36.07%) |
| W42 | `6345/17593` to `423/1031` (41.03%) |
| W48 | `423/1031` to one |

Adjacent listed weeks tie at each exact boundary. The observed 2016 share is 69.87%. The pooled 2013–2016 share is 67.91%, and it preserves W48 in 2016 and the observed peak in each other year. On these fixed within-group profiles, the 2016 peak shifts only if the annual under-two weight drops below 41.03%, with a tie at the threshold. Hokkaido can use the breakpoints as a sensitivity for the observed timing. The corresponding check for Okinawa requires its weekly age cross-tab. [Okinawa training age bounds](okinawa-training-age-support.md)

## Replay

Download the four Hokkaido files using the [pinned receipts](../../data/hokkaido-rsv-weekly-age-sources.csv) and the three final tables (8-1, 12-1 and 14-1) for each source year. The script verifies all 16 file digests, 209 age-sum and all-age matches and 56 annual age-bin counts. The two crossing weeks are verified with their source year and omitted from the 207-row training output. The audit reads 2013–2016 source years. [Final source inventory](../../scripts/surveillance_sources.sha256) · [National workbook retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python3 -B scripts/check_hokkaido_training_age_mix.py "$HOKKAIDO_AGE_CSVS" "$FINAL_WORKBOOKS" \
  > results/hokkaido-training-age-mix.csv
```

Run the notification-mixture check directly on the same pinned sources. It reports all leading weeks, their exact weight intervals and the observed and pooled annual weights.

```sh
python3 -B scripts/audit_hokkaido_age_mixture_peak.py "$HOKKAIDO_AGE_CSVS" "$FINAL_WORKBOOKS" \
  > results/hokkaido-age-mixture-peaks.csv
```
