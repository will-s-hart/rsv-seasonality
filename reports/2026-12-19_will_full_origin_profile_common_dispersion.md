# 2017 seasonal-profile refit at the harmonic dispersions

Empirical. With Japan NB2 shape and US PCR concentration fixed to the values from harmonics, the measured-weather fit trained on 2013–2016 outscored the refitted seasonal profile by 32.97 log units in HHS Region 1 and 29.84 in Region 5. Each arm used the same 52 complete 2017 weeks per location. Across the final 13 US weeks, the gains were 36.84 and 36.22. Across the preceding 39, the profile led by 3.87 and 6.39. The measured-weather fit also led the profile in Hokkaido. Okinawa favored the profile, the only location where it also led harmonics.

| Location | 2017 weeks | Harmonics | Measured | Refit profile | Measured minus profile | Profile minus harmonics |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −528.86 | −542.27 | −568.52 | +26.26 | −39.67 |
| Okinawa | 52 | −222.46 | −224.20 | −214.37 | −9.83 | +8.09 |
| HHS Region 1 | 52 | −264.11 | −250.51 | −283.48 | +32.97 | −19.37 |
| HHS Region 5 | 52 | −291.19 | −276.54 | −306.38 | +29.84 | −15.19 |
| HHS Region 1 | Final 13 | −150.14 | −130.19 | −167.03 | +36.84 | −16.89 |
| HHS Region 5 | Final 13 | −119.56 | −91.48 | −127.71 | +36.22 | −8.15 |

Scores sum weekly log predictive masses within each location. The final US block runs from 1 October through 30 December 2017. Differences use the unrounded scores.

## Design

The three arms share the 830 complete 2013–2016 training weeks, the four locations, the baseline screen, the daily renewal model and the opening prehistory ceiling of 0.02. Japan scores NB2 case counts with pediatric sentinel-site exposure. The US scores beta-binomial PCR positives conditional on the reported tests. The NB2 shape of 8.697809862578271 and PCR concentration of 175.47405256654557 come from the original two-pair harmonic fit. Both linear arms use zero-day lag and measured-training temperature and specific-humidity scales. [Configured harmonic comparator](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Constrained measured-weather fit](2026-12-19_will_four_harmonics_common_dispersion.md)

The repeated profile follows #479. It averages each location’s standardized weather by calendar date across 2013–2016. It uses the average of February 28 and March 1 for February 29 and the corresponding calendar-day values for the December 2012 opening days. The constrained refit re-estimates two shared climate coefficients and four nuisance parameters per location with both dispersions fixed, following the #486 parameterization. It uses the profile throughout training and carries its own daily trajectory into 2017. The measured arm uses observed weather throughout training and scoring. [Full-origin profile design](2026-12-18_will_temporal_seasonal_profile_refit.md) · [Earlier-origin constrained refit](2026-12-18_will_earlier_temporal_profile_fixed_dispersion_refit.md)

The comparison covers one 2017 tuning year, one profile and one fixed dispersion pair. The measured-versus-profile contrast combines the use of measured weather during both training and scoring with differences in fitted parameters and the carried state. The final 13 US weeks are the exploratory block already used in #502. This result informs interpretation in the first M4 checklist item. The approved freeze proposal uses its original comparators. [Late US block](2026-12-19_will_late_us_weather_anomalies.md) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Checks

The profile refit used eight seeded starts (seed 20261209, 1,000 L-BFGS iterations per start before conditional polish) and one additional start from the saved constrained measured-weather fit. All nine initial endpoints missed the P8 cutoff of 1e-4. The three best objectives spanned 2.45e-7 log units. The standard final polish from start 5 finished at a training log likelihood of −3441.265403936 and maximum absolute free gradient of 3.70e-7. The saved harmonic and measured fits also met P8, with maximum absolute gradients of 5.81e-5 and 1.15e-8.

| Start | Objective before final polish | Maximum absolute gradient |
| ---: | ---: | ---: |
| 1 | 3441.265404533 | 0.06735 |
| 2 | 3441.265404955 | 0.03248 |
| 3 | 3441.265404349 | 0.05351 |
| 4 | 3441.265404138 | 0.06395 |
| 5 | 3441.265404057 | 0.02249 |
| 6 | 3441.265404900 | 0.05725 |
| 7 | 3441.265404302 | 0.20443 |
| 8 | 3441.265410257 | 0.11845 |
| 9 | 3441.265405503 | 0.09826 |

