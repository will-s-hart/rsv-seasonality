# Japan donor harmonic continuation

A single Newton step from the saved 24-start Japan harmonic fit reduced the maximum absolute gradient from `2.80885e-4` to `3.38048e-10`. The current fitting routine accepted the warm start in zero iterations, with the Float64 objective unchanged at `1710.1547490030785`. Replaying the original and continued fits on 104 common complete 2017 weeks moved any weekly log score by at most `2.47e-6`. This advances the Japan donor convergence question for the M4 freeze. Torkel decides whether to use this continuation. The US-from-Japan fold also awaits its target observation rule. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Newton diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/3eb08c6411cab9654fc55af2ca9884f5ac6961dd/Reports/2026-12-15_will_pilot_country_donor_fits.md#japan-harmonic-gradient-diagnostic)

| Japan donor | 2017 weeks | Original harmonic | Continued harmonic | Linear weather | Linear gain over continuation |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −552.617296 | −552.617272 | −462.790997 | +89.826275 |
| Okinawa | 52 | −222.952913 | −222.952910 | −211.002831 | +11.950079 |

The scorer replayed the 414 complete training weeks for each fit and matched the saved training likelihoods within `1e-6`. The Hokkaido and Okinawa tuning totals moved by `2.46e-5` and `2.93e-6` respectively. The continuation record pins the original fit and parameters, marks the candidate `diagnostic_only`, and captures the one deterministic start separately from the parent run's 24 seeded starts. The comparison used empirical 2013–2016 training and 2017 tuning outcomes for the two Japan donors. Work stopped at the diagnostic fit and Japan donor scores.

## Reproduce the candidate and 2017 scores

Use code at [`8744c6b`](https://github.com/will-s-hart/rsv-seasonality/tree/8744c6b9f3f625b82364777e71ac875a9e530502), Julia 1.12.6 and the pinned profile environment. Prepare the isolated Japan demography, baseline-screened training and tuning exports, and regional daily weather from the [country donor recipe](https://github.com/will-s-hart/rsv-seasonality/blob/3eb08c6411cab9654fc55af2ca9884f5ac6961dd/Reports/2026-12-15_will_pilot_country_donor_fits.md#reproduction). Use `python/` for the observation exporter on this commit. Set `DONOR` to the previous `without-us` fit directory containing `no_climate-24-starts/` and `linear/`, and `OUT` to a new output directory. `DEMO`, `TRAIN`, `TUNE`, and `WEATHER` identify the four isolated inputs. The parent run and parameter SHA-256 values are `ad64f46fd37886af7cf27824acff51a7fa49a44ab5aabcfa73b08c9eb6e82ebb` and `b5bfafa9ed30630cf3fdfd83d2516e0e0d1a5f4dd0499cc742e760946686442a`.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMO" "$TRAIN" "$WEATHER" "$DONOR/no_climate-24-starts" "$OUT/qualified" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_training_fit.jl"))
BLAS.set_num_threads(1)

demography, training_csv, weather, source, destination = ARGS
ispath(destination) && error("Choose a new candidate directory")
started = now(UTC)
source_record = joinpath(source, "run.toml")
source_parameters = joinpath(source, "parameters.toml")
record = TOML.parsefile(source_record)
parameters = TOML.parsefile(source_parameters)
locations = ["JP-01", "JP-47"]
@assert record["locations"] == locations && record["variant"] == "no_climate"
@assert record["training_only"] && !record["synthetic"] && record["starts"] == 24
@assert record["history_max"] == HISTORY_MAX && record["japan_law"] == "nb2_offset"
@assert record["training_observations_sha256"] == digest(training_csv)
rows = fit_observations(RetainedObservationFiles(demography, training_csv, nothing), record["screen"], locations)
panel, reference = build_pilot_panel(rows, Geo.read_weather(weather), record["lag_days"], locations)
panel = training_fit_panel(panel, "no_climate"; reference=reference.standardised)
@assert record["weather_sha256"] == Geo.REGIONAL_SHA
@assert all(row -> row.demography_sha256 == record["demography_sha256"][row.id], panel)

z = copy(parameters["weights"])
nweights = length(z)
shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
for row in panel
    p = parameters["locations"][row.id]
    history = p["daily_prehistory_fraction"]
    available = 1 - history * mean_delay(MODEL.recovery)
    nuisance = [p["log_intercept"], p["opening_susceptible_fraction"] / available,
                log(history), log(p["reporting_scale"])]
    append!(z, encode_local(nuisance))
end
push!(z, unbound(log(parameters["japan_nb2_shape"]), shape_bounds...))

function decode(x)
    locals = [decode_local(view(x, nweights + 4i - 3:nweights + 4i)) for i in eachindex(panel)]
    shape = exp(bounded(x[end], shape_bounds...))
    return (; weights=x[1:nweights], locals, shape, concentration=nothing)
end
objective(x) = training_objective(panel, decode(x), true)
value = objective(z)
gradient = ForwardDiff.gradient(objective, z)
@assert isapprox(value, record["selected_fit"]["objective"]; atol=1e-8, rtol=0)
@assert isapprox(maximum(abs, gradient), record["selected_fit"]["gradient_maximum"]; atol=1e-8, rtol=0)
hessian = Symmetric(ForwardDiff.hessian(objective, z))
step = -(cholesky(hessian) \ gradient)
fit, runs = fit_model(objective, decode, [z + step]; iterations=record["maximum_iterations"])
@assert abs(-fit.score - value) <= 1e-8
@assert fit.gradient_maximum <= 1e-4

record["diagnostic_only"] = true
record["commit"] = readchomp(`git -C $ROOT rev-parse HEAD`)
record["tracked_changes"] = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
record["julia"] = string(VERSION)
record["threads"] = Threads.nthreads()
record["environment_sha256"] = digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml"))
record["started_at_utc"] = started
record["finished_at_utc"] = now(UTC)
record["starts"] = length(runs)
record["continuation"] = Dict(
    "source_run_sha256" => digest(source_record), "source_parameters_sha256" => digest(source_parameters),
    "source_starts" => 24, "source_maximum_gradient" => maximum(abs, gradient),
    "maximum_absolute_newton_step" => maximum(abs, step), "objective_change" => -fit.score - value,
    "recipe" => "one exact-curvature Newton step followed by fit_model from that point",
    "random_starts" => 0,
)
mktempdir(mkpath(dirname(abspath(destination)))) do scratch
    result = mkdir(joinpath(scratch, "fit"))
    write_training_fit(result, panel, fit, runs, record)
    mv(result, abspath(destination))
end
println("Selected gradient = ", fit.gradient_maximum, ", iterations = ", fit.iterations,
        ", objective change = ", -fit.score - value)
JULIA
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations "$DEMO" "$TRAIN" "$TUNE" \
    "$WEATHER" "$OUT/tuning" "$DONOR/no_climate-24-starts" "$OUT/qualified" "$DONOR/linear"
```

The continuation asserts the reconstructed training objective and gradient against the parent, then checks the continued objective within `1e-8` and the gradient against `1e-4`. The existing tuning scorer checks paired native keys and the fit input digests. Its `locations.csv` and `weeks.csv` give the three role-indexed score series, in the order supplied above.

Run: 2026-12-17 07:00
