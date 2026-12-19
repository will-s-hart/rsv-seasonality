# Refit of the seasonal weather profile at harmonic dispersion

Empirical. Fixing the two dispersion parameters during training preserved the shared-dispersion winner in all eight 2016–2017 location-years. The repeated weather profile still beat harmonics only in Okinawa in 2017, by +5.85 log units after refitting compared with +7.98 when the original forecasts were held fixed. Hokkaido’s profile score improved after the constrained refit in both years, with harmonic leads of 56.42 and 124.78 log units. The original fit-specific dispersion comparison had six profile wins. This sensitivity informs how paired temporal scores are interpreted in the first M4 checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Fit-specific scores](https://github.com/will-s-hart/rsv-seasonality/pull/484) · [Fixed forecasts at common dispersion](https://github.com/will-s-hart/rsv-seasonality/pull/485)

| Year | Location | Weeks | Harmonics | Profile, fixed forecast | Profile, constrained refit | Fixed forecast minus harmonics | Refit minus harmonics | Refit minus fixed forecast |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2016 | Hokkaido | 51 | −289.26 | −352.25 | −345.69 | −62.98 | −56.42 | +6.56 |
| 2016 | Okinawa | 51 | −192.89 | −226.14 | −227.49 | −33.26 | −34.61 | −1.35 |
| 2016 | HHS Region 1 | 52 | −167.50 | −209.33 | −212.12 | −41.83 | −44.62 | −2.79 |
| 2016 | HHS Region 5 | 52 | −332.04 | −354.03 | −365.47 | −22.00 | −33.43 | −11.44 |
| 2017 | Hokkaido | 52 | −654.67 | −785.31 | −779.45 | −130.64 | −124.78 | +5.86 |
| 2017 | Okinawa | 52 | −231.17 | −223.19 | −225.32 | +7.98 | +5.85 | −2.13 |
| 2017 | HHS Region 1 | 52 | −331.17 | −373.63 | −381.71 | −42.45 | −50.53 | −8.08 |
| 2017 | HHS Region 5 | 52 | −336.98 | −357.06 | −370.61 | −20.08 | −33.63 | −13.55 |

The scores sum weekly log predictive mass on matched complete native weeks, 414 location-weeks in total. All three columns use Japan NB2 shape `11.689105681676867` and US beta-binomial concentration `283.0956445771889` from the saved harmonic fit through 2015. The fixed forecast uses #484’s profile trained with estimated dispersion and replays its saved means at this shared dispersion. The constrained profile uses the same 620 complete 2013–2015 weeks, repeated location-specific calendar-day weather on the measured training scales, zero-day lag, baseline screen, site offset, reported-test conditioning, and `0.02` opening prehistory ceiling. Weather and observation settings and the daily backbone follow #484. The constrained optimization re-estimates the two weather weights and four nuisance terms per location. Each forecast carries its own daily state through both score years. [Seasonal profile construction and original fit](2026-12-18_will_earlier_temporal_seasonal_profile_refit.md)

The comparison covers one training origin, one shared dispersion pair, and one repeated weather profile. Changes from the fixed forecast combine changes in fitted renewal and reporting parameters with changes in the carried state. The score comparison is conditional on this dispersion pair.

## Checks

Eight starts retain seed `20261209` and the original 1,000-iteration budget. The ninth uses #484’s selected profile endpoint with both dispersions set to the harmonic values. Its coordinates reproduce #484’s training objective exactly when evaluated at the original profile dispersion. Each of the nine initial optimizer endpoints missed the `1e-4` gradient cutoff. The best three objectives spanned `2.61e-7` log units. The standard final polish on seeded start 2 reached training log likelihood −2486.57 and maximum absolute free gradient `2.07e-7`. Selection used training objectives and the gradient cutoff before the 2017 outcome export was read.

Across all 18 free coordinates at the feasible ninth start, the largest absolute discrepancy between the autodiff gradient and centered finite differences was `7.78e-6` using step `1e-6`. The score replay matched all 16 cached harmonic and fixed-forecast totals in #485 exactly. The maximum discrepancy for the refit’s by-location training likelihood was `1.71e-13` log units. The maximum relative population-balance error was `2.36e-14`.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned profile environment. The Julia fitting and scoring source matches `4539b97`. Export `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, `REGIONAL_WEATHER` and `SAVED_EARLY` as in #484. Export `REFITTED_PROFILE` to the retained output directory from #484, or regenerate it with that report's command. Export `COMMON_SCORES` to the `scores.csv` produced by the #485 replay at both common dispersion values. The command below uses the harmonic-anchor rows. Export `RSV_JULIA` to the Julia executable and `OUTPUT` to a fresh scratch path. [#484 inputs and fit recipe](2026-12-18_will_earlier_temporal_seasonal_profile_refit.md#reproduction) · [#485 score replay](2026-12-18_will_earlier_temporal_profile_common_dispersion.md#reproduction)

<details>
<summary>Refit the repeated seasonal profile at harmonic dispersion</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
work="$(mktemp -d)"
awk '/^cat > .*<<.JULIA./ {body=1; next} body && /^settings = fits/ {exit} body {print}' \
  reports/2026-12-18_will_earlier_temporal_seasonal_profile_refit.md > "$work/compare.jl"
cat >> "$work/compare.jl" <<'JULIA'
profile_path, common_scores_path = ARGS[7:8]
profile_record_path = joinpath(profile_path, "run.toml")
profile_parameters_path = joinpath(profile_path, "parameters.toml")
profile = TOML.parsefile(profile_record_path)
old_parameters = TOML.parsefile(profile_parameters_path)
settings = fits[2].record
harmonic_fit = fits[1]
shape = harmonic_fit.params["japan_nb2_shape"]
concentration = harmonic_fit.params["pcr_concentration"]
starts, iterations, seed = (settings[key] for key in ("starts", "maximum_iterations", "seed"))
@assert (starts, iterations, seed) == (8, 1000, 20261209)
@assert profile["selected_fit"]["gradient_maximum"] <= 1e-4
@assert profile["parameters_sha256"] == digest(profile_parameters_path)
for key in ("training_bounds", "locations", "variant", "lag_days", "japan_law", "pcr_law",
            "screen", "history_max", "weather_mean", "weather_sd", "weather_sha256",
            "demography_sha256", "source_observations_sha256", "starts", "maximum_iterations", "seed")
    @assert profile[key] == settings[key]
end

# Retain the original two weather and four nuisance coordinates per location.
decode(z) = (; weights=z[1:2], locals=[decode_local(view(z, 4i-1:4i+2)) for i in eachindex(train_panel)],
             shape, concentration)
objective_fixed(z) = training_objective(train_panel, decode(z), true)
rng = Xoshiro(seed)
initial = map(1:starts) do i
    weights = i == 1 ? zeros(2) : 0.2 .* randn(rng, 2)
    susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
    history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
    z = copy(weights)
    for row in train_panel
        nuisance = [log(1.8), susceptible, log(history), -5.0]
        means, _ = fit_expected_reports(row, weights, nuisance, true)
        observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
        nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
        append!(z, encode_local(nuisance))
    end
    return z
end
warm = copy(old_parameters["weights"])
for row in train_panel
    p = old_parameters["locations"][row.id]
    history = p["daily_prehistory_fraction"]
    susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
    append!(warm, encode_local([p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]))
end
@assert all(isfinite, warm)
warm_fit = decode(warm)
own_fit = (; warm_fit..., shape=old_parameters["japan_nb2_shape"],
           concentration=old_parameters["pcr_concentration"])
warm_reconstruction_error =
    abs(training_objective(train_panel, own_fit, true) - profile["selected_fit"]["objective"])
@assert warm_reconstruction_error < 1e-8

gradient = ForwardDiff.gradient(objective_fixed, warm)
step = 1e-6
fd_error = maximum(eachindex(warm)) do i
    delta = zeros(length(warm))
    delta[i] = step
    difference = (objective_fixed(warm + delta) - objective_fixed(warm - delta)) / (2step)
    return abs(gradient[i] - difference)
end
println("Finite-difference error = ", fd_error)
@assert fd_error < 1e-4
push!(initial, warm)
polished, runs = fit_model(objective_fixed, decode, initial; iterations)
eligible = filter(r -> r.gradient_maximum <= 1e-4, [runs; polished])
@assert !isempty(eligible)
fit = argmax(r -> r.score, eligible)
objectives = sort([-r.score for r in runs])
record = Dict{String,Any}(key => profile[key] for key in (
    "variant", "japan_law", "pcr_law", "lag_days", "screen", "history_max", "locations",
    "training_bounds", "training_only", "synthetic", "forcing", "leap_day", "opening_days",
    "weather_mean", "weather_sd", "weather_sha256", "demography_sha256",
    "local_lower_bounds", "local_upper_bounds", "pcr_background", "generation_mass", "recovery_mass",
    "japan_delay_mass", "us_delay_mass", "daily_waning", "daily_importation_fraction",
    "prehistory_days", "optimizer", "gradient_tolerance"))
merge!(record, inputs.digests, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "analysis_sha256" => digest(@__FILE__),
    "starts" => length(initial), "seeded_starts" => starts, "seed" => seed, "maximum_iterations" => iterations,
    "start_labels" => [fill("seeded", starts); "saved profile endpoint at harmonic dispersion"],
    "initial_objectives" => objective_fixed.(initial),
    "polished_candidate" => Dict("initial_start" => argmax(getproperty.(runs, :score)),
        "objective" => -polished.score, "gradient_maximum" => polished.gradient_maximum,
        "iterations" => polished.iterations),
    "selected_start" => fit === polished ? argmax(getproperty.(runs, :score)) : findfirst(==(fit), runs),
    "reproduction" => "Follow the fixed-dispersion refit recipe in the report.",
    "dispersion" => Dict("anchor" => "saved through-2015 harmonic fit", "japan_nb2_shape" => shape,
                         "pcr_concentration" => concentration),
    "best_three_objective_spread" => objectives[3] - objectives[1],
    "finite_difference_step" => step, "maximum_gradient_check_error" => fd_error,
    "warm_objective_reconstruction_error" => warm_reconstruction_error,
    "harmonic_record_sha256" => harmonic_fit.run_sha256,
    "harmonic_parameters_sha256" => harmonic_fit.parameters_sha256,
    "profile_record_sha256" => digest(profile_record_path), "profile_parameters_sha256" => digest(profile_parameters_path),
    "reference_scores_sha256" => digest(common_scores_path),
))
total = write_training_fit(mkdir(output), train_panel, fit, runs, record)
@assert abs(fit.score - total) < 1e-8
println("Selected training fit = ", record["selected_fit"], ", start = ", record["selected_start"])