The maximum absolute discrepancy between autodiff and centered finite differences across the 18 free coordinates at start 9 was 7.19e-6 with step 1e-6. The code selected and wrote the profile fit before reading the isolated 2017 export. The profile’s training feature arrays matched the corresponding forecast prefixes exactly. All scored trajectories passed the relative population balance tolerance of 1e-10. The three scores reproduced their training log likelihoods within 1e-6 when replayed through 2017. The #496 measured-weather replay exactly reproduced all 208 saved weekly scores.

| Record or input | SHA-256 |
| --- | --- |
| Isolated training observations | 5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae |
| Isolated tuning observations | 582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9 |
| Staged regional weather CSV | 5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3 |
| #496 comparison run record | b4e7a334b42ab52deaeb3c21d9cefb97b492420594d20cd166d6ea5c084bb086 |
| #496 measured-fit run record | 8be0a6a811b26815de2a67c4642f7f7c05acb51246be7d2d00245d621ed3ace3 |
| #496 measured-fit parameters | 806e746d79b32c2fed2c42e928e5ebf8aa051bfae6abfad41fb0832f1a91e8b7 |
| #432 harmonic run record | a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc |
| #432 harmonic parameters | 9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2 |
| Profile output parameters | 49cf5e90050d08518ed01cf1f739a1b96658a9c7273fae501c3717a78a43708b |
| Matched score CSV | 68c85f62f8e421fa2c770d90bd101766b6d7cdaf0bab573ba1cf176a513b3049 |

The pinned regional-weather reader verified the CSV, and both saved fit records bound that digest and the four demography digests. The run record includes those digests, the environment and recipe digests, exact settings, input and output pins, and the nine start objectives and gradients.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned pilot-profile environment. The fitting and scoring source is from commit 6186ef2. Set RSV_JULIA to the Julia executable. Set DEMOGRAPHY_DIR and REGIONAL_WEATHER to the pinned staged inputs, and TRAINING_CSV and TUNING_CSV to the separate baseline-screened 2013–2016 and 2017 exports. Set SAVED_TEMPORAL to the #432 directory containing harmonic/, MEASURED_ARCHIVE to the indexed #496 bundle m4-four-harmonics-common-dispersion-20261219.tar.gz, and OUTPUT to a new scratch path. The command writes locations.csv, parameters.toml, scores.csv and run.toml. [Isolated export and fitted inputs](2026-12-18_will_temporal_weather_anomalies.md#reproduction) · [Constrained-fit archive provenance](2026-12-19_will_late_us_weather_anomalies.md#constrained-linear-fit)

<details>
<summary>Shell and Julia command</summary>

