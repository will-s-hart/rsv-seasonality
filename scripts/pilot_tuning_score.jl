#!/usr/bin/env julia
# Run with --project=environments/pilot-profile on saved training-only fits.
include("pilot_training_fit.jl")

function fixed_fit_predictions(row, parameters, fit_record; site_counts=nothing, fitted_location=row.id)
    local_fit = parameters["locations"][fitted_location]
    delay = Geo.is_japan(row.id) ? DELAYS.japan : DELAYS.us
    weights = local_fit["weights"]
    # TOML reads a saved empty coefficient array without an element type.
    weights, features = isempty(weights) ? (similar(row.features, 0), row.features) :
                        model_features(weights, row.features)
    result = training_reports(weights, features, row.demo, MODEL, delay;
                              intercept=local_fit["log_intercept"],
                              susceptible_fraction=local_fit["opening_susceptible_fraction"],
                              prehistory_daily_fraction=local_fit["daily_prehistory_fraction"],
                              log_reporting=log(local_fit["reporting_scale"]),
                              waning=WANING, importation_fraction=IMPORTATION_FRACTION,
                              prehistory_days=HISTORY_DAYS)
    means = weekly_totals(result.daily, row.weeks)
    if Geo.is_japan(row.id) && fit_record["japan_law"] == "nb2_offset"
        sites = site_counts === nothing ? [obs.sites.network_sites for obs in row.observations] : site_counts
        means = means .* sites
    end
    return (; result..., means)
end

function check_tuning_training_input(fit_record, input_digests)
    fit_export = get(fit_record, "training_observations_sha256", nothing)
    fit_weekly = get(fit_record, "weekly_sha256", nothing)
    input_weekly = get(input_digests, "weekly_sha256", nothing)
    if input_weekly !== nothing
        fit_weekly == input_weekly || throw(ArgumentError("training and tuning weekly panel digests disagree"))
    end
    if fit_export === nothing
        input_weekly !== nothing ||
            throw(ArgumentError("a fit without a retained training digest needs its original pinned bundle"))
    else
        fit_export == input_digests["training_observations_sha256"] ||
            throw(ArgumentError("tuning must use the exact training observations recorded by the fit"))
    end
    return nothing
end

function read_pilot_tuning_fit(fit_directory; expected_config=nothing)
    fit_record = TOML.parsefile(joinpath(fit_directory, "run.toml"))
    parameters = TOML.parsefile(joinpath(fit_directory, "parameters.toml"))
    check_pilot_tuning_fit(fit_directory, fit_record, parameters; expected_config)
    return (; fit_record, parameters)
end

function check_pilot_tuning_fit(fit_directory, fit_record, parameters; expected_config=nothing, synthetic=false)
    if expected_config !== nothing
        defaults = Dict("reproduction_number_floor" => DEFAULT_REPRODUCTION_NUMBER_FLOOR)
        for (key, expected_value) in merge(defaults, expected_config.config)
            actual_value = get(fit_record, key, get(defaults, key, nothing))
            matches = key == "locations" && actual_value isa Vector ?
                sort(actual_value) == sort(expected_value) : actual_value == expected_value
            matches ||
                throw(ArgumentError("$fit_directory does not match its tuning configuration: $key"))
        end
        for key in ("hidden_units", "l2_penalty", "deviation_l2_penalty")
            haskey(fit_record, key) == haskey(expected_config.config, key) ||
                throw(ArgumentError("$fit_directory does not match its tuning configuration: $key"))
        end
    end
    fit_record["training_only"] === true && fit_record["synthetic"] === synthetic ||
        throw(ArgumentError("expected a training-only fit matching the synthetic setting"))
    fit_record["training_bounds"] == [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))] ||
        throw(ArgumentError("fit did not use the provisional training period"))
    variant, japan_law, pcr_law = (fit_record[key] for key in ("variant", "japan_law", "pcr_law"))
    variant in TRAINING_VARIANTS && japan_law in JAPAN_LAWS && pcr_law in PCR_LAWS ||
        throw(ArgumentError("unsupported training model or observation law"))
    hidden_units, l2_penalty, deviation_l2_penalty = (get(fit_record, key, nothing) for key in
        ("hidden_units", "l2_penalty", "deviation_l2_penalty"))
    check_neural_settings(variant, hidden_units, l2_penalty, deviation_l2_penalty)
    screen, lag, locations = (fit_record[key] for key in ("screen", "lag_days", "locations"))
    screen == "baseline" && lag in 0:7 || throw(ArgumentError("unsupported training screen or lag"))
    !isempty(locations) && all(in(IDS), locations) && allunique(locations) ||
        throw(ArgumentError("invalid fitted locations"))
    Set(keys(parameters["locations"])) == Set(locations) ||
        throw(ArgumentError("saved parameters disagree with the fitted locations"))
    if variant in NEURAL_VARIANTS
        weights = parameters["weights"]
        weights_per_unit = variant == "country_mixed_neural" ? 5 : 4
        length(weights) == weights_per_unit * hidden_units &&
            all(local_fit -> local_fit["weights"] == weights, values(parameters["locations"])) ||
            throw(ArgumentError("saved weights disagree with the fitted neural architecture"))
    end
    (japan_law != "nb2_offset" || !any(Geo.is_japan, locations) || haskey(parameters, "japan_nb2_shape")) &&
        (pcr_law != "beta_binomial" || all(Geo.is_japan, locations) || haskey(parameters, "pcr_concentration")) ||
        throw(ArgumentError("missing fitted observation dispersion"))
    return nothing
