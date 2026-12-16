# Harmonic recovery at the proposed temporal optimization budget

The paired 24-start harmonic and eight-start linear comparisons yielded a descriptive local promotion benchmark of **6.14 log units** across 20 synthetic null draws. The largest qualifying linear gain was +6.137178 on Japan reporting shift draw 3 in Hokkaido. The eight-start harmonic benchmark on the same draw set was 6.14. Each location was scored on 52 complete 2017-equivalent weeks. [M3 recovery](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather) · [M4 proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

This comparison combines 17 new 24-start refits with the three earlier refits. The number of draws meeting the selected-gradient threshold fell from 19 to 17. The largest absolute change in linear gain was `1.55e-06` log units on Japan reporting shift draw 9 in HHS Region 5. The same model led all 68 location–draw comparisons that qualified under both budgets.

## Paired results

| Scenario | Paired draws | Qualified draws, 8 → 24 harmonic starts | Linear wins, 8 → 24 | Largest qualifying gain, 8 → 24 |
| --- | ---: | ---: | ---: | ---: |
| Harmonic null | 10 | 9 → 7 | 1 of 36 → 1 of 28 | +4.911886 → +4.911886 |
| Japan reporting shift | 10 | 10 → 10 | 2 of 40 → 2 of 40 | +6.137177 → +6.137178 |

Across all returned draws, the largest local gain was +6.137177 on Japan reporting shift draw 3 in Hokkaido at eight harmonic starts and +6.137178 on Japan reporting shift draw 3 in Hokkaido at 24. The same model led all 80 returned location–draw comparisons.

The original first eight harmonic start objectives reproduced exactly for every draw. The best-three objective spread had medians of 2.25039e-08 and 3.53339e-10 log units and maxima of 16.2975 and 16.2975 at eight and 24 starts, respectively.

The following draws exceeded the selected-gradient threshold under at least one budget.

| Draw | Harmonic maximum gradient, 8 → 24 starts | Linear maximum gradient, 8 starts | Lowest-objective harmonic start before final polish, 8 → 24 | Qualified, 8 → 24 |
| --- | ---: | ---: | ---: | --- |
| Harmonic null draw 2 | `1.34e-05` → `0.000221` | `1.8e-08` | 1 → 10 | yes → no |
| Harmonic null draw 8 | `1.74e-05` → `0.000119` | `8.23e-08` | 8 → 12 | yes → no |
| Harmonic null draw 10 | `0.000279` → `0.000279` | `6.89e-08` | 1 → 1 | no → no |

An added start had the lowest pre-polish objective in 14 draws.

| Scenario | Draw → selected start before final polish |
| --- | --- |
| Harmonic null | 1 → 16, 2 → 10, 4 → 13, 5 → 12, 7 → 12, 8 → 12, 9 → 18 |
| Japan reporting shift | 1 → 19, 2 → 13, 3 → 21, 5 → 10, 7 → 23, 8 → 12, 9 → 16 |

On Harmonic null draw 2, the added start improved the best pre-polish objective by `4.55e-13` log units. The final objective changed by `-1.82e-12` log units.

On Harmonic null draw 8, the added start improved the best pre-polish objective by `2.73e-12` log units. The final objective changed by `+8.64e-12` log units.

The benchmark describes the sampled scenarios and draw count. Torkel owns any change to the optimizer’s fit selection. Will and Torkel decide freeze approval together.

## Design

These refits extend the [targeted sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/261d1da117c1aa7db5e201481f6470a397616f3b/Reports/2026-12-15_will_pilot_harmonic_null_start_sensitivity.md) to the other synthetic draws from the fitted harmonic null and Japan reporting-shift scenarios. The [M4 proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) uses 24 harmonic starts in the temporal comparison and eight linear starts. This test matches that budget in the synthetic calibration for the descriptive local promotion threshold. The earlier three 24-start harmonic refits and the original eight-start harmonic and linear results are retained. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Original refits](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The retained exports provide the native calendar and exposures. The refits use the simulated counts from each scenario. Training uses complete 2013–2016-equivalent weeks. Each location contributes 52 complete 2017-equivalent weeks. The Japan NB2 site offset, US beta-binomial law, baseline screen, zero lag, opening cap, seed and per-start iteration budget match the original refits. Linear gain is the eight-start linear log score minus the harmonic log score, evaluated separately in each location. A draw qualifies at a given budget if the harmonic and linear fits both have a maximum absolute gradient of at most `1e-4`. Winner changes compare draws that qualify under both budgets.

## Reproduction

Use the pinned Julia 1.12.6 environment, the refit implementation at `8fb8b17` and the saved harmonic-null and Japan reporting-shift scenarios. Supply training and tuning design exports matching the scenarios’ native weeks and exposures. The isolated synthetic exports can use counts from any one matching draw because the refit substitutes each requested draw’s counts. For each extension draw, set `REPLICATE` to its number and set `SCENARIO_DIR` to its scenario. The refit validates the scenario digest and the native exposures, checks population balance and checks the fixed-fit likelihood against the training objective.

```sh
sed -e "s/^first_replicate = 1$/first_replicate = $REPLICATE/" \
    -e "s/^last_replicate = 10$/last_replicate = $REPLICATE/" \
    configs/m4/recovery-harmonic-24-start-refits.toml > "$DRAW_CONFIG"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SCENARIO_DIR" "$NEW_OUTPUT" --config "$DRAW_CONFIG"
```

Join the original and new `locations.csv` records by scenario, draw and location. Compare the saved linear `tuning_log_score` to the original and wider-search harmonic `tuning_log_score`. Apply the qualification rule using the corresponding `training_gradient_maximum`. Round the largest qualifying local gain up to the hundredth of a log unit for the descriptive benchmark. The run records include all start objectives and selected gradients.

`make check` passed on Julia 1.11.2. `make test-profile` passed on the pinned Julia 1.12.6, including the new harmonic-only configuration fixture. `make docs` and `git diff --check` passed.

Run: 2026-12-16 01:00
