# Okinawa transfer scores and daily forcing on pilot weather

Synthetic. Harmonics won all 2,000 blind and calibrated Okinawa redraws per training draw. Shared neural had the smallest daily forcing error on all three draws and qualified for calibration on one. On that draw, its mean calibrated score was 205.19 log units below harmonics. This comparison informs interpretation of the blind and calibrated score and eligibility in the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Okinawa results

The table shows mean sums of weekly log predictive mass and the number of wins out of 2,000 redraws. It uses the same set of qualified candidates in both modes.

| Draw | Model | Daily forcing RMSE | Mean blind score | Mean calibrated score | Blind wins | Calibrated wins |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Harmonics | 0.33705 | −1,496.12 | −460.60 | 2,000 | 2,000 |
| 1 | Linear weather | 0.34613 | −2,789.91 | −551.73 | 0 | 0 |
| 1 | Shared neural | — | — | Unavailable | — | — |
| 2 | Harmonics | 0.36004 | −1,413.21 | −453.99 | 2,000 | 2,000 |
| 2 | Linear weather | 0.35214 | −2,956.90 | −579.67 | 0 | 0 |
| 2 | Shared neural | 0.32045 | −2,122.65 | −659.17 | 0 | 0 |
| 3 | Harmonics | 0.34937 | −1,430.66 | −457.70 | 2,000 | 2,000 |
| 3 | Linear weather | 0.34706 | −2,841.29 | −569.65 | 0 | 0 |
| 3 | Shared neural | — | — | Unavailable | — | — |

All nine refits passed the gradient cutoff. The shared-neural fits on draws 1 and 3 had maximum absolute gradients of `7.69e-6` and `5.54e-5`, respectively, and had no interior NB2 calibration root. In the blind replay with all three candidates, shared neural had forcing RMSE 0.11622 and mean score −2,844.61 on draw 1, and RMSE 0.11833 and mean score −3,730.33 on draw 3. It had zero wins in both draws. The harmonic and linear blind means and wins in the table carry over to the full blind ranking.