end

function load_pilot_tuning_fit(observations, weather, fit_directory; expected_config=nothing)
    (; fit_record, parameters) = read_pilot_tuning_fit(fit_directory; expected_config)
    return load_pilot_tuning_fit(observations, weather, fit_record, parameters)
end

function load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    screen, lag, locations = (fit_record[key] for key in ("screen", "lag_days", "locations"))
    variant, hidden_units = fit_record["variant"], get(fit_record, "hidden_units", nothing)
    inputs = fit_observations(observations, screen, locations; tuning=true)
    check_tuning_training_input(fit_record, inputs.digests)
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), lag, locations; tuning=true)
    panel = training_fit_panel(panel, variant; hidden_units, reference=ref.standardised)
    (fit_record["weather_sha256"] == Geo.REGIONAL_SHA &&
     all(row -> fit_record["demography_sha256"][row.id] == row.demography_sha256, panel)) ||
        throw(ArgumentError("training fit and tuning input digests disagree"))
    (vec(ref.centre) ≈ fit_record["weather_mean"] && vec(ref.scale) ≈ fit_record["weather_sd"]) ||
        throw(ArgumentError("training fit and scorer use different weather scaling"))
    return (; panel, parameters, fit_record, observation_digests=inputs.digests)
end

function tuning_score_rows(panel, parameters, fit_record; dispersion=nothing)
    if isnothing(dispersion)
        shape = get(parameters, "japan_nb2_shape", JAPAN_SHAPE)
        concentration = fit_record["pcr_law"] == "beta_binomial" ? get(parameters, "pcr_concentration", nothing) : nothing
        dispersion = (; shape, concentration)
    end
    map(panel) do row
        prediction = fixed_fit_predictions(row, parameters, fit_record)
        population_balance_error(prediction.trajectory, row.demo) < 1e-10 || error("Population balance failed")
        masses = [exact_training_mass(obs, mean, dispersion)
                  for (obs, mean) in zip(row.observations, prediction.means)]
        at_training = findall(r -> r["strict_period"] == "train", row.rows)
        at_tuning = findall(r -> r["strict_period"] == "tune", row.rows)
        isempty(at_training) && error("No eligible training weeks for $(row.id)")
        isempty(at_tuning) && error("No eligible tuning weeks for $(row.id)")
        tuning = map(at_tuning) do i
            (; location_id=row.id, week_start=Date(row.rows[i]["week_start"]),
               week_end=Date(row.rows[i]["week_end"]), log_score=masses[i])
        end
        (; location_id=row.id, training_weeks=length(at_training),
           training_log_likelihood=sum(masses[at_training]), tuning)
    end
end

