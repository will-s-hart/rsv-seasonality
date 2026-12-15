**Work in progress**

# Country-mixed recovery on pilot weather

The country-mixed refit beat harmonics by 9.14 tuning log units in Hokkaido on the first Japan reporting-shift draw, even though the generating weather response was zero. Harmonics still won at the other three locations and all four harmonic-null comparisons. On the shared-teacher draw, the mixed fit won in Okinawa by 1.44 log units over shared neural, while shared neural recovered the generating weather response more closely at all four locations. [Four-unit positive control](https://github.com/will-s-hart/rsv-seasonality/blob/9aa1aff6a1c91dee2bb0125d67095f3c1e87d3ce/Reports/2026-12-15_will_pilot_four_unit_recovery.md)

This advances M3's per-location tuning win counts and supported-weather response comparisons. The secondary country-mixed model uses four hidden units, common L2 of 0.1, and deviation L2 of 0.4. The handoff stops at the completed paired refits. The first matched draw from each scenario is complete, and all 12 selected fits pass the gradient criterion. More draws are needed to estimate win frequencies and the size of false weather gains with useful precision. [M3 plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather) · [Country-mixed specification](https://github.com/will-s-hart/rsv-seasonality/pull/410)

## Synthetic shared-teacher draw 1

All four selected fits met the maximum absolute gradient criterion of `1e-4`. The country-mixed fit reached `7.53e-5`. Two of its eight initial starts met the threshold, and the three best initial objectives spanned 27.21 units before selected-fit polish. Each score gain is evaluated within a location on 52 common native weeks.

| Location | Tuning winner | Mixed log score | Mixed gain vs best simple | Mixed gain vs shared | Mixed RMSE | Shared RMSE |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Shared neural | −255.612 | +36.85 | −1.16 | 0.0449 | 0.0325 |
| Okinawa | Country-mixed | −183.485 | +12.41 | +1.44 | 0.0364 | 0.0339 |
| HHS Region 1 | Shared neural | −168.927 | +0.65 | −0.94 | 0.0590 | 0.0339 |
| HHS Region 5 | Harmonics | −237.760 | −5.68 | −0.19 | 0.0561 | 0.0324 |

## Synthetic harmonic-null draw 1

All four selected fits met the gradient threshold. The country-mixed maximum absolute gradient was `6.56e-5`. None of its eight initial starts passed before selected-fit polish, and its best-three initial objective spread was 5.95 units. The generating weather response is zero. The standard deviations below measure the size of the fitted weather response after centering within each location.

| Location | Tuning winner | Mixed log score | Mixed gain vs best simple | Mixed gain vs shared | Mixed response SD | Shared response SD |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Harmonics | −255.912 | −5.09 | +34.41 | 0.1543 | 0.1225 |
| Okinawa | Harmonics | −205.721 | −27.44 | −19.27 | 0.1104 | 0.2236 |
| HHS Region 1 | Harmonics | −144.696 | −16.93 | −10.81 | 0.2515 | 0.2293 |
| HHS Region 5 | Harmonics | −240.728 | −5.70 | +1.24 | 0.1859 | 0.1762 |

## Synthetic Japan reporting-shift draw 1

The generator uses harmonic forcing and multiplies expected Japanese reports by 1.5 for weeks starting on or after 1 July 2016. The mixed fit's Hokkaido gain occurred without any generating weather effect and did not extend to either US region. The country-mixed maximum absolute gradient was `3.45e-7`. None of its eight initial starts met the threshold before selected-fit polish. The three best initial objectives spanned 3.43 units. [Scenario construction](https://github.com/will-s-hart/rsv-seasonality/pull/406)

| Location | Tuning winner | Mixed log score | Mixed gain vs best simple | Mixed gain vs shared | Mixed response SD | Shared response SD |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Country-mixed | −278.090 | +9.14 | +11.42 | 0.1584 | 0.1010 |
| Okinawa | Harmonics | −291.298 | −71.43 | −61.47 | 0.1282 | 0.1587 |
| HHS Region 1 | Harmonics | −161.312 | −20.03 | −12.31 | 0.2562 | 0.1531 |
| HHS Region 5 | Harmonics | −246.422 | −11.65 | −4.33 | 0.1986 | 0.1213 |

## Methods and reproduction

Refits use the provisional pilot design with eight seeded starts and zero weather lag. Japan uses NB2 with the sentinel-site offset and the US uses beta-binomial PCR. The score sums fixed-parameter log predictive mass on the same 52 complete synthetic 2017 weeks per location after fitting to complete 2013–2016 weeks. RMSE compares the fitted and generating log transmission responses after centering each response within location on 1,461 observed training-weather days. The null response SD equals the centered error against zero.

Use Julia 1.12.6 with the pinned pilot environment and pre-staged panel and regional weather. Set `FOUR_UNIT_TEACHER` to the saved shared four-unit fit at L2 0.1 and `POSITIVE_SCENARIOS` to the scenario generated from that fit with seed `202612144`. Set `HARMONIC_NULL_SCENARIOS` and `REPORTING_SHIFT_SCENARIOS` to the directories generated with seeds `202612141` and `202612142`, respectively. Run the refit at [`0333101`](https://github.com/will-s-hart/rsv-seasonality/commit/03331018151e39266276489fa55631f4bb6cfc8d) or on this branch. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/409)

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$POSITIVE_SCENARIOS" "$OUT/positive-1" 1 \
  --country-mixed 4 0.1 0.4 --teacher "$FOUR_UNIT_TEACHER"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$HARMONIC_NULL_SCENARIOS" "$OUT/harmonic-null-1" 1 --country-mixed 4 0.1 0.4
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$REPORTING_SHIFT_SCENARIOS" "$OUT/reporting-shift-1" 1 --country-mixed 4 0.1 0.4
```

Compare `locations.csv` with the other three fits by replicate and location. The run records agree on the scenario seed and weekly synthetic digest, native training and tuning periods, exposures, and weather scaling. The runner checks synthetic exposure identity, population balance, and agreement between the refit objective and the fixed-parameter training score after penalty. [Harmonic and linear null refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Shared null refits](2026-12-14_will_pilot_shared_neural_null.md) · [Positive-control fit commands](https://github.com/will-s-hart/rsv-seasonality/blob/9aa1aff6a1c91dee2bb0125d67095f3c1e87d3ce/Reports/2026-12-15_will_pilot_four_unit_recovery.md)
