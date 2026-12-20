# The 2017 temporal rankings after refitting at common dispersion

Empirical. Hokkaido’s 132.53-log-unit linear-weather lead with model-specific dispersion becomes a harmonic lead of 18.09 at the higher fitted Japan NB2 shape and a linear lead of 4.79 at the lower shape. Okinawa has the same change in ranking across the two shapes, with much smaller gaps. In both US regions, linear weather keeps a positive lead at both shared PCR concentrations. These sensitivities inform the observation-law and score choices in the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Paired tuning scores

The gain is linear weather minus location-specific harmonics in total log predictive mass on 52 matched complete native weeks per location. Each location’s two shared dispersion values are the values the two original models estimated in training. At each value, the comparison reuses the fit that supplied it and refits the other model with that dispersion fixed. The other observation family keeps an estimated dispersion. The fixed-forecast columns show #451’s comparison, which applied each common value to the two original forecasts without refitting. [Original temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Fixed-forecast comparison](2026-12-17_will_temporal_common_dispersion.md)

| Location | Each model’s own dispersion | Common value from harmonics | Fixed forecasts | After refit | Common value from linear | Fixed forecasts | After refit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | +132.53 | 8.698 | −8.13 | −18.09 | 3.719 | −3.27 | +4.79 |
| Okinawa | +5.94 | 8.698 | −1.78 | −0.41 | 3.719 | +1.68 | +1.48 |
| HHS Region 1 | +48.76 | 175.474 | +13.83 | +12.54 | 84.044 | +15.14 | +10.97 |
| HHS Region 5 | +21.91 | 175.474 | +16.45 | +11.95 | 84.044 | +14.39 | +8.30 |

For Hokkaido, refitting at the lower shape moves the fixed-forecast comparison across zero. For both US regions, refitting at either concentration reduces the linear lead further. The model-specific scores compare complete predictive distributions. The shared-dispersion sensitivities show how those rankings depend on the observation law and the re-estimated mean trajectories in this tuning year.

## Fitting and checks

The four constrained fits use the same 830 complete 2013–2016 training weeks as the original comparison. Both experiments retain the site offset, baseline screen, zero-day lag, `0.02` opening prehistory cap, seed `20261209`, and the 1,000-iteration initial budget. Linear uses eight seeded starts and harmonics uses 24. The US concentration experiment also starts the optimizer from the original fitted parameters with the alternate concentration applied. At concentration 84.044, that feasible harmonic start already beats the best seeded endpoint by 8.83 training log-likelihood units. Optimizing from it improves on the seeded endpoint by 13.04. The two linear endpoints agree within `2e-12` log units. Selection uses training likelihood and the gradient cutoff.

| Selected constrained fit | Training log likelihood | Maximum absolute gradient |
| --- | ---: | ---: |
| Linear at Japan shape 8.698, seeded | −3395.56 | `2.26e-7` |
| Harmonics at Japan shape 3.719, seeded | −3114.83 | `5.20e-5` |
| Linear at US concentration 175.474, seeded | −3372.66 | `4.35e-6` |
| Harmonics at US concentration 84.044, warm start | −3080.93 | `1.04e-8` |

The producing checks reconstruct both original training objectives. The largest directional derivative discrepancy against centered finite differences is `2.81e-6` for the Japan experiment and `2.27e-6` for the US experiment. All four selected constrained fits pass `1e-4`. The paired scoring runs reconstruct their training likelihoods and match the native-week keys. For this report, reaggregating the saved weekly scores gave the location totals to within `1e-9` log units and checked that the dates were in 2017. The Japan shape result uses the seeded endpoints. The training-gradient criterion measures stationarity, and the US harmonic comparison shows why the selected endpoint can still depend on its start.

## Reproduction

Use Julia 1.12.6 with the pinned pilot-profile environment. The two producing recipes include the exact checkout, temporary patch, checks, fit and scoring commands. Both use the separate all-location training and tuning exports from #432, the saved temporal pair and the staged daily inputs. The Japan commands select the seeded endpoints. The US commands run the seeded and saved-point starts and score the selected endpoints. [Japan fixed-shape recipe](https://github.com/will-s-hart/rsv-seasonality/blob/30f34f2d2d82c70e6ff343a759c42e9b98b9328f/reports/2026-12-17_will_japan_common_shape_refits.md#reproduction) · [US fixed-concentration recipe](https://github.com/will-s-hart/rsv-seasonality/blob/16344097a4477074dfff875c1d2891873553a97a/reports/2026-12-18_will_us_common_concentration_refits.md#reproduction) · [Isolated exports and saved fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

After following those recipes, set `JAPAN_OUTPUT` and `US_OUTPUT` to their output directories. This command recomputes the constrained gains from the reported native-week masses.

```sh
for score_file in \
  "$JAPAN_OUTPUT/harmonic-shape-scores/weeks.csv" \
  "$JAPAN_OUTPUT/linear-shape-scores/weeks.csv" \
  "$US_OUTPUT/harmonic-concentration-scores/weeks.csv" \
  "$US_OUTPUT/linear-concentration-scores/weeks.csv"; do
  printf '\n%s\n' "${score_file%/weeks.csv}"
  awk -F, 'NR == 1 { next }
    $1 == 1 { harmonic[$2, $3, $4] = $5 }
    $1 == 2 {
      gain[$2] += $5 - harmonic[$2, $3, $4]
      weeks[$2]++
    }
    END { for (location in gain) printf "%s %d %+.5f\n", location, weeks[location], gain[location] }' \
    "$score_file" | sort
done
```

The work stops at the two training-estimated dispersion values per family and one tuning year. The M4 proposal uses the model-specific dispersion scores for production. [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)