On draw 2 the shared-neural refit selected start 5 of 8, with a penalised training objective of 2375.0245850858 and a maximum absolute gradient of `9.01e-5`. It was the only start to pass the gradient cutoff. Start 2 was within `8e-11` in objective and had a maximum absolute gradient of `4.57e-3`. The selected fit’s forcing error and both scores match the independent review’s Julia 1.12.6 and 1.12.7 refits at the reported precision. The original draw-2 row could not be tied to saved fitted parameters. The reported estimates use the three recorded refits, including the revised draw-3 shared-neural forcing error and blind score. The forcing comparisons are conditional on the selected endpoints. [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/475#issuecomment-7851067504)

Okinawa and Region 5 gave different calibrated rankings under the same generating response. The transferred distributions depend on the donor’s fitted dynamics and dispersion as well as the forcing. A mean multiplier changes their level while preserving the timing of the daily trajectory. [Region 5 results](2026-12-18_will_pilot_weather_transfer_forcing.md)

## Design

We selected Okinawa as the single target in advance because the empirical 2017 comparison reversed after calibration. Hokkaido donates its fitted opening, transmission, reporting and dispersion parameters. Okinawa supplies its own weather, demography, calendar and sentinel-site exposure. The synthetic teacher is the same fitted four-unit shared neural model with L2 0.1 used for the Region 5 experiment. It generates reports on the pinned pilot design for Japan with NB2 shape 9.891 and for the US with beta-binomial concentration 108.446. The three predetermined training draws use the Region 5 experiment’s seeds. [Empirical reversal](https://github.com/will-s-hart/rsv-seasonality/pull/448) · [Region 5 experiment and teacher](2026-12-18_will_pilot_weather_transfer_forcing.md)

Each candidate fits 623 complete 2013–2016 weeks from Hokkaido and HHS Regions 1 and 5. Harmonics, zero-lag linear weather and zero-lag shared neural weather each use eight starts with the Okinawa fold settings. Shared neural uses four units and L2 0.1. Calibration multiplies each candidate’s NB2 means by one scale fitted on the 207 complete synthetic Okinawa training weeks. The NB2 shape stays fixed at the donor fit’s estimate. The matched comparison follows the Region 5 experiment. Both modes use candidates with a maximum absolute training gradient at most `1e-4` and an interior calibration root in log-scale bounds `(-4, 4)`. The separate blind ranking includes each candidate that passes the gradient criterion. The freeze proposal keeps an eligible blind comparison when calibration is unavailable. [Fit and prediction code](../scripts/synthetic_transfer_pooling.jl) · [Calibration configuration](../configs/frozen/calibration-okinawa.toml) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Each training draw uses 2,000 matched redraws of the 52 complete Monday–Sunday weeks wholly within 2017. Within a redraw, all candidates and both scoring modes receive the same synthetic weekly counts. The fits and multipliers stay fixed. The score sums weekly log predictive masses. Each win is the highest score among eligible candidates for that redraw. Daily forcing error is the RMSE between the model and teacher contributions to log reproduction, centring each separately over the same 364 scored days. Harmonic forcing includes the annual and semiannual terms. [Score resampling](../scripts/synthetic_transfer_summary.jl)

The run checked population balance, the selected penalised training objective, native observation keys, the calibration likelihood and cached score sums against direct likelihood sums. The fixed-fit blind replay reproduced all nine refit single-sample blind scores within `1e-8` and the seven matched blind means and win counts exactly. All 149 transfer, 227 paired calibration and 272 same-country blind prediction assertions passed, along with documentation, diff and reproduction shell checks.

These results cover one target, three training draws and one generating fit through 2017. The redraws measure weekly reporting noise conditional on each fit. Forcing error describes the response along Okinawa’s weather history.

## Reproduction

Use Julia 1.12.7 and the pinned profile environment in the #475 checkout. The refits ran at `e021b3e` with the fit code and configuration from `d7555abc`, the #466 head that includes the #471 transfer code. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs, `TRAINING` and `TUNING` to the isolated all-location baseline exports for 2013–2016 and 2017, and `TEACHER` to the four-unit shared-neural fit directory. Set `OUTPUT` to a fresh scratch directory. The command reuses #466’s adapter and its input pins. It replaces the staged counts with zero before constructing the pilot exposure design and draws fresh synthetic counts with the saved seeds. [Region 5 reproduction and input pins](2026-12-18_will_pilot_weather_transfer_forcing.md#reproduction) · [Parent experiment](https://github.com/will-s-hart/rsv-seasonality/pull/466) · [Transfer code](https://github.com/will-s-hart/rsv-seasonality/pull/471)

<details>
<summary>Fit and score the three Okinawa draws</summary>

```sh
set -eu
mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
sed -n '/^include(joinpath(pwd()/,/^JULIA$/p' \
  reports/2026-12-18_will_pilot_weather_transfer_forcing.md |
  sed '$d' > "$OUTPUT/transfer.jl"
patch --batch "$OUTPUT/transfer.jl" <<'PATCH'
--- transfer.jl
+++ transfer.jl
@@ -4 +4 @@
-const TARGET = "hhs5"
+const TARGET = "JP-47"
@@ -61,2 +61,2 @@
-@assert fold.donor == "hhs1" && [row.id for row in fold.retained] == ["JP-01", "JP-47", "hhs1"]
-calibration_path = joinpath(ROOT, "configs", "frozen", "calibration-hhs5.toml")
+@assert fold.donor == "JP-01" && [row.id for row in fold.retained] == ["JP-01", "hhs1", "hhs5"]
+calibration_path = joinpath(ROOT, "configs", "frozen", "calibration-okinawa.toml")
@@ -63,0 +64,2 @@
+@assert calibration["target"] == TARGET
+train = findall(w -> w["strict_period"] == "train", fold.target.rows)
@@ -66 +68 @@
-@assert length(tune) == 52 && length(days) == 364
+@assert length(train) == 207 && length(tune) == 52 && length(days) == 364
@@ -85 +87 @@
-        adjusted = scale_beta_binomial_odds.(models, score.log_multiplier)
+        adjusted = scale_observation.(models, exp(score.log_multiplier))
@@ -97,0 +100 @@
+    @assert result.diagnostics["training_weeks"] == 623
@@ -99,3 +102,6 @@
-        "donor_pcr_concentration" => result.fit.concentration,
-        "original_blind_score" => score.blind, "original_calibrated_score" => score.calibrated,
-        "log_multiplier" => score.log_multiplier, "calibration_gap" => score.gap))
+        "donor_nb2_shape" => result.fit.shape, "original_blind_score" => score.blind,
+        "calibration_available" => !ismissing(score.log_multiplier)))
+    if diagnostics["calibration_available"]
+        merge!(diagnostics, Dict("original_calibrated_score" => score.calibrated,
+            "log_multiplier" => score.log_multiplier, "calibration_gap" => score.gap))
+    end
@@ -106 +112 @@
-@assert length(eligible) >= 2
+rankable = length(eligible) >= 2
@@ -108 +114 @@
-    [argmax(k -> getproperty(results[k], mode)[j], eligible) for j in 1:REPEATS]
+    rankable ? [argmax(k -> getproperty(results[k], mode)[j], eligible) for j in 1:REPEATS] : Int[]
@@ -110 +115,0 @@
-best_forcing = argmin(k -> results[k].rmse, eligible)
@@ -117 +122 @@
-        wins = row.eligible ? (count(==(i), rankings[1]), count(==(i), rankings[2])) : (missing, missing)
+        wins = rankable && row.eligible ? (count(==(i), rankings[1]), count(==(i), rankings[2])) : (missing, missing)
@@ -129 +134,2 @@
-    "calibration_sha256" => digest(calibration_path), "target_tuning_weeks" => length(tune),
+    "calibration_sha256" => digest(calibration_path), "target_training_weeks" => length(train),
+    "target_tuning_weeks" => length(tune),
@@ -132 +138 @@
-    "closest_forcing" => results[best_forcing].model, "winner_switches" => count(rankings[1] .!= rankings[2]),
+    "qualified_models" => [results[k].model for k in eligible],
@@ -134,0 +141,4 @@
+if rankable
+    record["closest_forcing"] = results[argmin(k -> results[k].rmse, eligible)].model
+    record["winner_switches"] = count(rankings[1] .!= rankings[2])
+end
PATCH
for draw in 1 2 3; do
  julia --startup-file=no --threads=2 --project=environments/pilot-profile "$OUTPUT/transfer.jl" \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT/draw-$draw" "$draw"
done

sed '/^mkpath(output)$/,$d' "$OUTPUT/transfer.jl" |
  sed 's/!ispath(output)/isfile(joinpath(output, "run.toml"))/' > "$OUTPUT/transfer-blind.jl"
cat >> "$OUTPUT/transfer-blind.jl" <<'JULIA'
source = joinpath(output, "run.toml")
run = TOML.parsefile(source)
@assert run["target"] == TARGET && run["draw"] == draw && run["repeat_seed"] == repeat_seed
scores = map(CANDIDATES) do model
    fit_path = joinpath(output, "$model.toml")
    @assert digest(fit_path) == run["fit_files_sha256"][model]
    saved = TOML.parsefile(fit_path)
    saved["gradient_maximum"] <= run["gradient_tolerance"] || return nothing
    row = Dict("model" => model, "dispersion" => string(saved["donor_nb2_shape"]))
    models = replay_transfer(fold, saved, row).models[tune]
    score = total_loglikelihood(fold.target.observations[tune], models)
    @assert isapprox(score, saved["original_blind_score"]; atol=1e-8, rtol=0)
    conditional_scores(repeats, models)
end
eligible = findall(!isnothing, scores)
path = joinpath(output, "blind-all.csv")
open(path, "w") do io
    csv(io, "draw", "model", "mean_blind", "blind_wins")
    if length(eligible) >= 2
        winners = [argmax(k -> scores[k][j], eligible) for j in 1:REPEATS]
        for k in eligible
            csv(io, draw, CANDIDATES[k], mean(scores[k]), count(==(k), winners))
        end
    end
end
record = Dict("synthetic" => true, "source_run_sha256" => digest(source),
    "replay_adapter_sha256" => digest(@__FILE__), "scores_sha256" => digest(path),
    "julia" => string(VERSION), "started_at_utc" => started, "finished_at_utc" => now(UTC))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "blind-replay.toml"), "w")
print(read(path, String))
JULIA
for draw in 1 2 3; do
  julia --startup-file=no --project=environments/pilot-profile "$OUTPUT/transfer-blind.jl" \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT/draw-$draw" "$draw"
done
```

</details>

Each draw writes `scores.csv`, a run record with the generating fit, role exports, daily inputs, settings and seeds, and per-model diagnostics including start objectives, gradients, donor NB2 shape and calibration availability. The fixed-fit replay adds `blind-all.csv` and its run record.
