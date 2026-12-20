# Shared and country-specific linear weather in 2017

Empirical. The shared linear fit led the two country-specific linear fits in Hokkaido and both US regions on 52 complete 2017 tuning weeks per location. The Japan-only fit led in Okinawa. Scoring both fixed forecasts at the shared fit's observation dispersion preserved all four rankings and narrowed the Hokkaido lead from +66.46 to +28.46 log units. This comparison informs the model set in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Matched temporal scores

The configured shared fit estimated one temperature and specific-humidity slope pair using all four locations. Each country-specific fit estimated one pair using its own two locations. All three used the same zero-lag renewal backbone, training period, baseline week screen and location-specific opening-state and reporting parameterizations. Japan used sentinel-offset NB2 and the US used beta-binomial PCR. Each country's dispersion parameter was fitted to its own observations in both arms. The Japan NB2 shape was 3.719 in the shared fit and 4.801 in the Japan-only fit. The US PCR concentration was 84.044 in the shared fit and 84.348 in the US-only fit. [Configured joint fit](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Country fit reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

Positive differences favor the shared fit. The shared score uses its fitted dispersion in both comparisons. The common-dispersion comparison changes the scoring distribution of the country-specific forecast while holding its fitted mean trajectory fixed.

| Location | Shared score | Country score, own dispersion | Shared gain, own dispersion | Country score, shared dispersion | Shared gain, shared dispersion |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −396.33 | −462.79 | +66.46 | −424.79 | +28.46 |
| Okinawa | −216.52 | −211.00 | −5.52 | −211.81 | −4.71 |
| HHS Region 1 | −215.35 | −224.93 | +9.58 | −224.81 | +9.46 |
| HHS Region 5 | −269.28 | −270.95 | +1.67 | −270.96 | +1.68 |

## Training and interpretation

The two country-specific fits improved training log likelihood relative to the shared fit on their respective retained locations. Both improvements persisted when scoring those training trajectories at the shared fit's dispersion.

| Training contribution | Complete weeks | Shared | Country, own dispersion | Country, shared dispersion |
| --- | ---: | ---: | ---: | ---: |
| Japan | 414 | −1868.98 | −1825.19 | −1829.86 |
| US | 416 | −1464.49 | −1450.78 | −1450.78 |

Each fit used eight seeded starts. The selected maximum absolute gradients were `2.82e-7` (shared), `7.03e-10` (Japan) and `1.28e-6` (US), all within P8's `1e-4` cutoff. The spreads across the three best start objectives were `2.76e-7`, `2.02e-8` and `3.63e-7`, respectively. These diagnostics support the selected endpoints and leave global optimality open. [Optimisation criterion](../notes/decisions.md#provisional-defaults-before-the-freeze)

Each fit centres and scales its climate predictors using the retained locations' 2013–2016 weather. In raw units, the slope pairs per °C and per g/kg of specific humidity were (−0.01283, +0.01972) for the shared fit, (−0.02181, +0.02766) for Japan and (−0.00529, −0.00233) for the US. For a given raw slope vector `b`, a country with weather centre `μ_c` and scale `σ_c` can represent the shared line using slopes `b .* σ_c` and intercept `a_i + b ⋅ (μ_c − μ_joint)` at each retained location. The mapped shared point and both saved country endpoints were interior to the active bounds. The mapped intercepts ranged from 0.622 to 0.695, and the largest mapped absolute weight was 0.138. The maximum difference in daily log reproduction between the original and mapped shared point was `2.22e-16`. This establishes nesting at the actual shared fit with its nuisance values and dispersion carried into each country.