```sh
set -eu
work="$(mktemp -d)"
mkdir "$work/constrained"
printf '%s  %s\n' e5d239b8c64386dc26276e75b1b43bf5d3a1f87a2a7d0e6412ff038a16075a22 "$MEASURED_ARCHIVE" | sha256sum -c -
tar -xzf "$MEASURED_ARCHIVE" -C "$work/constrained" run.toml weeks.csv linear/run.toml linear/parameters.toml
awk '/^function seasonal_template\(/ {body=1} body && /^locations = settings/ {exit} body {print}' \
    reports/2026-12-18_will_temporal_seasonal_profile_refit.md > "$work/seasonal-template.jl"
cat > "$work/compare.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
include(joinpath(@__DIR__, "seasonal-template.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather, saved, constrained, output = ARGS
@assert !ispath(output)
started = now(UTC)
input = RetainedObservationFiles(demography, training, tuning)
config(name) = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"))
settings = config("linear").config
locations = settings["locations"]
@assert (settings["variant"], settings["lag_days"], settings["japan_law"],
         settings["pcr_law"], settings["history_max"]) == ("linear", 0, "nb2_offset", "beta_binomial", HISTORY_MAX)
harmonic_path, measured_path = joinpath(saved, "harmonic"), joinpath(constrained, "linear")
source_path = joinpath(constrained, "run.toml")
source_sha = digest(source_path)
@assert source_sha == "b4e7a334b42ab52deaeb3c21d9cefb97b492420594d20cd166d6ea5c084bb086"
source = TOML.parsefile(source_path)
for (path, key) in ((harmonic_path, "anchor"), (measured_path, "refit_linear"))
    @assert digest(joinpath(path, "run.toml")) == source[key]["run_sha256"]
    @assert digest(joinpath(path, "parameters.toml")) == source[key]["parameters_sha256"]
end

harmonic = read_pilot_tuning_fit(harmonic_path; expected_config=config("harmonic"))
measured = read_pilot_tuning_fit(measured_path)
for key in ("variant", "lag_days", "japan_law", "pcr_law", "screen", "history_max",
            "locations", "maximum_iterations", "seed")
    @assert measured.fit_record[key] == settings[key]
end
shape, concentration = (harmonic.parameters[key] for key in ("japan_nb2_shape", "pcr_concentration"))
@assert shape == measured.parameters["japan_nb2_shape"] == measured.fit_record["fixed_japan_nb2_shape"]
@assert concentration == measured.parameters["pcr_concentration"] == measured.fit_record["fixed_pcr_concentration"]
@assert (shape, concentration) == (8.697809862578271, 175.47405256654557)

training_inputs = fit_observations(input, settings["screen"], locations)
pinned_weather = Geo.read_weather(weather)
raw_panel, ref = build_pilot_panel(training_inputs, pinned_weather, 0, locations)
centre, scale = vec(ref.centre), vec(ref.scale)
demography_pins = Dict(row.id => row.demography_sha256 for row in raw_panel)
for candidate in (harmonic, measured)
    record = candidate.fit_record
    check_tuning_training_input(record, training_inputs.digests)
    @assert source["training_observations_sha256"] == training_inputs.digests["training_observations_sha256"]
    @assert record["weather_sha256"] == source["weather_sha256"] == Geo.REGIONAL_SHA
    @assert record["demography_sha256"] == source["demography_sha256"] == demography_pins
    @assert record["weather_mean"] == centre && record["weather_sd"] == scale
    @assert record["selected_fit"]["converged"] && record["selected_fit"]["gradient_maximum"] <= 1e-4
end
templates = Dict(id => seasonal_template(pinned_weather[id], centre, scale) for id in locations)
train_panel = [use_profile(row, templates) for row in training_fit_panel(raw_panel, "linear")]
@assert [length(row.weeks) for row in train_panel] == [207, 207, 208, 208]
@assert all(row -> last(row.days) <= last(Geo.REFERENCE), train_panel)

decode(z) = (; weights=z[1:2], locals=[decode_local(view(z, 4i-1:4i+2)) for i in eachindex(train_panel)],
             shape, concentration)
objective(z) = training_objective(train_panel, decode(z), true)
starts, iterations, seed = (settings[key] for key in ("starts", "maximum_iterations", "seed"))
@assert (starts, iterations, seed) == (8, 1000, 20261209)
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

# Add the already-constrained measured fit as the ninth start.
warm = copy(measured.parameters["weights"])
for row in train_panel
    p = measured.parameters["locations"][row.id]
    history = p["daily_prehistory_fraction"]
    susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
    append!(warm, encode_local([p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]))
end
gradient = ForwardDiff.gradient(objective, warm)
step = 1e-6
fd_error = maximum(eachindex(warm)) do i
    delta = zeros(length(warm))
    delta[i] = step
    abs(gradient[i] - (objective(warm + delta) - objective(warm - delta)) / (2step))
end
@assert fd_error < 1e-4
push!(initial, warm)
println("Fitting ", starts, " seeded starts plus one measured-fit start on 830 training weeks")
polished, runs = fit_model(objective, decode, initial; iterations)
eligible = filter(r -> r.gradient_maximum <= 1e-4, [runs; polished])
@assert !isempty(eligible)
fit = argmax(r -> r.score, eligible)
objectives = sort([-r.score for r in runs])
selected_start = fit === polished ? argmax(getproperty.(runs, :score)) : findfirst(==(fit), runs)
record = Dict{String,Any}(
    settings..., training_inputs.digests..., "training_only" => true, "synthetic" => false,
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "weather_sha256" => Geo.REGIONAL_SHA, "weather_mean" => centre, "weather_sd" => scale,
    "demography_sha256" => demography_pins, "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "gradient_tolerance" => 1e-4, "optimizer" => measured.fit_record["optimizer"],
    "run_configuration" => merge(copy(settings), Dict("fixed_japan_nb2_shape" => shape,
         "fixed_pcr_concentration" => concentration, "forcing" => "Repeated per-location training calendar profile",
         "leap_day" => "Average of the February 28 and March 1 profiles",
         "opening_days" => "December 2012 dates use their corresponding calendar profile")),
    "inputs" => Dict("common_dispersion_source_sha256" => source_sha,
                     "harmonic" => source["anchor"], "measured" => source["refit_linear"]),
    "analysis_sha256" => digest(@__FILE__), "seasonal_template_sha256" => digest(joinpath(@__DIR__, "seasonal-template.jl")),
    "starts" => length(initial), "seeded_starts" => starts,
    "start_labels" => [fill("seeded", starts); "saved constrained measured-weather fit"],
    "initial_objectives" => objective.(initial), "selected_start" => selected_start,
    "best_three_objective_spread" => objectives[3] - objectives[1],
    "finite_difference_step" => step, "maximum_gradient_check_error" => fd_error,
    "started_at_utc" => started)
total = write_training_fit(mkdir(output), train_panel, fit, runs, record)
@assert abs(total - fit.score) <= 1e-6
println("Selected start ", selected_start, ", training score ", total, ", maximum gradient ", fit.gradient_maximum)
profile_parameters = TOML.parsefile(joinpath(output, "parameters.toml"))
@assert profile_parameters["japan_nb2_shape"] == shape && profile_parameters["pcr_concentration"] == concentration

# Open the isolated tuning outcomes only after the seasonal-profile fit is selected and written.
h, m = map((harmonic, measured)) do candidate
    load_pilot_tuning_fit(input, weather, candidate.fit_record, candidate.parameters)
end
@assert h.observation_digests == m.observation_digests
@assert source["tuning_observations_sha256"] == m.observation_digests["tuning_observations_sha256"]
profile_panel = [use_profile(row, templates) for row in m.panel]
for (hrow, mrow, prow, train) in zip(h.panel, m.panel, profile_panel, train_panel)
    @assert hrow.rows == mrow.rows == prow.rows && hrow.weeks == mrow.weeks == prow.weeks
    @assert hrow.observations == mrow.observations == prow.observations
    n = length(train.days)
    @assert prow.days[1:n] == train.days && prow.features[:, 1:n] == train.features
end
arms = (tuning_score_rows(h.panel, h.parameters, h.fit_record),
        tuning_score_rows(m.panel, m.parameters, m.fit_record),
        tuning_score_rows(profile_panel, profile_parameters, record))
for (scores, fit_record) in zip(arms, (h.fit_record, m.fit_record, record))
    @assert abs(sum(r -> r.training_log_likelihood, scores) - fit_record["selected_fit"]["log_likelihood"]) <= 1e-6
end

published_path = joinpath(constrained, "weeks.csv")
@assert digest(published_path) == source["weeks_sha256"]
published = Dict((r["location_id"], Date(r["week_start"]), Date(r["week_end"])) => parse(Float64, r["log_score"])
                 for r in plain_csv(read(published_path, String)) if r["fit"] == "linear_refit")
@assert length(published) == 208
score_path = joinpath(output, "scores.csv")
replay_errors = map(eachindex(locations)) do i
    id = locations[i]
    first_week = Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    keys = [(id, start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
    rows = map(scores -> scores[i], arms)
    for row in rows
        @assert [(w.location_id, w.week_start, w.week_end) for w in row.tuning] == keys
        @assert row.training_weeks == length(train_panel[i].weeks)
        @assert all(w -> isfinite(w.log_score), row.tuning)
    end
    maximum(abs(w.log_score - published[key]) for (w, key) in zip(rows[2].tuning, keys))
end
@assert maximum(replay_errors) <= 1e-9
open(score_path, "w") do io
    csv(io, "location", "start", "end", "weeks", "harmonic_train", "measured_train", "profile_train",
        "harmonic", "measured", "profile", "measured_minus_profile", "profile_minus_harmonic")
    for (i, id) in enumerate(locations)
        rows = map(scores -> scores[i], arms)
        training_ll = map(row -> row.training_log_likelihood, rows)
        blocks = Geo.is_japan(id) ? (1:52,) : (1:52, 40:52)
        for block in blocks
            harmonic_score, measured_score, profile_score = map(row -> sum(w -> w.log_score, row.tuning[block]), rows)
            csv(io, id, rows[1].tuning[first(block)].week_start, rows[1].tuning[last(block)].week_end,
                length(block), training_ll..., harmonic_score, measured_score, profile_score,
                measured_score - profile_score, profile_score - harmonic_score)
        end
    end
end
merge!(record, m.observation_digests, Dict(
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "published_measured_weeks_sha256" => source["weeks_sha256"],
    "published_measured_weeks_maximum_error" => maximum(replay_errors),
    "parameters_sha256" => digest(joinpath(output, "parameters.toml")),
    "scores_sha256" => digest(score_path), "finished_at_utc" => now(UTC)))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$work/compare.jl" "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$SAVED_TEMPORAL" "$work/constrained" "$OUTPUT"
```

</details>
