# The M4 score benchmark under a US PCR reporting shift

Linear weather won two of 40 location comparisons under the synthetic harmonic null. Both wins were in HHS Region 1. The gains were +3.87 and +5.35 log units in draws 5 and 7. Zero of ten draws exceeded the 6.14-log-unit benchmark at any location. [Benchmark and original nulls](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Synthetic 2017-equivalent scores

All 20 selected fits met the gradient cutoff. The largest selected gradients were `9.75e-5` for harmonics and `8.31e-6` for linear weather. Gains are the linear score minus the harmonic score over the same 52 complete native weeks per location and draw.

| Location | Harmonic wins | Linear wins | Median gain | Gain range | Gains above 6.14 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 10 | 0 | −19.09 | −23.41 to −16.24 | 0 |
| Okinawa | 10 | 0 | −26.11 | −33.39 to −19.71 | 0 |
| HHS Region 1 | 8 | 2 | −4.87 | −11.22 to +5.35 | 0 |
| HHS Region 5 | 10 | 0 | −19.64 | −31.03 to −8.04 | 0 |

## Design

This synthetic sensitivity advances the M4 score and promotion checklist by testing a shift in the US observation process. The generating trajectory is the 24-start temporal harmonic fit from #432. Its January 2013 through December 2016 training maximum absolute gradient was `5.81e-5`. Each draw uses the same pilot weather, demography and weekly exposures. The generator divides US PCR positive-to-background odds by 1.5 for native weeks beginning on or after 1 July 2016. The first affected weeks begin 3 July. The shift covers 26 training and 52 tuning weeks per US region, with PCR concentration fixed at 175.474 and the original Japan NB2 law. [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [M4 score proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

The seed `202612173` produces ten draws of 830 training and 208 tuning counts. Each harmonic and zero-lag linear fit uses eight starts with optimizer seed `20261209`, time-invariant reporting scales and dispersion, and a 0.02 opening prehistory cap. Both models score the same 52 synthetic 2017 weeks at each location. A pair qualifies when both selected fits meet the `1e-4` maximum absolute gradient cutoff. Positive gains favor linear weather. The benchmark comparison uses gains strictly above 6.14. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The experiment uses one shift date, direction and magnitude and ten synthetic draws from one harmonic generating fit. The seed and fitted teacher differ from the earlier Japan reporting-shift experiment, so the benchmark comparison also reflects draw and teacher variation. The ten draws give a descriptive comparison for this one observation shift. The inputs include isolated training and tuning outcomes only.

## Reproduce

Use Julia 1.12.6 with the pinned pilot-profile project. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged flat-extrapolation demography and pinned regional weather. Set `TRAINING_CSV` and `TUNING_CSV` to the baseline-screened four-location exports from #432. Set `HARMONIC_FIT` to that command's temporal harmonic fit and `SENSITIVITY_DIR` to a new output directory. The teacher's `run.toml` SHA-256 is `a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc`. The `parameters.toml` SHA-256 is `9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2`. [Fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_scenarios.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$SENSITIVITY_DIR/scenario" us_pcr_odds_shift 202612173 10

for draw in 1 2 3 4 5 6 7 8 9 10; do
  RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_null_refit.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$SENSITIVITY_DIR/scenario" "$SENSITIVITY_DIR/refits/replicate-$draw" "$draw" || exit 1
done
```

The scenario writes the synthetic weekly table and generator settings. Each refit writes `locations.csv` with both tuning scores and `run.toml` with the optimizer settings, objective and gradient for every start. The synthetic weekly table has SHA-256 `57d637ffccbb4b6ddc4743414d81ab4f39cd8abb44fbdfdce05ca6122f7556b5`. Subtract the harmonic `tuning_log_score` from the linear score within each replicate and location, then count the wins and benchmark crossings on the qualified pairs. The generating and refitting code is at `9364f220ff4e53ec7fd872ccd214189eace2edae`.

The Julia 1.11.2 package checks and Julia 1.12.6 profile suite passed. Five sampler checks cover the original Japan law, the US cutoff, the post-cutoff odds transform and both probability boundaries. The profile fixture generates the scenario from isolated inputs and refits both simple comparators. Documentation and diff checks passed.
