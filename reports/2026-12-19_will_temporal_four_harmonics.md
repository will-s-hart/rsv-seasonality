# 2017 temporal scores with four calendar harmonics

Empirical. The four-pair calendar fit changed 2017 log scores relative to two pairs by −46.57 in Hokkaido, −2.72 in Okinawa, +6.19 in HHS Region 1 and +18.83 in Region 5. Actual-weather linear still led at all four locations, by +179.10, +8.66, +42.56 and +3.08 log units, respectively, on the same 52 complete native weeks per location.

The four-pair fit adds the third and fourth annual sine–cosine pairs to the location-specific transmission response. The order comes from the [calendar dispersion sensitivity](../notes/pilot/pilot-reporting-dispersion.md#calendar-baseline). The daily phase is 2π times elapsed days since 1 January 2013 divided by 365.25. Each location has its own coefficients. The Japanese fit estimates one shared NB2 shape with sentinel-site offsets. The US fit estimates one shared beta-binomial concentration conditional on the reported PCR tests. Location-specific opening state, prehistory, reporting and intercepts are fitted jointly with the calendar coefficients. The comparison uses the baseline screen, zero weather lag for the weather fit and training-only scaling. [Primary fit settings and score replay](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Training weeks | Two pairs | Four pairs | Actual linear |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | −993.53 | −983.95 | −1064.68 |
| Okinawa | 207 | −721.34 | −715.11 | −804.31 |
| HHS Region 1 | 208 | −472.43 | −471.61 | −540.57 |
| HHS Region 5 | 208 | −867.28 | −875.16 | −923.92 |

| Location | 2017 weeks | Two pairs | Four pairs | Actual linear | Four minus two | Actual linear minus four |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −528.86 | −575.42 | −396.33 | −46.57 | +179.10 |
| Okinawa | 52 | −222.46 | −225.18 | −216.52 | −2.72 | +8.66 |
| HHS Region 1 | 52 | −264.11 | −257.92 | −215.35 | +6.19 | +42.56 |
| HHS Region 5 | 52 | −291.19 | −272.36 | −269.28 | +18.83 | +3.08 |

The first table gives training log likelihoods. The second gives sums of weekly log predictive mass, with differences computed before rounding.

The four-pair model gained 8.76 joint training log-likelihood units. Its fitted Japan NB2 shape and US PCR concentration were 9.52 and 163.67, compared with 8.70 and 175.47 for two pairs and 3.72 and 84.04 for actual linear. The tuning scores reflect the complete refits, including these dispersion differences.

The earlier repeated-profile linear refit reported scores of −406.77, −211.65, −233.84 and −285.48 on the same native weeks. It led the four-pair calendar fit in Hokkaido, Okinawa and Region 1, and trailed by about 13.12 log units in Region 5. Region 5’s actual-weather lead narrowed from +21.91 against two pairs to +3.08 against four. These comparisons cover one richer calendar basis and one forecast origin. They inform interpretation of the empirical scores in the first M4 checklist item. [Repeated-profile refit](2026-12-18_will_temporal_seasonal_profile_refit.md) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Run from the repository root with Julia 1.12.7. Set `RSV_JULIA` to that executable. Use the separate baseline-screened all-location `TRAINING_CSV` and `TUNING_CSV`, pinned `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER`, and the `SAVED_TEMPORAL` directory containing `harmonic/`, `linear/` and `tuning/weeks.csv` from the published temporal comparison. Set `OUTPUT` to a new scratch directory. [Staged inputs and published fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_TEMPORAL" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather, saved, output = ARGS
@assert !ispath(output)
started = now(UTC)
input = RetainedObservationFiles(demography, training, tuning)
names = ("harmonic", "linear")
saved_fits = map(names) do name
    config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"))
    fit = read_pilot_tuning_fit(joinpath(saved, name); expected_config=config)
    @assert fit.fit_record["run_configuration_sha256"] == config.sha256
    fit
end
harmonic, linear = saved_fits
settings = harmonic.fit_record["run_configuration"]
locations = settings["locations"]
japan_law, pcr_law = settings["japan_law"], settings["pcr_law"]
@assert settings["starts"] == 24 && settings["history_max"] == HISTORY_MAX == 0.02
@assert settings["lag_days"] == linear.fit_record["lag_days"] == 0
@assert japan_law == linear.fit_record["japan_law"] == "nb2_offset"
@assert pcr_law == linear.fit_record["pcr_law"] == "beta_binomial"

# Preserve the first two pairs and the daily phase from the original calendar fit.
function four_harmonics(panel)
    map(enumerate(panel)) do (i, row)
        phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / 365.25 for day in row.days]
        extra = permutedims(hcat(sin.(3 .* phase), cos.(3 .* phase), sin.(4 .* phase), cos.(4 .* phase)))
        (; row..., features=vcat(row.features, extra), weights=(8i - 7):8i)
    end
end

training_inputs = fit_observations(input, settings["screen"], locations)
check_tuning_training_input(harmonic.fit_record, training_inputs.digests)
check_tuning_training_input(linear.fit_record, training_inputs.digests)
raw, ref = build_pilot_panel(training_inputs, Geo.read_weather(weather), settings["lag_days"], locations)
@assert vec(ref.centre) == harmonic.fit_record["weather_mean"] == linear.fit_record["weather_mean"]
@assert vec(ref.scale) == harmonic.fit_record["weather_sd"] == linear.fit_record["weather_sd"]
train_panel = four_harmonics(training_fit_panel(raw, "no_climate"))
@assert all(row -> last(row.days) <= last(Geo.REFERENCE), train_panel)
@assert all(row -> all(r -> r["strict_period"] == "train", row.rows), train_panel)

old = harmonic.parameters
nested_weights = vcat([vcat(old["locations"][id]["weights"], zeros(4)) for id in locations]...)
nested_locals = map(locations) do id
    p = old["locations"][id]
    history = p["daily_prehistory_fraction"]
    susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
    [p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]
end
nested = (; weights=nested_weights, locals=nested_locals,
           shape=old["japan_nb2_shape"], concentration=old["pcr_concentration"])
nested_objective = training_objective(train_panel, nested, true)
@assert isapprox(nested_objective, harmonic.fit_record["selected_fit"]["objective"]; atol=1e-7, rtol=0)

println("Fitting ", settings["starts"], " seeded starts on ", sum(row -> length(row.weeks), train_panel), " training weeks")
iterations = settings["maximum_iterations"]
fit, starts = unrestricted_training_fit(train_panel, japan_law, pcr_law;
                                        starts=settings["starts"], iterations, seed=settings["seed"])

# Check derivatives in the newly added basis directions at the embedded endpoint.
f_extra(weights) = training_objective(train_panel, (; nested..., weights), true)
gradient = ForwardDiff.gradient(f_extra, nested.weights)
for i in Iterators.flatten((first(row.weights)+4:last(row.weights) for row in train_panel))
    lo, hi = copy(nested.weights), copy(nested.weights)
    step = 1e-6
    lo[i] -= step
    hi[i] += step
    finite_difference = (f_extra(hi) - f_extra(lo)) / (2step)
    @assert isapprox(gradient[i], finite_difference; atol=1e-5, rtol=1e-5)
end

warm_start = -fit.score > nested_objective + 1e-6
if warm_start
    # Refit from the nested endpoint only if the seeded fit misses its training likelihood.
    nweights = length(nested.weights)
    shape_bounds, concentration_bounds = log.(JAPAN_SHAPE_BOUNDS), log.(KAPPA_BOUNDS)
    z = vcat(nested.weights, vcat(encode_local.(nested.locals)...),
             unbound(log(nested.shape), shape_bounds...), unbound(log(nested.concentration), concentration_bounds...))
    decode(z) = (; weights=z[1:nweights],
                 locals=[decode_local(view(z, nweights+4i-3:nweights+4i)) for i in eachindex(locations)],
                 shape=exp(bounded(z[end-1], shape_bounds...)),
                 concentration=exp(bounded(z[end], concentration_bounds...)))
    f(z) = training_objective(train_panel, decode(z), true)
    warm_fit, warm_runs = fit_model(f, decode, [z]; iterations)
    append!(starts, warm_runs)
    warm_fit.score > fit.score && (fit = warm_fit)
end
@assert -fit.score <= nested_objective + 1e-6
println("Training objective = ", -fit.score, ", maximum gradient = ", fit.gradient_maximum)

# Keep the model and input settings of the matched harmonic fit in the new record.
record = copy(harmonic.fit_record)
delete!(record, "run_configuration_sha256")
merge!(record, training_inputs.digests, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "run_configuration" => merge(settings, Dict("harmonic_pairs" => 4, "warm_start_used" => warm_start)),
    "harmonic_pairs" => 4, "nested_training_objective" => nested_objective,
    "warm_start_used" => warm_start, "seeded_starts" => settings["starts"], "starts" => length(starts),
    "saved_fits" => [Dict("role" => name, "run_sha256" => digest(joinpath(saved, name, "run.toml")),
                         "parameters_sha256" => digest(joinpath(saved, name, "parameters.toml"))) for name in names],
))
mkpath(output)
write_training_fit(output, train_panel, fit, starts, record)
parameters = TOML.parsefile(joinpath(output, "parameters.toml"))