function run_tuning_score(observations, weather, output, fit_directories; configuration=nothing)
    isempty(fit_directories) && throw(ArgumentError("supply at least one training fit directory"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    fit_inputs = map(enumerate(fit_directories)) do (i, directory)
        expected_config = configuration === nothing ? nothing : configuration.training[i]
        (; fit_record, parameters) = read_pilot_tuning_fit(directory; expected_config)
        (; directory, expected_config, record=fit_record, parameters)
    end
    fits = map(fit_inputs) do fit
        (; directory, expected_config, record, parameters) = fit
        loaded = load_pilot_tuning_fit(observations, weather, record, parameters)
        scores = tuning_score_rows(loaded.panel, loaded.parameters, record)
        isapprox(sum(row.training_log_likelihood for row in scores), record["selected_fit"]["log_likelihood"];
                 atol=1e-6, rtol=0) || error("Saved parameters do not reproduce the training score")
        keys = [(week.location_id, week.week_start, week.week_end) for row in scores for week in row.tuning]
        settings = Dict(key => record[key] for key in
                        ("commit", "variant", "japan_law", "pcr_law", "lag_days", "locations", "screen",
                         "seed", "starts", "selected_fit", "start_diagnostics"))
        for key in ("hidden_units", "l2_penalty", "deviation_l2_penalty")
            haskey(record, key) && (settings[key] = record[key])
        end
        settings["run_sha256"] = digest(joinpath(directory, "run.toml"))
        settings["parameters_sha256"] = digest(joinpath(directory, "parameters.toml"))
        if expected_config !== nothing
            settings["run_configuration"] = expected_config.config
            settings["run_configuration_sha256"] = expected_config.sha256
        end
        (; scores, keys, settings, record, loaded.observation_digests)
    end
    all(fit -> fit.keys == fits[1].keys, fits) || error("Training fits must share the same tuning weeks")
    all(fit -> fit.observation_digests == fits[1].observation_digests, fits) ||
        error("Compared fits must use the same observation exports")

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "score"))
        open(joinpath(result, "locations.csv"), "w") do totals
            open(joinpath(result, "weeks.csv"), "w") do weeks
                csv(totals, "fit", "variant", "japan_law", "pcr_law", "lag_days", "location_id",
                    "training_weeks", "training_log_likelihood", "tuning_weeks", "tuning_log_score",
                    "training_converged", "training_gradient_maximum")
                csv(weeks, "fit", "location_id", "week_start", "week_end", "log_score")
                for (i, fit) in enumerate(fits), row in fit.scores
                    record = fit.record
                    selected = record["selected_fit"]
                    csv(totals, i, record["variant"], record["japan_law"], record["pcr_law"], record["lag_days"],
                        row.location_id, row.training_weeks, row.training_log_likelihood, length(row.tuning),
                        sum(week -> week.log_score, row.tuning), selected["converged"], selected["gradient_maximum"])
                    for week in row.tuning
                        csv(weeks, i, week.location_id, week.week_start, week.week_end, week.log_score)
                    end
                end
            end
        end
        input = fits[1].record
        run = Dict{String,Any}(
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            fits[1].observation_digests..., "weather_sha256" => input["weather_sha256"],
            "demography_sha256" => input["demography_sha256"], "synthetic" => false,
            "training_bounds" => input["training_bounds"],
            "tuning_bounds" => [string(first(TUNING_PERIOD)), string(last(TUNING_PERIOD))],
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
            "fits" => [fit.settings for fit in fits],
        )
        if configuration !== nothing
            run["run_configuration"] = configuration.config
            run["run_configuration_sha256"] = configuration.sha256
        end
        open(io -> TOML.print(io, run; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

function run_configured_tuning_score(observations, weather, output, path, fit_directories)
    configuration = read_pilot_run_config(path, (training_configurations=Vector,))
    files = configuration.config["training_configurations"]
    length(files) == length(fit_directories) && !isempty(files) ||
        throw(ArgumentError("supply one fit directory for each configured training fit"))
    all(file -> file isa String && !isempty(file) && !isabspath(file), files) ||
        throw(ArgumentError("training configurations must be paths relative to the tuning configuration"))
    training = [read_training_fit_configuration(joinpath(dirname(path), file)) for file in files]
    return run_tuning_score(observations, weather, output, fit_directories;
                            configuration=(; configuration..., training))
end

if abspath(PROGRAM_FILE) == @__FILE__
    input, args = fit_observation_args(ARGS; tuning=true)
    length(args) >= 3 ||
        error("usage: pilot_tuning_score.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV} WEATHER NEW_OUTPUT TRAINING_FIT [TRAINING_FIT ...]")
    if args[3] == "--config"
        length(args) >= 5 || error("--config needs a tuning TOML followed by fit directories in the configured order")
        run_configured_tuning_score(input, args[1], args[2], args[4], args[5:end])
    else
        run_tuning_score(input, args[1:2]..., args[3:end])
    end
end
