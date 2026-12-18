# Japan reporting-dispersion benchmark on ten fresh draws

Synthetic. Neither ten-draw sweep crossed the 6.14-log-unit benchmark. Under the Japan NB2 shape shift, linear weather won two of 40 location comparisons, both in Hokkaido. Its gains were +3.40 in draw 4 and +5.92 in draw 10. Harmonics won all 40 unshifted comparisons. All ten model pairs in each scenario met the gradient cutoff. The original shifted batch had one crossing, +12.39 in Hokkaido. These small sweeps show how the largest observed gain changes with the generator seed. [First run](2026-12-17_will_japan_nb2_dispersion_null.md) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Scenario | Location | Harmonic wins | Linear wins | Median linear gain | Gain range | Gains above 6.14 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Shifted | Hokkaido | 8 | 2 | −5.03 | −9.66 to +5.92 | 0 |
| Shifted | Okinawa | 10 | 0 | −11.79 | −20.55 to −0.59 | 0 |
| Shifted | HHS Region 1 | 10 | 0 | −18.43 | −22.08 to −14.38 | 0 |
| Shifted | HHS Region 5 | 10 | 0 | −23.96 | −27.42 to −10.75 | 0 |
| Unshifted | Hokkaido | 10 | 0 | −19.15 | −23.39 to −10.55 | 0 |
| Unshifted | Okinawa | 10 | 0 | −25.61 | −30.06 to −20.53 | 0 |
| Unshifted | HHS Region 1 | 10 | 0 | −14.89 | −23.75 to −10.77 | 0 |
| Unshifted | HHS Region 5 | 10 | 0 | −25.52 | −34.95 to −5.96 | 0 |

The gain is linear weather minus harmonics, in log units. Across both scenarios, the highest selected gradients were `9.77e-5` for harmonics and `2.32e-6` for linear weather.

## Design and checks

The replication advances the M4 freeze proposal’s score-interpretation item. It uses ten new draws per scenario from the original four-location harmonic fit with seed `202612181`. The shifted generator lowers Japan’s NB2 shape from `8.697809862578271` to `3.7188401909273883` for native weeks starting on or after 1 July 2016. This affects 25 training weeks and 52 tuning weeks per prefecture. Expected reports, exposures and the US observation law stay fixed. The unshifted control keeps the teacher’s shape throughout. Both models score 52 common complete 2017-equivalent weeks per location. [First run and design](2026-12-17_will_japan_nb2_dispersion_null.md) · [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Each refit uses the original eight starts, optimizer seed `20261209`, zero weather lag and an opening prehistory cap of `0.02`. A pair qualifies when both selected maximum absolute gradients are at most `1e-4`. The comparisons are paired across models within each draw. Both scenarios use the same observation design and starting generator seed, and a change in shape can change which random numbers the sampler consumes. Compare the scenario summaries descriptively. This check ends with these two ten-draw sweeps. Both owners decide how to interpret the benchmark. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The five sampler checks, 43 scenario-generation assertions and 88 recovery-refit assertions passed. The generated scenarios had the same 10,380 week keys and exposures. Refits and scores use synthetic outcomes from the 2013–2017 design.

## Reproduction

Use Julia 1.12.6 and the isolated training and tuning exports, demography, weather and 24-start harmonic fit specified in the [first run’s recipe](2026-12-17_will_japan_nb2_dispersion_null.md#reproduction). Run its scratch setup and five sampler checks in this checkout. Set `REPLICATION_OUTPUT` to a fresh directory under `results/pilot_recovery_nb2_replication/`. The run uses the same unmodified fit code for both scenarios.

```sh
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
for scenario in japan_nb2_dispersion_shift fitted; do
  OUTPUT="$REPLICATION_OUTPUT/$scenario"
  mkdir -p "$OUTPUT/refits"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/scratch_nb2_scenarios.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$HARMONIC_FIT" "$OUTPUT/scenario" "$scenario" 202612181 10 || exit 1
  for draw in 1 2 3 4 5 6 7 8 9 10; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
      scripts/scratch_nb2_null_refit.jl --retained-observations \
      "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
      "$OUTPUT/scenario" "$OUTPUT/refits/replicate-$draw" "$draw" || exit 1
  done
done
```

Run the [original paired-score aggregation](2026-12-17_will_japan_nb2_dispersion_null.md#reproduction) separately with `OUTPUT` set to each scenario directory. Each run record pins the scenario and input digests and gives the selected and per-start fit diagnostics. The shifted synthetic weekly table has SHA-256 `fff2f7d907eb0eac5445e4e1b958478b23d0ad49b66137ae174aada6edb1c412`. The unshifted table has SHA-256 `b63affc8a9be0f591dd149aa122d7f16468f6db7c670cce6a3894e6cc587f516`. The paired score tables have SHA-256 `b8bb88f0928e0f7a3d1f5e9717a88de19ffd1af6d757b91664902b54259735bc` for the shifted run and `d634595c61ed10b43659a1fe22d3930c33ed31c54e52e4744d9b262ea2e2c026` for the unshifted run.

This handoff is stacked on the [first NB2 dispersion-shift result](https://github.com/will-s-hart/rsv-seasonality/commit/724e4f026c8bd54da1c173899d13967f29a817b4).

Run: 2026-12-18 01:00
