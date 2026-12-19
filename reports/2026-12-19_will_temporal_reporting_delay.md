# 2017 temporal scores with a two-day reporting-delay shift

Moving the Japan and US infection-to-report distributions two days later preserved all four 2017 rankings after refitting. The linear lead widened from +132.53 to +160.67 log units in Hokkaido. Its harmonic score fell by 23.76 and its linear score rose by 4.39. Each of the other three margins moved by less than half a log unit. [Original temporal results](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Harmonics, +2 days | Linear weather, +2 days | Linear gain, +2 days | Linear gain, original |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | −552.61 | −391.94 | +160.67 | +132.53 |
| Okinawa | −222.95 | −217.41 | +5.54 | +5.94 |
| HHS Region 1 | −264.11 | −215.77 | +48.34 | +48.76 |
| HHS Region 5 | −291.19 | −269.47 | +21.72 | +21.91 |

## Design

This empirical sensitivity supports the temporal score interpretation in the M4 freeze proposal. Work stops at the matched 2017 temporal comparison. In the shifted arm each infection-to-report mass is assigned to a lag two days later, adding zero mass at lags 0 and 1. Both arms use the configured generation and recovery kernels, zero-day weather lag, baseline screen, Japan NB2 sentinel-site offsets and US beta-binomial PCR with reported-test exposures. Each model refits all of its parameters on the 830 complete 2013–2016 native weeks, using its 24 harmonic or eight linear seeded starts and the P8 maximum-gradient cutoff of `1e-4`. Each fit advances its daily state into 2017 and scores the same 52 complete weeks at each location. [M4 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [P8](../notes/decisions.md#provisional-defaults-before-the-freeze)

At fixed fitted parameters, the shifted kernel moved daily expected reports exactly two days later over their shared calendar days for both models at all four locations, with identical simulated renewal trajectories. Weekly means used each original native week’s daily reports and, for Japan, its sentinel-site count. The ranking comparison allows refitted dynamics and dispersions to respond to the imposed delay.

The selected shifted fits met P8 with maximum absolute gradients of `7.16e-5` for harmonics and `5.19e-8` for linear weather. The training log likelihoods were −3049.87 and −3339.03. Before the final selected-fit polish, 15 of 24 harmonic starts and zero of eight linear starts met P8. The three best per-start objectives spanned 24.36 and `4.45e-7` log units, respectively.

The unshifted replay at the same commit and Julia version also passed P8. Its 2017 location scores reproduced #432 to within `3.13e-6` log units. The replay and shifted refits used identical input digests, generation and recovery masses, and week keys. The recorded shifted report kernels consist of the two leading zeros followed by exactly the original masses from the same-runtime replay.

## Reproduction

Use Julia 1.12.7 with the pinned pilot-profile environment. Set `REPLAY` to an unused absolute worktree path and `OUTPUT` to a new absolute output directory. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned daily inputs and `TRAINING_CSV` and `TUNING_CSV` to the separate baseline-screened all-location exports from #432. Set `RSV_JULIA` to the Julia executable. [Baseline fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

```sh
git worktree add --detach "$REPLAY" 4539b97e69cab783a2ae9b3dc885127afc3b7021
cd "$REPLAY"
mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1

fit_and_score() {
  for model in harmonic linear; do
    "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
      scripts/pilot_training_fit.jl --retained-observations \
      "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$REGIONAL_WEATHER" "$1/$model" \
      --config "configs/m4/$model-temporal.toml"
  done
  "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$1/tuning" \
    --config configs/m4/score-temporal.toml "$1/harmonic" "$1/linear"
}

fit_and_score "$OUTPUT/control"
git apply --unidiff-zero <<'PATCH'
diff --git a/scripts/pilot_training_profile.jl b/scripts/pilot_training_profile.jl
index eb887c3..dba4f85 100644
--- a/scripts/pilot_training_profile.jl
+++ b/scripts/pilot_training_profile.jl
@@ -29,2 +29,10 @@ const MODEL = RenewalModel(discretize_delay(erlang_cdf(8, 7.0), 21; first_lag=1)
-const DELAYS = (japan=discretize_delay(erlang_cdf(4, 5.5), 25),
-                us=discretize_delay(erlang_cdf(4, 6.5), 30))
+function delay_reports_two_days(delay)
+    mass = vcat(0.0, 0.0, delay.mass)
+    shifted = DiscreteDelay(mass; first_lag=delay.first_lag)
+    # Preserve the original masses exactly after the constructor validates them.
+    copyto!(shifted.mass, mass)
+    return shifted
+end
+
+const DELAYS = (japan=delay_reports_two_days(discretize_delay(erlang_cdf(4, 5.5), 25)),
+                us=delay_reports_two_days(discretize_delay(erlang_cdf(4, 6.5), 30)))
PATCH
fit_and_score "$OUTPUT"
```

The shifted `harmonic/run.toml` and `linear/run.toml` record both zero-padded masses and each start’s objective and maximum gradient. Subtract fit 1’s tuning scores from fit 2’s at each location in `tuning/locations.csv`. The tuning scorer verifies that both fits use the same observed weeks and reproduces each fitted training likelihood before writing weekly scores.
