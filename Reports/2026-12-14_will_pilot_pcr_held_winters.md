# Shared PCR concentration on held winters

14 December 2026 · [Starting main `a5946c768d26907d7bd45584c1a8f0fcd631185b`](https://github.com/will-s-hart/rsv-seasonality/commit/a5946c768d26907d7bd45584c1a8f0fcd631185b) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A common beta-binomial concentration scored 7.403 and 17.074 log units above separate regional concentrations with two and four calendar harmonics, respectively. Each design held out the entire winter at once. Both beta-binomial rules outscored the binomial at the same fitted probabilities in all 12 region–season–harmonic comparisons. The result supports including a common concentration in the candidate calendar comparator. Dispersion on matched renewal predictions remains a separate choice. [Earlier calendar-year comparison](2026-12-13_will_pilot_calendar_pcr_concentration.md)

## Training-season comparison

Use the three complete July–June seasons inside the released 2013–2016 training period. Keep native Sunday–Saturday weeks that fit wholly inside one season. Each fold fits the two remaining seasons and scores the 51 held weeks per region. Four weeks crossing a July boundary and 51 weeks from the two partial edge seasons are outside the comparison in each region. This gives 306 held region-weeks instead of the 416 used in the earlier calendar-year exercise. The first and last retained starts are 7 July 2013 and 19 June 2016. [Released panel and screens](../data/README.md#pilot-release-receipt-index)

| Held July–June season | Region 1 detections / tests | Region 5 detections / tests | Common minus regional, two harmonics | Common minus regional, four harmonics |
| --- | ---: | ---: | ---: | ---: |
| 2013–14 | 684 / 11,503 | 3,701 / 44,894 | +0.364 | +3.439 |
| 2014–15 | 832 / 14,711 | 5,588 / 86,234 | −4.133 | −3.970 |
| 2015–16 | 1,026 / 16,848 | 8,322 / 121,888 | +11.172 | +17.605 |
| Total | 2,542 / 43,062 | 17,611 / 253,016 | +7.403 | +17.074 |

The three laws share the same region-specific binomial logistic calendar means and weekly test totals. Each beta-binomial fit uses the earlier 49-point concentration grid from 0.1 to 100,000. The common rule maximizes the sum of the two fitted-region log likelihoods. The regional rule maximizes each separately. The common fits span 316.23–562.34, the Region 1 fits span 237.14–1,000.00, and the Region 5 fits span 316.23–562.34. All fits are interior. [Calendar fitting details](../notes/pilot-reporting-dispersion.md#calendar-baseline)

| Harmonics | Common minus binomial | Regional minus binomial | Coverage, binomial / common / regional |
| ---: | ---: | ---: | ---: |
| 2 | +935.904 | +928.501 | 217 / 267 / 265 of 306 |
| 4 | +959.332 | +942.258 | 217 / 267 / 261 of 306 |

The largest gain from pooling comes from Region 1 in 2015–16. In 2014–15 the grid comparison favored a smaller concentration in Region 1 and separate concentrations scored better. An independent continuous optimization over the same bounds gave common-minus-regional totals of +8.772 and +15.043. Its 2014–15 differences were +0.257 and +0.553, showing that the preference in that season is sensitive to grid spacing. These comparisons estimate weekly dispersion around the fixed calendar means and use only training-period outcomes. The three winters provide limited evidence for choosing different laws or concentrations in the final scored comparisons.

Will can carry the common calendar concentration into the comparator proposal. Torkel can provide the matched renewal predictions, fitted nuisance settings and convergence flags it would be compared with. Will and Torkel own the final matched comparator and observation-law choices. [Training profiles #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Run with the staged release after verifying its `weekly.csv` pin. NumPy 2.3.5 and SciPy 1.17.0 produced the published receipt. In the July–June output, `held_year` is the season's starting year.

```sh
python3 -B scripts/compare_pilot_calendar_pcr_concentration.py "$PILOT_BUNDLE" --july-june
```

The JSON repeated byte for byte with SHA-256 `c4154a9f8ea064cd4d68655c2c2209340932fc0670b16d32bc8db41cff7934e3`. The original calendar-year command reproduced its previous digest `b3b2ebe674b86bdddbe7badc2a879f10a569264f1fe386d46b2288f946e6ecac`. Independent date containment, Newton logistic fitting, and log-gamma scores reproduced the three sets of held keys, all chosen grid concentrations, all 36 held-score totals within `4.75e-4` log units, and all 36 marginal 95% coverage counts. A log-scale bounded search with the same fixed probabilities supplied the continuous check. Substituting all held positives left the training grid and held probabilities unchanged in all 12 fits. [Release verification](../data/README.md#receiving-check-for-the-four-location-pilot)
