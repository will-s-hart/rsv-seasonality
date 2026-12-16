# A better temporal harmonic fit at the primary opening ceiling

At the proposed daily prehistory ceiling of 0.02, the harmonic fit found under the 0.005 sensitivity ceiling kept its exact training log likelihood of −3049.863980. This is 4.721591 log units higher than the current 24-start fit under the same bounds. Its maximum absolute optimizer-coordinate gradient was `3.46e-5`, and the standard optimizer accepted the warm start at iteration zero. Torkel can use this candidate when selecting the primary harmonic fit by training likelihood for [M4](https://github.com/will-s-hart/rsv-seasonality/issues/108). The comparison keeps the provisional 0.02 ceiling and existing production settings. [Source fit and opening-state sensitivity](2026-12-16_will_pilot_opening_ceiling.md)

## Empirical training and tuning

The re-encoding holds the daily prehistory, actual opening susceptible fraction, reporting scale, dispersion and harmonic coefficients fixed up to rounding. The inverse map preserves interior values, and a finite saturated logit represents the Region 5 intercept at its lower endpoint. The gradient is with respect to the bound-transformed optimizer coordinates. The exact training log likelihood and smooth optimizer objective were the same before and after the one-start run, and the parameter files and weekly tuning masses were identical. Compared with the source fit at 0.005, the largest per-week mass change was `5.33e-14` log units.

| Fit | 2013–2016 log likelihood | Optimizer negative log likelihood | Maximum absolute transformed gradient |
| --- | ---: | ---: | ---: |
| Current 0.02 harmonics, 24 starts | −3054.585570878080 | 3054.585570878090 | `5.81e-5` |
| Warm start re-encoded at 0.02 | −3049.863979992142 | 3049.863979992148 | `3.46e-5` |
| Selected at 0.02, one deterministic start | −3049.863979992142 | 3049.863979992148 | `3.46e-5` |

The empirical scorer used 830 complete training weeks and 52 complete 2017 weeks per location for every fit. Hokkaido's 2017 harmonic score fell 23.76 log units, and Okinawa's fell 0.49. The US harmonic scores changed by less than `2e-7`. The existing linear fit at 0.02 still led in all four locations. [Current harmonic and linear fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Current harmonic score | Selected harmonic score | Current linear score | Linear gain over selected harmonics |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −552.62 | −396.33 | +156.29 |
| Okinawa | −222.46 | −222.95 | −216.52 | +6.43 |
| HHS Region 1 | −264.11 | −264.11 | −215.35 | +48.76 |
| HHS Region 5 | −291.19 | −291.19 | −269.28 | +21.91 |

The selected harmonic fit demonstrates a better feasible solution under the primary bounds. The standard gradient tolerance accepted it before the conditional BFGS and Newton steps. This comparison establishes the ordering of the observed training candidates. The held-out protocol and final selection remain with Will and Torkel.

## Reproduction

Run from the repository root with Julia 1.12.6 and the pinned fitting environment at `8ba16af`. Use the same isolated `TRAINING_EXPORT`, `TUNING_EXPORT`, `DEMOGRAPHY_DIR`, `REGIONAL_WEATHER` and `BASELINE_FITS` as the [opening ceiling sensitivity](2026-12-16_will_pilot_opening_ceiling.md#reproduction). Set `LOW_FIT` to the sensitivity's 0.005 harmonic output and `OUTPUT` to a new directory. The initial fit records the exact source run and parameter digests. The seeded starts in the source run and one deterministic warm start are recorded separately.

```sh
mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1
export RSV_PROFILE_HISTORY_MAX=0.02
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  - "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$REGIONAL_WEATHER" "$LOW_FIT" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_training_fit.jl"))
BLAS.set_num_threads(1)
demography, training, weather, low_fit, output = ARGS
@assert HISTORY_MAX == 0.02
source_record = TOML.parsefile(joinpath(low_fit, "run.toml"))
source_parameters = TOML.parsefile(joinpath(low_fit, "parameters.toml"))
@assert source_record["history_max"] == 0.005
@assert source_record["variant"] == "no_climate" && source_record["japan_law"] == "nb2_offset"
@assert source_record["pcr_law"] == "beta_binomial" && source_record["lag_days"] == 0
@assert source_record["locations"] == collect(IDS) && source_record["screen"] == "baseline"

files = RetainedObservationFiles(demography, training, nothing)
inputs = fit_observations(files, "baseline", IDS)
rows, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
panel = training_fit_panel(rows, "no_climate"; reference=reference.standardised)
@assert inputs.digests["training_observations_sha256"] == source_record["training_observations_sha256"]
@assert source_record["weather_sha256"] == Geo.REGIONAL_SHA
@assert all(row -> row.demography_sha256 == source_record["demography_sha256"][row.id], panel)

# A saved fitted coordinate may lie on a bound after rounding. A finite logit
# of magnitude 40 saturates the standard logistic at that endpoint in Float64.
function fitted_logit(x, lo, hi)
    @assert lo <= x <= hi
    x == lo && return -40.0
    x == hi && return 40.0
    p = (x - lo) / (hi - lo)
    return log(p) - log1p(-p)
end

shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
concentration_bounds = log.(KAPPA_BOUNDS)
function decode(z)
    nweights = length(source_parameters["weights"])
    nlocations = length(panel)
    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
    shape = exp(bounded(z[nweights + 4nlocations + 1], shape_bounds...))
    concentration = exp(bounded(z[end], concentration_bounds...))
    return (; weights=z[1:nweights], locals, shape, concentration)
end

z = copy(source_parameters["weights"])
for row in panel
    p = source_parameters["locations"][row.id]
    h = p["daily_prehistory_fraction"]
    susceptible_share = p["opening_susceptible_fraction"] / (1 - h * mean_delay(MODEL.recovery))
    nuisance = [p["log_intercept"], susceptible_share, log(h), log(p["reporting_scale"])]
    append!(z, fitted_logit.(nuisance, LOCAL_LOWER, LOCAL_UPPER))
end
push!(z, fitted_logit(log(source_parameters["japan_nb2_shape"]), shape_bounds...))
push!(z, fitted_logit(log(source_parameters["pcr_concentration"]), concentration_bounds...))
objective(z) = training_objective(panel, decode(z), true)
gradient(z) = ForwardDiff.gradient(objective, z, ForwardDiff.GradientConfig(objective, z, ForwardDiff.Chunk{4}()))
started = now(UTC)
initial = (; decode(z)..., score=-objective(z), iterations=0, gradient_maximum=maximum(abs, gradient(z)))
selected, runs = fit_model(objective, decode, [z]; iterations=source_record["maximum_iterations"])

function save_fit(phase, fit, diagnostics)
    record = deepcopy(source_record)
    delete!(record, "run_configuration_sha256")
    record["commit"] = readchomp(`git rev-parse HEAD`)
    record["tracked_changes"] = !isempty(readchomp(`git status --porcelain --untracked-files=no`))
    record["julia"] = string(VERSION)
    record["environment_sha256"] = digest("environments/pilot-profile/Manifest.toml")
    record["threads"] = Threads.nthreads()
    record["started_at_utc"] = started
    record["finished_at_utc"] = now(UTC)
    record["history_max"] = HISTORY_MAX
    record["local_upper_bounds"] = LOCAL_UPPER
    record["starts"] = 1
    record["run_configuration"]["history_max"] = HISTORY_MAX
    record["run_configuration"]["starts"] = 1
    record["run_configuration"]["initialization"] = "saved_physical_parameters"
    record["warm_start"] = Dict(
        "phase" => phase,
        "source_run_sha256" => digest(joinpath(low_fit, "run.toml")),
        "source_parameters_sha256" => digest(joinpath(low_fit, "parameters.toml")),
        "source_history_max" => source_record["history_max"],
        "inherited_seed" => source_record["seed"],
        "random_initialization" => false,
    )
    return write_training_fit(mkdir(joinpath(output, phase)), panel, fit, diagnostics, record)
end

initial_ll = save_fit("initial", initial, [initial])
selected_ll = save_fit("selected", selected, runs)
@assert isapprox(initial_ll, source_record["selected_fit"]["log_likelihood"]; atol=1e-8, rtol=0)
println((; initial_ll, selected_ll, initial_objective=-initial.score,
         selected_objective=-selected.score, initial_gradient=initial.gradient_maximum,
         selected_gradient=selected.gradient_maximum, selected_iterations=selected.iterations))
JULIA

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$TUNING_EXPORT" "$REGIONAL_WEATHER" \
  "$OUTPUT/tuning" "$BASELINE_FITS/harmonic" "$BASELINE_FITS/linear" \
  "$LOW_FIT" "$OUTPUT/initial" "$OUTPUT/selected"
```

The scorer reproduced the original primary harmonic and linear weekly masses exactly and checked the identical tuning keys. The run used separate 2013–2016 and 2017 outcome exports. `make docs` and `git diff --check` passed.

Run: 2026-12-16 10:00
