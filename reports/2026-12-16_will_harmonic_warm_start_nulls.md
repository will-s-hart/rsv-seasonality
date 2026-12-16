# Targeted null replay of the primary-cap harmonic warm start

The Hokkaido linear gain on Japan reporting-shift draw 3 remained **6.137178 log units** after the harmonic warm start, so the benchmark-setting draw still rounds up to 6.14. This targeted synthetic diagnostic informs [M3 recovery](https://github.com/will-s-hart/rsv-seasonality/issues/425) and the [M4 optimizer choice](https://github.com/will-s-hart/rsv-seasonality/issues/108). It follows the [empirical primary-cap warm start](2026-12-16_will_pilot_harmonic_warm_start.md) and covers two of the 20 draws in the [descriptive benchmark](https://github.com/will-s-hart/rsv-seasonality/blob/23d20da730415367233da9d42ec0abcec0e50e2b/reports/2026-12-16_will_harmonic_null_temporal_budget.md).

## Synthetic results

For each draw, 24 seeded harmonic starts used the tighter 0.005 prehistory ceiling. The selected physical parameters were re-encoded at 0.02 and passed through the standard optimizer once. The retained 24-start harmonic and eight-start linear results used 0.02. The refits used 830 complete synthetic 2013–2016 weeks and scored 52 common synthetic 2017-equivalent weeks at each location. The comparison uses native weeks, exposures, weather and demography from the same scenario design.

| Draw | 0.02 harmonic objective, retained → warm | 0.02 harmonic maximum gradient, retained → warm | Retained 8-start linear maximum gradient |
| --- | --- | --- | --- |
| Japan reporting shift, draw 3 | 3062.258905223008 → 3062.258905222922 | `7.54e-7` → `6.20e-7` | `2.52e-7` |
| Harmonic null, draw 10 | 3044.247184977952 → 3044.247184977947 | `2.79e-4` → `6.51e-7` | `6.89e-8` |

The 0.02 warm fits improved the numeric objective by `8.55e-11` and `5.46e-12` log units, respectively. Both are numerical ties within the optimizer's `1e-8` polish acceptance tolerance. Both warm runs stopped at iteration zero and kept the re-encoded objective and transformed gradient. Draw 10's transformed gradient was `1.77e-7` under the low cap and `6.51e-7` immediately after re-encoding the same physical state under the primary cap.

The current objective-first rule ranks the warm candidate first on both draws by these exact numeric objectives. The gradient rule qualifies both candidates for reporting-shift draw 3. On harmonic-null draw 10, only the warm candidate meets the `1e-4` threshold. A rule that filters for convergence before ranking would also select the warm candidate there. The difference between the two objective values is too small to infer a better-fitting physical solution.

| Draw and comparator | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Reporting shift draw 3, linear gain over retained harmonics | +6.137178 | −22.678627 | −21.419805 | −17.101097 |
| Reporting shift draw 3, linear gain over warm harmonics | +6.137178 | −22.678627 | −21.419805 | −17.101097 |
| Harmonic null draw 10, linear gain over retained harmonics | −13.577367 | −8.559609 | −28.658245 | −23.335282 |
| Harmonic null draw 10, linear gain over warm harmonics | −13.577367 | −8.559609 | −28.658244 | −23.335282 |

The largest tuning score movement was `4.61e-10` in reporting-shift draw 3 and `1.11e-6` in harmonic-null draw 10, both in Region 1. The same model led each matched location in both comparisons. The full 20-draw benchmark remains the basis for the proposed descriptive 6.14 value. Torkel owns any optimizer selection change and can evaluate the broader null grid if the warm-start procedure is adopted.

## Reproduction

Use Julia 1.12.6 at `b9a7077` with one Julia thread and one BLAS thread. Set `SCENARIOS` to the directory holding the pinned `harmonic-null` and `japan-reporting-shift` scenario directories. Supply the same `DEMOGRAPHY_DIR`, `REGIONAL_WEATHER`, `TRAINING_CSV` and `TUNING_CSV` as the [20-draw benchmark](https://github.com/will-s-hart/rsv-seasonality/blob/23d20da730415367233da9d42ec0abcec0e50e2b/reports/2026-12-16_will_harmonic_null_temporal_budget.md#reproduction). Both CSVs can be taken from the [isolated draw-10 replay](https://github.com/will-s-hart/rsv-seasonality/pull/421). They supply native weeks and exposures. The Julia recovery code substitutes the requested scenario draw's simulated counts. Save the diagnostic below to a scratch file named `$DIAGNOSTIC` and use a new `$OUTPUT` directory.

```sh
cat > "$DIAGNOSTIC" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
BLAS.set_num_threads(1)

# Preserve the fitted physical state, including exact endpoints in binary64.
function fitted_logit(x, lo, hi)
    lo <= x <= hi || error("Saved parameter is outside the primary bound")
    x == lo && return -40.0
    x == hi && return 40.0
    p = (x - lo) / (hi - lo)
    return log(p) - log1p(-p)
end

function warm_harmonics(training, parameters)
    shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
    concentration_bounds = log.(KAPPA_BOUNDS)
    nweights = length(parameters["weights"])
    function decode(z)
        locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in eachindex(training)]
        shape = exp(bounded(z[end - 1], shape_bounds...))
        concentration = exp(bounded(z[end], concentration_bounds...))
        return (; weights=z[1:nweights], locals, shape, concentration)
    end
    z = copy(parameters["weights"])
    for row in training
        local_fit = parameters["locations"][row.id]
        h = local_fit["daily_prehistory_fraction"]
        share = local_fit["opening_susceptible_fraction"] / (1 - h * mean_delay(MODEL.recovery))
        nuisance = [local_fit["log_intercept"], share, log(h), log(local_fit["reporting_scale"])]
        append!(z, fitted_logit.(nuisance, LOCAL_LOWER, LOCAL_UPPER))
    end
    push!(z, fitted_logit(log(parameters["japan_nb2_shape"]), shape_bounds...))
    push!(z, fitted_logit(log(parameters["pcr_concentration"]), concentration_bounds...))
    f(z) = training_objective(training, decode(z), true)
    config = ForwardDiff.GradientConfig(f, z, ForwardDiff.Chunk{4}())
    initial = Dict("objective" => f(z),
                   "gradient_maximum" => maximum(abs, ForwardDiff.gradient(f, z, config)))
    selected, runs = fit_model(f, decode, [z]; iterations=NULL_REFIT_ITERATIONS)
    return selected, runs, initial
end

demography, training_csv, tuning_csv, weather, scenario_dir, draw, output = ARGS[1:7]
replicate = parse(Int, draw)
started_at = now(UTC)
draws, scenario = load_null_replicates(scenario_dir, replicate:replicate)
pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
@assert scenario["weekly_sha256"] == pins["weekly_panel_sha256"]
@assert scenario["weather_sha256"] == Geo.REGIONAL_SHA
design = RetainedObservationFiles(demography, training_csv, tuning_csv)
inputs = fit_observations(design, "baseline", IDS; tuning=true)
panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
@assert all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)
synthetic = substitute_null_observations(panel, draws[replicate])
complete = training_fit_panel(synthetic, "no_climate"; reference=reference.standardised)
training = recovery_training_row.(complete)
scenario_run_pin = digest(joinpath(scenario_dir, "run.toml"))

warm_start = if length(ARGS) == 7
    @assert HISTORY_MAX == 0.005
    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                                          starts=24, iterations=NULL_REFIT_ITERATIONS, seed=SEED)
    nothing
else
    @assert length(ARGS) == 8 && HISTORY_MAX == 0.02
    source_run = joinpath(ARGS[8], "run.toml")
    source_parameters = joinpath(ARGS[8], "parameters.toml")
    source = TOML.parsefile(source_run)
    @assert source["synthetic"] && source["replicate"] == replicate
    @assert source["history_max"] == 0.005 && source["scenario_run_sha256"] == scenario_run_pin
    fit, runs, initial = warm_harmonics(training, TOML.parsefile(source_parameters))
    @assert isapprox(initial["objective"], source["selected_fit"]["objective"]; atol=1e-8, rtol=0)
    Dict("source_run_sha256" => digest(source_run), "source_parameters_sha256" => digest(source_parameters),
         "initial" => initial)
end

record = Dict{String,Any}(
    inputs.digests..., "synthetic" => true, "replicate" => replicate, "scenario" => scenario["scenario"],
    "scenario_run_sha256" => scenario_run_pin, "scenario_weeks_sha256" => scenario["weeks_sha256"],
    "scenario_seed" => scenario["seed"], "weather_sha256" => scenario["weather_sha256"],
    "demography_sha256" => scenario["demography_sha256"], "variant" => "no_climate",
    "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "lag_days" => 0, "screen" => "baseline",
    "training_bounds" => scenario["training_bounds"], "tuning_bounds" => scenario["tuning_bounds"],
    "locations" => collect(IDS), "training_only" => true, "history_max" => HISTORY_MAX,
    "starts" => length(runs), "source_seed" => SEED, "maximum_iterations" => NULL_REFIT_ITERATIONS,
    "gradient_tolerance" => NULL_REFIT_GRADIENT, "commit" => readchomp(`git rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "threads" => Threads.nthreads(),
    "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
    "diagnostic_sha256" => digest(@__FILE__), "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
)
warm_start === nothing || (record["warm_start"] = warm_start)
write_training_fit(mkdir(output), training, fit, runs, record)
scores = recovery_scores(complete, fit, "no_climate")
@assert all(loc -> loc.tuning_weeks == 52, scores)
@assert isapprox(sum(loc -> loc.training_log_likelihood, scores), fit.score; atol=1e-6, rtol=0)
open(joinpath(output, "matched-scores.csv"), "w") do io
    csv(io, keys(first(scores))...)
    for loc in scores
        csv(io, values(loc)...)
    end
end
println((; replicate, scenario=scenario["scenario"], cap=HISTORY_MAX, objective=-fit.score,
         max_gradient=fit.gradient_maximum, iterations=fit.iterations))
JULIA

mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1
while read -r scenario draw; do
  set -- "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
    "$REGIONAL_WEATHER" "$SCENARIOS/$scenario" "$draw"
  RSV_PROFILE_HISTORY_MAX=0.005 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$DIAGNOSTIC" "$@" "$OUTPUT/$scenario-low"
  RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$DIAGNOSTIC" "$@" "$OUTPUT/$scenario-warm" "$OUTPUT/$scenario-low"
done <<'DRAWS'
japan-reporting-shift 3
harmonic-null 10
DRAWS
```

Connect each `$OUTPUT/$scenario-warm/matched-scores.csv` to the retained 24-start harmonic and eight-start linear scores by scenario, draw and location. Apply the `1e-4` gradient criterion to the selected harmonic fit and the retained linear fit. The run records give source hashes, iteration budget, start diagnostics and re-encoded initial values. `make docs` and `git diff --check` passed.

Run: 2026-12-16 10:00
