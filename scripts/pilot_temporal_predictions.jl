#!/usr/bin/env julia
# Propagate a pinned temporal fit from the native opening using outcome-free exposures.
include("pilot_tuning_score.jl")

const TEMPORAL_PERIOD = Date(2018, 1, 1):Day(1):Date(2019, 12, 31)
const TEMPORAL_EXPOSURE_HEADER = "location_id,source_id,source_version,source_week_code,week_start,week_end," *
    "first_model_day,last_model_day,strict_period,denominator_kind,denominator"
const TEMPORAL_DISTRIBUTIONS_HEADER =
    "target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration"

function read_temporal_pinned(path, pin)
    contents = read(path, String)
    bytes2hex(sha256(contents)) == pin || throw(ArgumentError("$(basename(path)): SHA-256 mismatch"))
    return contents
end

function temporal_prediction_weeks(exposure)
    first(split(exposure, '\n'; limit=2)) == TEMPORAL_EXPOSURE_HEADER ||
        throw(ArgumentError("expected the outcome-free target exposure columns"))
    seen = Set{Tuple{String,Date}}()
    rows = []
    for row in plain_csv(exposure)
        id = row["location_id"]
        id in IDS || throw(ArgumentError("unknown temporal location $id"))
        start, stop = Date(row["week_start"]), Date(row["week_end"])
        first_day = Dates.value(start - Geo.opening(id)) + 1
        first_day >= 1 && mod(first_day - 1, 7) == 0 && stop == start + Day(6) &&
            parse(Int, row["first_model_day"]) == first_day && parse(Int, row["last_model_day"]) == first_day + 6 ||
            throw(ArgumentError("invalid native week or model days for $id on $start"))
        key = (id, start)
        key in seen && throw(ArgumentError("duplicate native week for $id on $start"))
        push!(seen, key)
        in_evaluation = first(TEMPORAL_PERIOD) <= start <= stop <= last(TEMPORAL_PERIOD)
        in_evaluation == (row["strict_period"] == "holdout") ||
            throw(ArgumentError("evaluation period and exposure label disagree for $id on $start"))
        in_evaluation || continue
        source, kind = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites") :
                                        ("NREVSS:52kb-ccu2", "reported_tests")
        row["source_id"] == source && row["denominator_kind"] == kind ||
            throw(ArgumentError("unexpected exposure stream for $id on $start"))
        denominator = row["denominator"]
        isempty(denominator) && continue
        n = parse(Int, denominator)
        n >= 0 || throw(ArgumentError("negative exposure for $id on $start"))
        n == 0 && continue
        push!(rows, (; id, start, stop, days=first_day:first_day+6, denominator=n))
    end
    Set(row.id for row in rows) == Set(IDS) ||
        throw(ArgumentError("evaluation exposure must cover all four pilot locations"))
    return sort!(rows; by=row -> (row.id, row.start))
end

function temporal_fit_role(fit_record)
    fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial" &&
        fit_record["lag_days"] == 0 && fit_record["screen"] == "baseline" &&
        Set(fit_record["locations"]) == Set(IDS) ||
        throw(ArgumentError("expected the baseline four-location temporal observation design at zero lag"))
    fit = fit_record["selected_fit"]
    gradient = fit["gradient_maximum"]
    fit["converged"] === true && gradient isa Real && !(gradient isa Bool) && 0 <= gradient <= 1e-4 ||
        throw(ArgumentError("the temporal fit must meet the gradient criterion"))
    conventions = (generation_mass=MODEL.generation.mass, recovery_mass=MODEL.recovery.mass,
                   japan_delay_mass=DELAYS.japan.mass, us_delay_mass=DELAYS.us.mass,
                   daily_waning=WANING, daily_importation_fraction=IMPORTATION_FRACTION,
                   prehistory_days=HISTORY_DAYS, pcr_background="reported_tests")
    all(get(fit_record, string(key), nothing) == value for (key, value) in pairs(conventions)) ||
        throw(ArgumentError("saved fit and predictor conventions disagree"))
    variant = fit_record["variant"]
    variant == "no_climate" && return "baseline"
    variant == "linear" && return "comparison"
    throw(ArgumentError("the temporal comparison uses harmonics and linear weather"))
end