# The 2017 outcome export is read only after training selection and serialization.
score_inputs = fit_observations(files, "baseline", IDS; tuning=true)
panel, _ = build_pilot_panel(score_inputs, weather, 0, IDS; tuning=true)
panel = map(panel) do row
    standardised_weather = (Geo.weather_matrix(weather[row.id], row.days) .- centre) ./ scale
    (; row..., standardised_weather)
end
harmonic, linear = map(variant -> training_fit_panel(panel, variant), variants)
reference = filter(r -> r["dispersion"] == "common_harmonic", plain_csv(read(common_scores_path, String)))
@assert length(reference) == 8
refit_parameters = TOML.parsefile(joinpath(output, "parameters.toml"))
@assert refit_parameters["japan_nb2_shape"] == shape && refit_parameters["pcr_concentration"] == concentration
anchor = (; shape, concentration)
locations = map(harmonic, linear, train_panel) do hrow, lrow, train_row
    repeated = apply_profile(lrow, first(lrow.days))
    last_train_day = length(train_row.days)
    @assert hrow.rows == repeated.rows && hrow.weeks == repeated.weeks
    @assert repeated.days[1:last_train_day] == train_row.days
    @assert repeated.features[:, 1:last_train_day] == train_row.features
    arms = (hrow, repeated, repeated)
    predictions = map(fixed_fit_predictions, arms,
                      (harmonic_fit.params, old_parameters, refit_parameters),
                      (harmonic_fit.record, profile, record))
    balance = maximum(population_balance_error(p.trajectory, row.demo) for (p, row) in zip(predictions, arms))
    @assert balance < 1e-10
    masses = map(p -> exact_training_mass.(repeated.observations, p.means, Ref(anchor)), predictions)
    at_training = complete_weeks(repeated, first(fit_period), last(fit_period))
    @assert hrow.rows[at_training] == train_row.rows
    training_ll = map(m -> sum(m[at_training]), masses)
    results = map(score_years) do y
        at_year = complete_weeks(repeated, Date(y, 1, 1), Date(y, 12, 31))
        h, fixed, refit = map(m -> sum(m[at_year]), masses)
        @assert all(isfinite, (h, fixed, refit))
        saved_row = only(r for r in reference if r["year"] == string(y) && r["location"] == repeated.id)
        @assert length(at_year) == parse(Int, saved_row["weeks"])
        replay_error = maximum(abs(score - parse(Float64, saved_row[key]))
                               for (score, key) in zip((h, fixed), ("harmonic", "refitted_profile")))
        return (; year=y, location=repeated.id, weeks=length(at_year), harmonic=h, fixed_forecast=fixed,
                 constrained_refit=refit, fixed_minus_harmonic=fixed-h, refit_minus_harmonic=refit-h,
                 refit_minus_fixed=refit-fixed, replay_error)
    end
    return (; training_ll, results, balance)
