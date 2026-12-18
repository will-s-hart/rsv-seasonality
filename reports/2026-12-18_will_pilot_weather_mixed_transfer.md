# Country-mixed scores on the same Region 5 synthetic draws

Synthetic. A fresh country-mixed fit passed the gradient cutoff on draw 2 and beat shared neural by 1.46 blind and 0.80 calibrated log units. The indexed draw-2 mixed fit fell outside the ranking because its maximum gradient exceeded the cutoff. On draw 3, the mixed model scored 7.73 calibrated log units below shared neural in both runs. The comparison advances interpretation of the M4 same-country scores by testing the candidate that recovered forcing most closely in two of Torkel’s constructed Midwestern draws. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Base pilot comparison](https://github.com/will-s-hart/rsv-seasonality/pull/466) · [Constructed-weather results](2026-12-18_torkel_codex.md#synthetic-results)

## Region 5 results

The table gives the indexed comparison. Each score is the mean sum of weekly log predictive masses across 2,000 target redraws. The forcing column gives centred root mean square error in daily log reproduction forcing. All models see the same target counts in each redraw.

| Training draw | Model | Maximum gradient | Forcing RMSE | Mean blind score | Mean calibrated score | Blind wins | Calibrated wins |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | Harmonics | `6.63e-06` | 0.22900 | -297.49 | -272.34 | 0 | 0 |
| 2 | Linear | `1.60e-08` | 0.22409 | -283.59 | -255.31 | 40 | 43 |
| 2 | Shared neural | `2.39e-09` | 0.02582 | -277.74 | -249.25 | 1,960 | 1,957 |
| 2 | Country-mixed | `1.50e-04` | — | — | — | — | — |
| 3 | Harmonics | `2.08e-10` | 0.22849 | -298.56 | -274.79 | 0 | 0 |
| 3 | Linear | `6.50e-11` | 0.22402 | -277.64 | -251.96 | 1,411 | 662 |
| 3 | Shared neural | `7.03e-05` | 0.03219 | -280.66 | -250.34 | 589 | 1,302 |
| 3 | Country-mixed | `3.24e-07` | 0.17120 | -291.15 | -258.07 | 0 | 36 |

On draw 3 linear weather led the blind mean score and shared neural led the calibrated mean score and recovered the daily forcing most closely. The mixed fit took 34 calibrated wins from shared neural and two from linear weather. The constructed and pilot-design experiments use different generating responses, exposures and candidate sets. The comparison concerns the ranking at Region 5 in this experiment. [Original pilot ranking](2026-12-18_will_pilot_weather_transfer_forcing.md#region-5-transfer-results)

## Fresh Region 5 fits

| Training draw | Maximum gradient | Forcing RMSE | Mean blind score | Mean calibrated score | Blind wins | Calibrated wins |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | `9.64e-08` | 0.04481 | -276.28 | -248.45 | 1,866 | 1,392 |
| 3 | `3.77e-08` | 0.17120 | -291.15 | -258.07 | 0 | 36 |

On draw 2, the fresh mixed fit reached a lower penalised training objective of 2203.94153 versus 2204.48905. Its mean scores led the four candidates. Shared neural recovered forcing most closely on both draws, with errors of 0.02582 and 0.03219. On draw 3, the selected objective matched within `1e-12`, the mixed mean scores matched within `4.1e-7` and the win counts matched exactly. The best of the eight seeded starts shifted from start 7 to start 4 on draw 2 and from start 4 to start 7 on draw 3. The original mixed fit records and score files are indexed as `m4-pilot-weather-mixed-transfer-20261218-1000`.

## Matched design and checks

The comparison adds a four-unit country-mixed readout with L2 0.1 and deviation L2 0.4 to draws 2 and 3 of the pilot-weather transfer experiment. Each new model fits 622 synthetic 2013–2016 weeks from Hokkaido, Okinawa and Region 1 with eight seeded starts. Region 1 supplies the fitted donor parameters for Region 5. The target likelihood uses the original baseline-screened test exposures, and one reporting odds multiplier is calibrated on 208 synthetic Region 5 weeks. The score sums the 52 complete 2017 target weeks. Daily forcing error is the root mean square difference in centred log reproduction forcing over the 364 scored days. [Base pilot design](2026-12-18_will_pilot_weather_transfer_forcing.md#design-and-checks) · [Country-mixed recipe](2026-12-18_torkel_codex.md#synthetic-results)

The replay checks all 52 native weeks and test denominators against the regenerated target design. Generating probabilities agreed within `1.53e-16` in the replay, with an absolute tolerance of `1e-14` in the command. Before fitting the mixed candidate on a draw, the command recomputes the 2,000 blind and calibrated scores for each of harmonics, linear and shared neural from the cached forecasts. It checks each score within `1e-8`, the cached means within `1e-10`, and the cached winner counts exactly. It then uses the cached baseline vectors for the four-model comparison. The mixed candidate qualifies for the ranking when its maximum absolute training gradient is at most `1e-4` and its calibration meets the likelihood tolerance. The comparison covers one target and two predetermined synthetic training draws through 2017.

## Reproduction

Use Julia 1.12.6 and the pinned fitting environment from #466 at `d7555ab`. [Base commit](https://github.com/will-s-hart/rsv-seasonality/commit/d7555ab)

Authorised reviewers can find the exact #466 cache under `m4-pilot-weather-transfer-forcing-20261218-1000` in the project's private artifact index (`CLOUD-INDEX.md`). Its manifest SHA-256 is `9ec221b4cc0d2d34fccd0a6f84b8da5402d051591597a0d5bd9f53e0b3253654`. Set `RSV_MIXED_BASE` to the directory containing that `manifest.json`, alongside `SHA256SUMS`, `transfer.jl`, and the `draw-2` and `draw-3` records `run.toml`, `scores.csv`, `forecast-weeks.csv` and `repeat-scores.csv`.

In the staged `inputs/first-panel-release-bd99a425` artifact, set `DEMOGRAPHY` to `extracted/demography` and `TRAINING` and `TUNING` to the `training.csv` and `tuning.csv` exports under `observation-exports/temporal`. Use `weather_daily.csv` in `inputs/measured-weather-20261207-2100` for `WEATHER` and the `shared-neural-4-l2-0.1` fit in `m2-shared-neural-grid-20261214` for `TEACHER`. Set `OUTPUT` to a fresh scratch directory. The command checks the cache and input pins, validates the paired baseline scores for each draw, and prints the successful checks before fitting the mixed candidate for that draw. [Base commands and input pins](2026-12-18_will_pilot_weather_transfer_forcing.md#reproduction)

<details>
<summary>Replay the baseline comparison and add the country-mixed fits</summary>

```sh
set -eu
mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
export RSV_MIXED_BASE
printf '%s  transfer.jl\n' 581473eea57f2e32fdd8bb2a7de48e43f64111d9d934a42bcb1064c2608498ec |
  (cd "$RSV_MIXED_BASE" && sha256sum -c -)
sed '/^mkpath(output)/,$d; s/draw in 1:3/draw in 2:3/' "$RSV_MIXED_BASE/transfer.jl" > "$OUTPUT/mixed.jl"
cat >> "$OUTPUT/mixed.jl" <<'JULIA'
const BASE_MANIFEST_SHA = "9ec221b4cc0d2d34fccd0a6f84b8da5402d051591597a0d5bd9f53e0b3253654"
base = ENV["RSV_MIXED_BASE"]
@assert digest(joinpath(base, "manifest.json")) == BASE_MANIFEST_SHA
@assert digest(joinpath(base, "SHA256SUMS")) == "7e854a83adcd4158051da043cee4b992ac640419e136924812b976a79ad96931"
function cached_rows(name)
    relative = "draw-$draw/$name"
    path = joinpath(base, relative)
    expected = only(split(row)[1] for row in eachline(joinpath(base, "SHA256SUMS")) if endswith(row, "  $relative"))
    @assert digest(path) == expected
    return path
end
base_run = TOML.parsefile(cached_rows("run.toml"))
@assert base_run["target"] == TARGET && base_run["donor"] == fold.donor
@assert base_run["teacher_run_sha256"] == TEACHER_RUN_SHA && base_run["teacher_parameters_sha256"] == TEACHER_PARAMS_SHA
@assert base_run["observation_exports"] == fit.observation_digests
@assert base_run["weather_sha256"] == Geo.REGIONAL_SHA && base_run["demography_sha256"] == fit.fit_record["demography_sha256"]
@assert base_run["calibration_sha256"] == digest(calibration_path)
@assert base_run["observation_seed"] == observation_seed && base_run["repeat_seed"] == repeat_seed && base_run["repeats"] == REPEATS
@assert base_run["gradient_tolerance"] == 1e-4
base_scores = plain_csv(read(cached_rows("scores.csv"), String))
forecast_path = cached_rows("forecast-weeks.csv")
repeat_path = cached_rows("repeat-scores.csv")
forecast_rows = plain_csv(read(forecast_path, String))
repeat_rows = plain_csv(read(repeat_path, String))
@assert Tuple(row["model"] for row in base_scores) == CANDIDATES
@assert length(forecast_rows) == length(CANDIDATES) * length(tune)
@assert length(repeat_rows) == length(CANDIDATES) * REPEATS
base_models = map(base_scores) do row
    model = row["model"]
    weekly = filter(r -> r["model"] == model, forecast_rows)
    paired = filter(r -> r["model"] == model, repeat_rows)
    @assert [(Date(r["week_start"]), Date(r["week_end"]), parse(Int, r["tests"])) for r in weekly] ==
        [(r.week_start, r.week_start + Day(6), r.exposure.tests) for r in target_design]
    cached_probabilities = parse.(Float64, getindex.(weekly, "teacher_probability"))
    @assert maximum(abs, cached_probabilities .- getproperty.(target_design, :expected)) <= 1e-14
    @assert row["eligible"] == "true" && all(r -> r["eligible"] == "true", Iterators.flatten((weekly, paired)))
    @assert parse.(Int, getindex.(paired, "repeat")) == collect(1:REPEATS)
    blind = parse.(Float64, getindex.(paired, "score_blind"))
    calibrated = parse.(Float64, getindex.(paired, "score_calibrated"))
    dispersion = parse.(Float64, getindex.(weekly, "concentration"))
    for (mode, scores) in (("blind", blind), ("calibrated", calibrated))
        @assert abs(mean(scores) - parse(Float64, row["mean_$mode"])) < 1e-10
        probabilities = parse.(Float64, getindex.(weekly, "$(mode)_probability"))
        rescored = conditional_scores(repeats, BetaBinomialPositivity.(probabilities, dispersion))
        @assert maximum(abs, rescored .- scores) < 1e-8
    end
    (; model, gradient=parse(Float64, row["gradient"]), rmse=parse(Float64, row["forcing_rmse"]),
       eligible=true, blind, calibrated)
end

function winners(models, mode)
    eligible = findall(m -> m.eligible, models)
    return [argmax(i -> getproperty(models[i], mode)[replicate], eligible) for replicate in 1:REPEATS]
end
for mode in (:blind, :calibrated)
    baseline_winners = winners(base_models, mode)
    for (i, row) in enumerate(base_scores)
        @assert count(==(i), baseline_winners) == parse(Int, row["$(mode)_wins"])
    end
end
println("Matched cached weeks, exposure, truth, scores and winner counts for draw $draw")
flush(stdout)
mkpath(output)
result = transfer_fit(fold, "mixed")
@assert result.settings.width == 4 && result.settings.l2 == 0.1 && result.settings.deviation == 0.4
prediction = target_predictions(fold, result)
score = target_scores(fold.target, prediction.models, calibration)
gradient = result.fit.gradient_maximum
rmse = centered_response_rmse(prediction.forcing[days], true_forcing)
eligible = gradient <= 1e-4 && !ismissing(score.log_multiplier)
println((draw, "mixed", gradient, rmse, eligible, score.log_multiplier))
flush(stdout)
models = prediction.models[tune]
blind, calibrated = if eligible
    adjusted = scale_beta_binomial_odds.(models, score.log_multiplier)
    blind_scores = conditional_scores(repeats, models)
    calibrated_scores = conditional_scores(repeats, adjusted)
    first_observations = getproperty.(first(repeats), :observation)
    @assert abs(first(blind_scores) - total_loglikelihood(first_observations, models)) < 1e-8
    @assert abs(first(calibrated_scores) - total_loglikelihood(first_observations, adjusted)) < 1e-8
    blind_scores, calibrated_scores
else
    Float64[], Float64[]
end
mixed = (; model="mixed", gradient, rmse, eligible, blind, calibrated)
all_models = vcat(base_models, [mixed])
blind_winners, calibrated_winners = (winners(all_models, mode) for mode in (:blind, :calibrated))
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, "draw", "model", "gradient", "eligible", "forcing_rmse", "mean_blind", "mean_calibrated",
        "blind_wins", "calibrated_wins")
    for (i, row) in enumerate(all_models)
        means = row.eligible ? mean.((row.blind, row.calibrated)) : (missing, missing)
        wins = row.eligible ? (count(==(i), blind_winners), count(==(i), calibrated_winners)) : (missing, missing)
        csv(io, draw, row.model, row.gradient, row.eligible, row.rmse, means..., wins...)
    end
end
record = Dict("synthetic" => true, "code_commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "adapter_sha256" => digest(@__FILE__), "julia" => string(VERSION),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "base_manifest_sha256" => BASE_MANIFEST_SHA, "base_forecast_sha256" => digest(forecast_path),
    "base_repeats_sha256" => digest(repeat_path), "base_run" => base_run,
    "model_fit" => result.diagnostics, "donor_pcr_concentration" => result.fit.concentration,
    "eligible" => eligible, "forcing_rmse" => rmse, "calibration_sha256" => digest(calibration_path),
    "target_weeks" => length(tune), "target_days" => length(days),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "scores_sha256" => digest(score_path), "started_at_utc" => started, "finished_at_utc" => now(UTC))
if eligible
    record["log_multiplier"] = score.log_multiplier
    record["calibration_gap"] = score.gap
end
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
for draw in 2 3; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile "$OUTPUT/mixed.jl" \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT/draw-$draw" "$draw"
done
```

</details>

Each draw writes `scores.csv` and a run record with the generating fit, exact cache link and hashes, seeds, mixed-fit parameters and all seeded-start diagnostics. The comparison uses synthetic outcomes through 2017.