# Open the isolated tuning export after writing the selected training fit.
h, l = map(saved_fits) do saved_fit
    load_pilot_tuning_fit(input, weather, saved_fit.fit_record, saved_fit.parameters)
end
@assert h.observation_digests == l.observation_digests
tune_panel = four_harmonics(h.panel)
for (base, actual, richer, fitted) in zip(h.panel, l.panel, tune_panel, train_panel)
    @assert base.rows == actual.rows && base.weeks == actual.weeks
    @assert richer.days[1:length(fitted.days)] == fitted.days
    @assert richer.features[:, 1:length(fitted.days)] == fitted.features
    @assert richer.demography_sha256 == fitted.demography_sha256
end
scores = (tuning_score_rows(h.panel, h.parameters, h.fit_record),
          tuning_score_rows(l.panel, l.parameters, l.fit_record),
          tuning_score_rows(tune_panel, parameters, record))
for (arm, fit_record) in zip(scores, (h.fit_record, l.fit_record, record))
    @assert isapprox(sum(row -> row.training_log_likelihood, arm), fit_record["selected_fit"]["log_likelihood"];
                     atol=1e-6, rtol=0)
end

published_path = joinpath(saved, "tuning", "weeks.csv")
published = Dict((parse(Int, r["fit"]), r["location_id"], Date(r["week_start"]), Date(r["week_end"])) =>
                 parse(Float64, r["log_score"]) for r in plain_csv(read(published_path, String)))