function write_temporal_distributions(io, weeks, weather, demography, fit_record, parameters, demography_pins)
    reference = Geo.weather_reference(weather, IDS)
    vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"] ||
        throw(ArgumentError("the fitted weather reference differs from the predictor reference"))
    println(io, TEMPORAL_DISTRIBUTIONS_HEADER)
    for id in IDS
        selected = filter(week -> week.id == id, weeks)
        days = Geo.opening(id):Day(1):last(selected).stop
        row = pilot_predictor_row(id, days, [week.days for week in selected], weather, reference, 0, demography)
        row.demography_sha256 == fit_record["demography_sha256"][id] == demography_pins[id] ||
            throw(ArgumentError("the prediction demography differs from the pinned fit demography for $id"))
        panel = training_fit_panel([row], fit_record["variant"])
        is_japan = Geo.is_japan(id)
        site_counts = is_japan ? [week.denominator for week in selected] : nothing
        prediction = fixed_fit_predictions(only(panel), parameters, fit_record; site_counts)
        population_balance_error(prediction.trajectory, row.demo) < 1e-10 ||
            error("Population balance failed for $id")
        for (week, mean) in zip(selected, prediction.means)
            if is_japan
                law = NB2(mean, parameters["japan_nb2_shape"])
                csv(io, "none", id, week.start, week.stop, "nb2", law.mu, law.phi, "", "")
            else
                p = conditional_test_positivity(mean, week.denominator)
                law = BetaBinomialPositivity(p, parameters["pcr_concentration"])
                csv(io, "none", id, week.start, week.stop, "beta_binomial", "", "", law.p, law.concentration)
            end
        end
    end
end

function run_temporal_predictions(config_path, fit_directory, run_pin, parameters_pin, demography,
                                  weather_path, exposure_path, output;
                                  inventory=TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml")),
                                  synthetic=false)
    ispath(output) && throw(ArgumentError("choose a new prediction output directory"))
    started_at = now(UTC)
    configuration = read_training_fit_configuration(config_path)
    fit_record = TOML.parse(read_temporal_pinned(joinpath(fit_directory, "run.toml"), run_pin))
    parameters = TOML.parse(read_temporal_pinned(joinpath(fit_directory, "parameters.toml"), parameters_pin))
    check_pilot_tuning_fit(fit_directory, fit_record, parameters; expected_config=configuration, synthetic)
    get(fit_record, "run_configuration_sha256", nothing) == configuration.sha256 ||
        throw(ArgumentError("the temporal fit recipe differs from the supplied training configuration"))
    role = temporal_fit_role(fit_record)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    get(fit_record, "weekly_sha256", weekly_pin) == weekly_pin ||
        throw(ArgumentError("the temporal fit uses a different weekly release"))
    weather_pin = fit_record["weather_sha256"]
    (synthetic || weather_pin == Geo.REGIONAL_SHA) ||
        throw(ArgumentError("the temporal fit uses a different weather release"))
    weather = Geo.read_weather(weather_path; expected_sha256=weather_pin)
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]
    weeks = temporal_prediction_weeks(read_temporal_pinned(exposure_path, exposure_pin))
    demography_pins = inventory["pilot_demography"]["sha256"]

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "prediction"))
        distribution_path = joinpath(result, "distributions.csv")
        open(distribution_path, "w") do io
            write_temporal_distributions(io, weeks, weather, demography, fit_record, parameters, demography_pins)
        end
        prediction_pin = digest(distribution_path)
        record = Dict(
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "synthetic" => synthetic,
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
            "target" => "none", "role" => role, "screen" => "baseline",
            "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => exposure_pin,
            "prediction_sha256" => prediction_pin, "evaluation_score_inputs_sha256" => prediction_pin,
            "training_run_sha256" => run_pin, "training_parameters_sha256" => parameters_pin,
            "weather_sha256" => weather_pin, "demography_sha256" => demography_pins,
            "training_bounds" => fit_record["training_bounds"],
            "evaluation_bounds" => [string(first(TEMPORAL_PERIOD)), string(last(TEMPORAL_PERIOD))],
            "run_configuration" => configuration.config, "run_configuration_sha256" => configuration.sha256,
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 8 || throw(ArgumentError(
        "usage: pilot_temporal_predictions.jl TRAINING_CONFIG FIT_DIRECTORY FIT_RUN_SHA256 " *
        "FIT_PARAMETERS_SHA256 DEMOGRAPHY WEATHER EXPOSURE_CSV NEW_OUTPUT"))
    run_temporal_predictions(ARGS...)
end
