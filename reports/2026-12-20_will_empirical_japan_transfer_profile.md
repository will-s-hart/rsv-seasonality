# US-only weather response profiles for Hokkaido and Okinawa

**The free linear and neural fits to US reports gave opposite signs on Okinawa weather** (−0.040 and +1.774). In the neural profile, a −0.10 Okinawa contrast raised the penalised US training objective by 15.53 log units and improved the 2017 log scores by 27.26 in HHS Region 1 and 14.25 in HHS Region 5. All 146 warm Okinawa days exceeded the source weather benchmark.

This empirical sensitivity applies the published source-only profile to measured weather and US reports. It advances cross-country eligibility in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Published profile](https://github.com/will-s-hart/rsv-seasonality/pull/483)

## Source fits and weather support

Each fit uses 208 complete native training weeks from each of HHS Regions 1 and 5 (6 January 2013 through 31 December 2016), with beta-binomial PCR positives conditional on reported tests and the baseline screen. Forecasts keep each fit fixed and score 52 complete weeks per region (1 January through 30 December 2017). The reported 2017 scores are sums of weekly log predictive mass. The fit uses zero-day weather lag and a 0.02 opening prehistory ceiling. Temperature and specific humidity are scaled on the two source regions' 2013–2016 weather.

Japan contributes 1,461 training-period weather days per prefecture. The contrast is mean fitted log reproduction contribution on the 146 warmest days minus the mean on the 146 days at temperature ranks 658–803. A day exceeds the source weather benchmark if the distance to its nearest US training day in the standardised temperature–specific-humidity plane exceeds the 95th percentile of source nearest-day distances across different years.

The source distance benchmark was 0.04849. In Hokkaido, 22 warm days and zero mild days exceeded it. In Okinawa, 146 warm days and 30 mild days exceeded it.

We fitted the linear response and a four-unit shared neural response with L2 0.1. Each model has one free source fit, shown twice because the same weather response gives a different contrast in each prefecture. At each fixed contrast the script refits the response and source nuisance parameters with eight starts from the unrestricted run, substituting the previous constrained endpoint after the first grid point. The objective is negative US training log likelihood plus the model's penalty, so a positive difference means a higher training cost. Higher 2017 log scores are better.

| Response | Target weather | Constraint | Fitted contrast | Δ training objective | HHS Region 1 tuning | HHS Region 5 tuning | Max gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linear | Hokkaido | Free | -0.09575 | 0.000 | -224.93 | -270.95 | `5.02e-05` |
| Linear | Hokkaido | -0.10 | -0.10000 | 0.013 | -225.38 | -271.06 | `5.63e-07` |
| Linear | Hokkaido | 0 | 0 | 7.330 | -216.74 | -271.75 | `5.63e-05` |
| Linear | Hokkaido | +0.10 | +0.10000 | 33.141 | -215.65 | -280.93 | `3.76e-05` |
| Linear | Okinawa | Free | -0.04023 | 0.000 | -224.93 | -270.95 | `5.02e-05` |
| Linear | Okinawa | -0.10 | -0.10000 | 3.102 | -232.22 | -273.96 | `6.38e-05` |
| Linear | Okinawa | 0 | 0 | 1.585 | -220.49 | -270.39 | `7.70e-11` |
| Linear | Okinawa | +0.10 | +0.10000 | 21.084 | -214.56 | -275.71 | `5.93e-05` |
| Shared neural | Hokkaido | Free | -0.60672 | 0.000 | -333.98 | -329.74 | `6.66e-05` |
| Shared neural | Hokkaido | -0.10 | -0.10000 | 5.116 | -317.35 | -340.27 | `2.10e-05` |
| Shared neural | Hokkaido | 0 (original) | 0 | 7.521 | -303.81 | -335.87 | `8.51e-04` **Fail** |
| Shared neural | Hokkaido | 0 (continued) | 0 | 7.521 | -303.81 | -335.87 | `2.94e-10` |
| Shared neural | Hokkaido | +0.10 | +0.10000 | 10.952 | -291.58 | -331.19 | `3.92e-06` |
| Shared neural | Okinawa | Free | +1.77433 | 0.000 | -333.98 | -329.74 | `6.66e-05` |
| Shared neural | Okinawa | -0.10 | -0.10000 | 15.530 | -306.72 | -315.48 | `3.15e-05` |
| Shared neural | Okinawa | 0 | 0 | 12.619 | -307.10 | -317.83 | `3.36e-05` |
| Shared neural | Okinawa | +0.10 | +0.10000 | 9.025 | -313.10 | -325.80 | `1.89e-06` |

Thirteen of 14 distinct fits in the original grid passed the `1e-4` maximum absolute gradient criterion in optimiser coordinates. The three best start objectives before the final selected-fit refinement spanned up to 502.35 log units at the Okinawa linear +0.10 point. The free linear objective was 1450.78 and the free neural objective was 1369.69, including a 12.34-unit penalty. For Okinawa’s neural −0.10 point, an 8.60-unit reduction in the penalty offset part of the 24.13-unit loss in training log likelihood.

The original Hokkaido neural zero fit reached a maximum absolute gradient of `8.51e-4`. Repeating the published optimisation from its selected endpoint reduced that to `2.39e-4`. A single Newton step in the positive-curvature subspace reduced it to `2.94e-10`, below the P8 cutoff. The objective remained `1377.2078411845` to the shown precision (+7.520657 from the free neural fit), and the zero contrast residual was `−2.47e-16`. The 2017 log scores were −303.805645 and −335.865266, changes of `+3.40e-7` and `+1.37e-6` on the same 52 weeks per US region. The replay used the same US objective and weather scaling, seed 20261209, and L2 penalty 0.1. Recomputing the objective and gradient at both zero endpoints reproduced the stored diagnostics.

In Hokkaido, both free fits had a negative contrast. Forcing +0.10 raised the source training objective by 33.14 log units for linear weather and 10.95 for the neural response. Relative to each free fit, the positive constraint improved Region 1 tuning by 9.29 and 42.40 log units respectively, while Region 5 tuning fell by 9.99 and 1.46. The preferred sign in Hokkaido depended on which source region supplied the tuning score. In Okinawa, the free neural fit led its training profile, and the negative endpoint led in both tuning regions.

These are local fits on a three-point grid and one tuning year. The source data gave conflicting signs across models or source criteria. Japan’s blind and calibrated scores remain unavailable pending the diagnoses-per-sentinel mapping and NB2 shape in the [cross-country rules proposal](https://github.com/will-s-hart/rsv-seasonality/pull/447).

## Reproduction

Use Julia 1.12.7 and the pinned fitting environment at source commit [`00d8059a98521c993b5ef7934cba5b3a31392b38`](https://github.com/will-s-hart/rsv-seasonality/blob/00d8059a98521c993b5ef7934cba5b3a31392b38/scripts/pilot_transfer_profile.jl). In Bash from a repository checkout, use absolute paths and export `RUN_DIR` to a fresh scratch directory, `TEMPORAL_EXPORTS` to the staged baseline temporal observation-export directory, `DEMOGRAPHY_DIR` to the staged daily demography directory, and `REGIONAL_WEATHER` to the pinned regional daily weather CSV. The temporal directory supplies the isolated `training.csv` and `tuning.csv`. The filter preserves the header and the original US rows in file order.

```sh
set -euo pipefail
git fetch origin pull/483/head
mkdir -p "$RUN_DIR"
git worktree add --detach "$RUN_DIR/source" 00d8059a98521c993b5ef7934cba5b3a31392b38
for stage in training tuning; do
  awk -F, 'NR == 1 || $1 == "hhs1" || $1 == "hhs5"' \
    "$TEMPORAL_EXPORTS/$stage.csv" > "$RUN_DIR/$stage.csv"
done
(
  cd "$RUN_DIR/source" || exit
  OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "${RSV_JULIA:-julia}" --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_transfer_profile.jl "$RUN_DIR/profile" japan "$DEMOGRAPHY_DIR" \
    "$RUN_DIR/training.csv" "$RUN_DIR/tuning.csv" "$REGIONAL_WEATHER"
)
```

`profiles.csv` reports the contrast, support counts, objective components, source scores and final gradient for every point. `run.toml` records the input and environment digests, source commit, and all start objectives and gradients. The run used optimiser seed 20261209 and the script's 1,000-iteration L-BFGS budget with refinement. The comparison here uses the signed `loss` column for the training objective differences. The run record orders `source_1_tuning` and `source_2_tuning` as HHS Regions 1 and 5. The filtered training and tuning exports have SHA-256 digests `b4ffa7def3afffb89ef7404576f944539e0c23ad394e7fd6fb1193a69aa2c7b3` and `d78e3f981da41670e9fbe6d0e008c65014a3afee8224329a186c5999de5c0ff3` respectively.

The isolated CSVs contained exactly the two source keys and consecutive complete native weeks in each period. The script checked the pinned regional weather and source demography, replayed each training objective within `1e-6`, checked each constraint within `1e-9`, and checked renewal population balance to `1e-10`. The original grid completed in 8 minutes 34 seconds. `make docs` and the stacked branch whitespace diff passed.

## Hokkaido zero-point reproduction

Use the same environment variables with a fresh `RUN_DIR`. This command replays the Hokkaido shared-neural free, −0.10 and zero fits, then continues just the selected zero point. `hokkaido-zero/run.toml` records the zero fits, start diagnostics and input pins.

<details>
<summary>Focused reproduction command</summary>

```sh
set -euo pipefail
git fetch origin pull/483/head
mkdir -p "$RUN_DIR"
git worktree add --detach "$RUN_DIR/source" 00d8059a98521c993b5ef7934cba5b3a31392b38
for stage in training tuning; do
  awk -F, 'NR == 1 || $1 == "hhs1" || $1 == "hhs5"' \
    "$TEMPORAL_EXPORTS/$stage.csv" > "$RUN_DIR/$stage.csv"
done
cat > "$RUN_DIR/refine_hokkaido_zero.jl" <<'JULIA'
include(joinpath(ENV["PROFILE_SOURCE"], "scripts", "pilot_transfer_profile.jl"))

function zero_curvature_step(objective, z, reference_objective)
    gradient = ForwardDiff.gradient(objective, z)
    hessian = eigen(Symmetric(ForwardDiff.hessian(objective, z)))
    curvature_floor = 1e-10 * maximum(abs, hessian.values)
    keep = findall(>(curvature_floor), hessian.values)
    basis = hessian.vectors[:, keep]
    step = -basis * ((basis' * gradient) ./ hessian.values[keep])
    println("Hessian curvature range: ", extrema(hessian.values),
            ", retained directions: ", length(keep), ", step infinity norm: ", maximum(abs, step))
    best = (; z, value=objective(z), gradient=maximum(abs, gradient), fraction=0.0)
    for fraction in (1.0, 0.5, 0.25, 0.125)
        candidate = z .+ fraction .* step
        value = objective(candidate)
        g = maximum(abs, ForwardDiff.gradient(objective, candidate))
        println("Curvature fraction ", fraction, ": objective ", value, ", gradient ", g)
        if isfinite(value) && value <= reference_objective + 1e-8 && g < best.gradient
            best = (; z=candidate, value, gradient=g, fraction)
        end
    end
    return best
end

function run_hokkaido_zero(output, demography, training_csv, tuning_csv, regional)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    BLAS.set_num_threads(1)
    variant, penalty, target = "shared_neural", 0.1, "JP-01"
    data = retained_inputs("japan", demography, training_csv, tuning_csv, regional)
    contrast = target_contrast(data.targets[target], data.reference, support_cutoff(data.reference))
    design(rows) = training_fit_panel(rows, variant; hidden_units=4, reference=data.reference)
    full = design(data.rows)
    training = design(recovery_training_row.(data.rows))
    @assert Tuple(row.id for row in full) == ("hhs1", "hhs5")
    for row in full
        starts = [row.days[first(w)] for w in row.weeks]
        ends = [row.days[last(w)] for w in row.weeks]
        @assert starts == collect(Date(2013, 1, 6):Week(1):Date(2017, 12, 24))
        @assert ends == starts .+ Day(6)
        @assert [w["strict_period"] for w in row.rows] == vcat(fill("train", 208), fill("tune", 52))
    end

    free, free_runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS, l2_penalty=penalty)
    free_result = profile_result(full, free, free_runs, variant, penalty, contrast, nothing)
    println("Free: ", free_result)
    flush(stdout)
    free_scores = [r.score for r in free_runs]
    seeds = [copy(r.z) for r in free_runs]
    seeds[argmax(free_scores)] = copy(free.z)
    negative, negative_runs = constrained_fit(training, contrast, -0.10, seeds, penalty)
    negative_result = profile_result(full, negative, negative_runs, variant, penalty, contrast, -0.10)
    println("Negative: ", negative_result)
    flush(stdout)
    continued = copy(negative.z)
    continued[1:length(negative.weights)] .= negative.weights
    seeds[argmin(free_scores)] = continued
    zero, zero_runs = constrained_fit(training, contrast, 0.0, seeds, penalty)
    original = profile_result(full, zero, zero_runs, variant, penalty, contrast, 0.0)
    println("Original zero: ", original, " Δ objective from free: ", free.score - zero.score)
    flush(stdout)

    repeated, repeated_runs = constrained_fit(training, contrast, 0.0, [copy(zero.z)], penalty)
    println("Repeated zero: ", profile_result(full, repeated, zero_runs, variant, penalty, contrast, 0.0))
    flush(stdout)

    decode(z) = profile_decode(z, false, contrast, 0.0)
    function objective(z)
        fit = decode(z)
        isnothing(fit) && return 1e12 + sum(abs2, z)
        return training_objective(training, fit, false; l2_penalty=penalty)
    end
    candidate = zero_curvature_step(objective, repeated.z, original.objective)
    refined = (; decode(candidate.z)..., score=-candidate.value, z=candidate.z,
               gradient_maximum=candidate.gradient)
    final = profile_result(full, refined, zero_runs, variant, penalty, contrast, 0.0)
    println("Refined zero: ", final, " Δ objective from free: ", free.score - refined.score)
    for (fit, result) in ((zero, original), (refined, final))
        @assert isapprox(objective(fit.z), result.objective; atol=1e-8, rtol=0)
        gradient = maximum(abs, ForwardDiff.gradient(objective, fit.z))
        @assert isapprox(gradient, result.gradient; atol=1e-8, rtol=0)
        @assert abs(result.difference) < 1e-9
    end
    @assert final.objective <= original.objective + 1e-8
    source = ENV["PROFILE_SOURCE"]
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $source rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $source status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(source, "environments/pilot-profile/Manifest.toml")),
        "source_locations" => [row.id for row in full], "target_location" => target,
        "training_weeks" => [208, 208], "tuning_weeks" => [52, 52],
        "training_bounds" => ["2013-01-06", "2016-12-31"],
        "tuning_bounds" => ["2017-01-01", "2017-12-30"], "hidden_units" => 4, "neural_l2" => penalty,
        "weather_mean" => vec(data.centre), "weather_sd" => vec(data.scale),
        "optimizer_seed" => SEED, "starts" => NULL_REFIT_STARTS, "continuation_starts" => 1,
        "maximum_iterations" => NULL_REFIT_ITERATIONS, "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "curvature_eigenvalue_floor_ratio" => 1e-10, "curvature_step_fraction" => candidate.fraction,
        "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
        "pcr_law" => "beta_binomial",
        "fit_diagnostics" => [record_fit(variant, target, fixed, fit, runs)
            for (fixed, fit, runs) in ((nothing, free, free_runs), (-0.10, negative, negative_runs),
                (0.0, zero, zero_runs), (0.0, repeated, repeated_runs))],
        "original_z" => zero.z, "continuation_z" => repeated.z, "refined_z" => refined.z,
        "started_at_utc" => started, "finished_at_utc" => now(UTC), data.metadata...)
    record["original"] = Dict(string(k) => v for (k, v) in pairs(original))
    record["refined"] = Dict(string(k) => v for (k, v) in pairs(final))
    mkpath(output)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

run_hokkaido_zero(ARGS...)
JULIA
(
  cd "$RUN_DIR/source"
  PROFILE_SOURCE="$PWD" OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "${RSV_JULIA:-julia}" --startup-file=no --threads=4 --project=environments/pilot-profile \
    "$RUN_DIR/refine_hokkaido_zero.jl" "$RUN_DIR/hokkaido-zero" "$DEMOGRAPHY_DIR" \
    "$RUN_DIR/training.csv" "$RUN_DIR/tuning.csv" "$REGIONAL_WEATHER"
)
```

</details>