end
@assert abs(sum(l -> l.training_ll[1], locations) - harmonic_fit.record["selected_fit"]["log_likelihood"]) < 1e-8
training_csv = plain_csv(read(joinpath(output, "locations.csv"), String))
training_error = maximum(abs(l.training_ll[3] - parse(Float64, row["log_likelihood"]))
                         for (l, row) in zip(locations, training_csv))
@assert training_error < 1e-8
results = sort(vcat(getproperty.(locations, :results)...); by=r -> (r.year, r.location))
@assert length(results) == 8 && sum(r -> r.weeks, results) == 414
baseline_error = maximum(r -> r.replay_error, results)
@assert baseline_error < 1e-9
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    foreach(r -> csv(io, values(r)...), results)
end
merge!(record, score_inputs.digests, Dict(
    "score_years" => collect(score_years), "score_sha256" => digest(score_path),
    "parameters_sha256" => digest(joinpath(output, "parameters.toml")),
    "maximum_saved_score_error" => baseline_error, "maximum_refit_training_score_error" => training_error,
    "maximum_population_balance_error" => maximum(l -> l.balance, locations), "finished_at_utc" => now(UTC),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$work/compare.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_EARLY" "$OUTPUT" \
  "$REFITTED_PROFILE" "$COMMON_SCORES"
```

</details>

The command writes `run.toml`, `parameters.toml`, `locations.csv` and `scores.csv`. The run record includes the fixed dispersion, input and saved-fit digests, the initial objectives and endpoint diagnostics for all nine starts, and the selected endpoint.