@assert length(published) == 416
baseline_error = maximum(abs(w.log_score - published[(arm, w.location_id, w.week_start, w.week_end)])
                         for arm in 1:2 for row in scores[arm] for w in row.tuning)
@assert baseline_error <= 1e-8
results = map(eachindex(locations)) do i
    rows = map(arm -> arm[i], scores)
    id = locations[i]
    first_week = Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    week_keys = [(id, start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
    for row in rows
        @assert [(w.location_id, w.week_start, w.week_end) for w in row.tuning] == week_keys
        @assert row.training_weeks == length(train_panel[i].weeks)
        @assert all(w -> isfinite(w.log_score), row.tuning)
    end
    training_harmonic, training_linear, training_four = map(row -> row.training_log_likelihood, rows)
    harmonic_score, linear_score, four_score = map(row -> sum(w -> w.log_score, row.tuning), rows)
    (; id, training_weeks=rows[1].training_weeks, tuning_weeks=length(week_keys),
       training_harmonic, training_linear, training_four, harmonic_score, linear_score, four_score,
       four_minus_two=four_score-harmonic_score, linear_minus_four=linear_score-four_score)
end
open(joinpath(output, "weeks.csv"), "w") do io
    csv(io, "fit", "location_id", "week_start", "week_end", "log_score")
    for (arm, rows) in zip(("two_pairs", "actual_linear", "four_pairs"), scores), row in rows, week in row.tuning
        csv(io, arm, values(week)...)
    end
end
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    foreach(result -> csv(io, values(result)...), results)
end
merge!(record, l.observation_digests)
record["published_weeks_sha256"] = digest(published_path)
record["published_weeks_maximum_error"] = baseline_error
record["tuning_bounds"] = string.([first(TUNING_PERIOD), last(TUNING_PERIOD)])
record["scores_sha256"] = digest(score_path)
record["weeks_sha256"] = digest(joinpath(output, "weeks.csv"))
record["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
```

</details>

The 24 seeded starts used the original harmonic fit’s L-BFGS, BFGS and trust-region polish settings. The selected maximum absolute training gradient was `8.42e-5`, within the `1e-4` cutoff. Nine starts met that cutoff. The best three objectives spanned 3.95 log units and all starts spanned 204.59 log units. The saved two-pair endpoint embedded at zero extra coefficients matched its recorded training objective. The selected seeded fit already exceeded that likelihood.

The recipe checks finite differences for the added coefficients at the embedded endpoint. It then reproduces all 416 saved baseline weekly log masses within `2.28e-12`, checks the exact native week keys and uses the scoring routine’s `1e-10` relative population balance check. The per-location training log likelihoods sum to the recorded training totals when the trajectories are propagated through 2017. The command reads the isolated tuning export after it writes the selected training fit.

The run at `4539b97` produced `locations.csv`, `parameters.toml`, `weeks.csv`, `scores.csv` and `run.toml`. The run record contains the inputs and environment digests, settings, and all start diagnostics. The `scores.csv` SHA-256 is `0afc86ab8b393c0e5eca6a15e20467c3f70452f6c1eccd50db7066c04029c5b8`.