The training gains and tuning losses at three locations are consistent with a benefit from pooling in this tuning year. Common-dispersion scoring accounts for the direct effect of dispersion on the log mass. Both fixed trajectories still reflect the nuisance and dispersion estimates from their original training fits. Interpretation is limited to 2017 temporal forecasts for locations that contributed to both fits.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned pilot-profile environment at `0763311`. Set absolute paths `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs, `TRAINING_CSV` and `TUNING_CSV` to the separate baseline temporal exports for 2013–2016 and 2017, and `RSV_JULIA` to the executable. Set `SAVED_TEMPORAL` to the #432 `temporal/` artifact and `SAVED_COUNTRY` to the country-fit artifact containing `without-us/` and `without-japan/`. Each fit parent needs `linear/{run.toml,parameters.toml}` and `tuning/{run.toml,weeks.csv}`. Set `OUTPUT` to a new directory with an existing parent. [Shared fit and staged exports](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Country-only fits](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

<details>
<summary>Replay the fits, verify the matched weeks and compute both scores</summary>

```bash
set -euo pipefail
export OPENBLAS_NUM_THREADS=1
recipe=$(mktemp)
trap 'rm -f "$recipe"' EXIT
cat > "$recipe" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

function select_observations(source, destination, locations)
    open(destination, "w") do io
        open(source) do input
            print(io, readline(input; keep=true))
            for line in eachline(input; keep=true)
                first(split(line, ','; limit=2)) in locations && print(io, line)
            end
        end
    end
    return destination
end

function read_comparison_fit(files, weather, directory; expected_config=nothing)
    loaded = load_pilot_tuning_fit(files, weather, joinpath(directory, "linear"); expected_config)
    record = loaded.fit_record
    @assert (record["variant"], record["japan_law"], record["pcr_law"], record["lag_days"],
             record["screen"], record["history_max"]) == ("linear", "nb2_offset", "beta_binomial", 0, "baseline", 0.02)
    @assert record["selected_fit"]["converged"] && record["selected_fit"]["gradient_maximum"] <= 1e-4
    @assert all(local_fit -> local_fit["weights"] == loaded.parameters["weights"],
                values(loaded.parameters["locations"]))
    own = tuning_score_rows(loaded.panel, loaded.parameters, record)
    @assert isapprox(sum(row.training_log_likelihood for row in own),
                     -record["selected_fit"]["objective"]; atol=1e-6, rtol=0)

    reference_run = joinpath(directory, "tuning", "run.toml")
    reference_weeks = joinpath(directory, "tuning", "weeks.csv")
    reference = TOML.parsefile(reference_run)
    @assert all(reference[key] == value for (key, value) in loaded.observation_digests)
    fit_run_sha = digest(joinpath(directory, "linear", "run.toml"))
    fit_parameters_sha = digest(joinpath(directory, "linear", "parameters.toml"))
    index = only(findall(fit -> fit["variant"] == "linear" && fit["run_sha256"] == fit_run_sha &&
                         fit["parameters_sha256"] == fit_parameters_sha, reference["fits"]))
    saved = filter(row -> row["fit"] == string(index), plain_csv(read(reference_weeks, String)))
    published = [(row["location_id"], Date(row["week_start"]), Date(row["week_end"])) for row in saved]
    replayed = [(week.location_id, week.week_start, week.week_end) for row in own for week in row.tuning]
    @assert published == replayed
    error_max = maximum(abs(a.log_score - parse(Float64, b["log_score"]))
                       for (a, b) in zip((week for row in own for week in row.tuning), saved))
    @assert error_max <= 1e-9
    metadata = Dict("fit_run_sha256" => fit_run_sha, "fit_parameters_sha256" => fit_parameters_sha,
                    "reference_run_sha256" => digest(reference_run),
                    "reference_weeks_sha256" => digest(reference_weeks),
                    "max_reference_week_error" => error_max,
                    "observations" => loaded.observation_digests, "fit_record" => record)
    return (; loaded..., metadata)
end

function check_bounds(parameters, record, dispersion_key)
    @assert maximum(abs, parameters["weights"]) < CLIMATE_GUARD
    bound_key = dispersion_key == "japan_nb2_shape" ? "japan_shape_bounds" : "pcr_concentration_bounds"
    lower, upper = record[bound_key]
    @assert lower < parameters[dispersion_key] < upper
    for local_fit in values(parameters["locations"])
        history = local_fit["daily_prehistory_fraction"]
        s_coordinate = local_fit["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        nuisance = [local_fit["log_intercept"], s_coordinate, log(history), log(local_fit["reporting_scale"])]
        @assert all(record["local_lower_bounds"] .< nuisance .< record["local_upper_bounds"])
    end
end

function compare_country(shared, local_fit, dispersion_key, locations)
    fixed_settings = ("generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass",
                      "daily_waning", "daily_importation_fraction", "prehistory_days", "pcr_background",
                      "local_lower_bounds", "local_upper_bounds", "japan_shape_bounds", "pcr_concentration_bounds")
    @assert all(shared.fit_record[key] == local_fit.fit_record[key] for key in fixed_settings)
    # Standardisation changes the weights and the offset of the same raw-weather line.
    raw_slopes = shared.parameters["weights"] ./ shared.fit_record["weather_sd"]
    mapped_weights = raw_slopes .* local_fit.fit_record["weather_sd"]
    intercept_shift = dot(raw_slopes, local_fit.fit_record["weather_mean"] - shared.fit_record["weather_mean"])
    mapped = deepcopy(shared.parameters)
    mapped["weights"] = mapped_weights
    filter!(pair -> first(pair) in locations, mapped["locations"])
    for parameters in values(mapped["locations"])
        parameters["weights"] = mapped_weights
        parameters["log_intercept"] += intercept_shift
    end
    check_bounds(shared.parameters, shared.fit_record, dispersion_key)
    check_bounds(local_fit.parameters, local_fit.fit_record, dispersion_key)
    check_bounds(mapped, local_fit.fit_record, dispersion_key)
    shared_dispersion = shared.parameters[dispersion_key]
    local_dispersion = local_fit.parameters[dispersion_key]
    results = map(locations) do id
        a = only(filter(row -> row.id == id, shared.panel))
        b = only(filter(row -> row.id == id, local_fit.panel))
        @assert a.rows == b.rows && a.weeks == b.weeks && a.days == b.days
        predict(row, parameters, record) = fixed_fit_predictions(row, parameters, record).means
        shared_means = predict(a, shared.parameters, shared.fit_record)
        country_means = predict(b, local_fit.parameters, local_fit.fit_record)
        mapped_means = predict(b, mapped, local_fit.fit_record)
        @assert all(isapprox.(shared_means, mapped_means; atol=1e-8, rtol=1e-10))

        own_intercept = shared.parameters["locations"][id]["log_intercept"]
        mapped_intercept = mapped["locations"][id]["log_intercept"]
        forcing_error = maximum(abs, (own_intercept .+ shared.parameters["weights"]' * a.features) .-
                                    (mapped_intercept .+ mapped_weights' * b.features))
        @assert forcing_error < 1e-12
        mass(means, dispersion) = exact_training_mass.(a.observations, means,
                                                        Ref((shape=dispersion, concentration=dispersion)))
        shared_mass = mass(shared_means, shared_dispersion)
        country_mass = mass(country_means, local_dispersion)
        common_mass = mass(country_means, shared_dispersion)
        @assert all(isfinite, Iterators.flatten((shared_mass, country_mass, common_mass)))

        training = findall(row -> row["strict_period"] == "train", a.rows)
        tuning = findall(row -> row["strict_period"] == "tune", a.rows)
        first_week = Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
        keys = [(Date(row["week_start"]), Date(row["week_end"])) for row in a.rows[tuning]]
        @assert keys == [(start, start + Day(6)) for start in (first_week .+ Week.(0:51))]
        weeks = [(id, start, finish, shared_mass[i], country_mass[i], common_mass[i])
                 for ((start, finish), i) in zip(keys, tuning)]
        training_shared, training_country, training_country_common =
            map(masses -> sum(masses[training]), (shared_mass, country_mass, common_mass))
        tuning_shared, tuning_country, tuning_country_common =
            map(masses -> sum(masses[tuning]), (shared_mass, country_mass, common_mass))
        totals = (; location=id, training_weeks=length(training), training_shared, training_country,
                  training_country_common, tuning_weeks=length(tuning), tuning_shared, tuning_country,
                  tuning_country_common, own_gain=tuning_shared-tuning_country,
                  common_gain=tuning_shared-tuning_country_common)
        return (; totals, weeks, forcing_error, mapped_intercept)
    end
    @assert sum(row.totals.training_country for row in results) >= sum(row.totals.training_shared for row in results)
    metadata = merge(local_fit.metadata, Dict(
        "dispersion_key" => dispersion_key, "shared_dispersion" => shared_dispersion,
        "country_dispersion" => local_dispersion,
        "country_raw_slopes" => local_fit.parameters["weights"] ./ local_fit.fit_record["weather_sd"],
        "nested_shared_weights" => mapped_weights,
        "nested_shared_intercepts" => Dict(row.totals.location => row.mapped_intercept for row in results),
        "nested_max_log_reproduction_error" => maximum(row.forcing_error for row in results)))
    return (; results, metadata)
end

demography, training, tuning, weather, temporal, countries, output = ARGS
@assert !ispath(output)
started = now(UTC)
config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "linear-temporal.toml"))
shared = read_comparison_fit(RetainedObservationFiles(demography, training, tuning), weather, temporal;
                             expected_config=config)
comparisons = mktempdir() do scratch
    map((("without-us", "japan_nb2_shape", ["JP-01", "JP-47"]),
         ("without-japan", "pcr_concentration", ["hhs1", "hhs5"]))) do (directory, dispersion_key, locations)
        split_dir = mkdir(joinpath(scratch, directory))
        retained_training = select_observations(training, joinpath(split_dir, "training.csv"), locations)
        retained_tuning = select_observations(tuning, joinpath(split_dir, "tuning.csv"), locations)
        files = RetainedObservationFiles(demography, retained_training, retained_tuning)
        local_fit = read_comparison_fit(files, weather, joinpath(countries, directory))
        @assert local_fit.fit_record["locations"] == locations
        compare_country(shared, local_fit, dispersion_key, locations)
    end
end
rows = reduce(vcat, [country.results for country in comparisons])
mkdir(output)
scores = joinpath(output, "scores.csv")
weeks = joinpath(output, "weeks.csv")
open(scores, "w") do io
    csv(io, keys(first(rows).totals)...)
    for row in rows
        csv(io, values(row.totals)...)
    end
end
open(weeks, "w") do io
    csv(io, "location", "start", "end", "shared", "country", "country_at_shared_dispersion")
    for row in rows, week in row.weeks
        csv(io, week...)
    end
end
run = Dict("synthetic" => false, "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
           "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
           "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
           "started_at_utc" => started, "finished_at_utc" => now(UTC), "recipe_sha256" => digest(@__FILE__),
           "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
           "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
           "shared_raw_slopes" => shared.parameters["weights"] ./ shared.fit_record["weather_sd"],
           "shared" => shared.metadata, "country" => [result.metadata for result in comparisons],
           "scores_sha256" => digest(scores), "weeks_sha256" => digest(weeks))
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$recipe" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_TEMPORAL" "$SAVED_COUNTRY" "$OUTPUT"
```

</details>

The country subsets matched the recorded training and tuning digests. The scorer matched counts, exposures and native-week keys at all four locations, checked population balance and replayed all 416 saved tuning masses within `6.83e-13` log units. The command writes `scores.csv`, `weeks.csv` and `run.toml` with input and fit digests, settings, original start diagnostics and the affine mapping check. Only isolated observation exports through 2017 were used.
