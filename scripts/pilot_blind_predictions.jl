# Shared blind prediction pipeline for temporal and single-location folds.
include("pilot_tuning_score.jl")

const PILOT_EVALUATION_PERIOD = Date(2018, 1, 1):Day(1):Date(2019, 12, 31)
const PREDICTION_EXPOSURE_HEADER = "location_id,source_id,source_version,source_week_code,week_start,week_end," *
    "first_model_day,last_model_day,strict_period,denominator_kind,denominator"
const PREDICTION_DISTRIBUTIONS_HEADER =
    "target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration"

const PREDICTION_ARGUMENTS = "TRAINING_CONFIG FIT_DIRECTORY FIT_RUN_SHA256 " *
    "FIT_PARAMETERS_SHA256 DEMOGRAPHY WEATHER EXPOSURE_CSV NEW_OUTPUT"

function read_prediction_pinned(path, pin)
    contents = read(path, String)
    bytes2hex(sha256(contents)) == pin || throw(ArgumentError("$(basename(path)): SHA-256 mismatch"))
    return contents
end

function blind_prediction_weeks(exposure, locations; include_calibration=false)
    first(split(exposure, '\n'; limit=2)) == PREDICTION_EXPOSURE_HEADER ||
        throw(ArgumentError("expected the outcome-free target exposure columns"))
    seen = Set{Tuple{String,Date}}()
    rows = []
    for row in plain_csv(exposure)
        id = row["location_id"]
        id in locations || throw(ArgumentError("unexpected prediction location $id"))
        start, stop = Date(row["week_start"]), Date(row["week_end"])
        first_day = Dates.value(start - Geo.opening(id)) + 1
        first_day >= 1 && mod(first_day - 1, 7) == 0 && stop == start + Day(6) &&
            parse(Int, row["first_model_day"]) == first_day && parse(Int, row["last_model_day"]) == first_day + 6 ||
            throw(ArgumentError("invalid native week or model days for $id on $start"))
        key = (id, start)
        key in seen && throw(ArgumentError("duplicate native week for $id on $start"))
        push!(seen, key)
        in_evaluation = first(PILOT_EVALUATION_PERIOD) <= start <= stop <= last(PILOT_EVALUATION_PERIOD)
        in_evaluation == (row["strict_period"] == "holdout") ||
            throw(ArgumentError("evaluation period and exposure label disagree for $id on $start"))
        calibration = include_calibration && first(Geo.REFERENCE) <= start <= stop <= last(Geo.REFERENCE)
        if include_calibration && calibration != (row["strict_period"] == "train")
            throw(ArgumentError("calibration period and exposure label disagree for $id on $start"))
        end
        (in_evaluation || calibration) || continue
        source, kind = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites") :
                                        ("NREVSS:52kb-ccu2", "reported_tests")
        row["source_id"] == source && row["denominator_kind"] == kind ||
            throw(ArgumentError("unexpected exposure stream for $id on $start"))
        denominator = row["denominator"]
        isempty(denominator) && continue
        n = parse(Int, denominator)
        n >= 0 || throw(ArgumentError("negative exposure for $id on $start"))
        n == 0 && continue
        push!(rows, (; id, start, stop, days=first_day:first_day+6, denominator=n, calibration))
    end
    Set(row.id for row in rows if !row.calibration) == Set(locations) ||
        throw(ArgumentError("evaluation exposure must cover the requested prediction locations"))
    if include_calibration && !any(row -> row.calibration, rows)
        throw(ArgumentError("the single-location exposure must include eligible calibration weeks"))
    end
    return sort!(rows; by=row -> (row.id, row.start))
end

function matches_prediction_kernel(saved, expected)
    saved isa AbstractVector && length(saved) == length(expected) || return false
    # Discretization and normalization can differ by roundoff between Julia versions.
    tolerance = eps(eltype(expected))
    return all(zip(saved, expected)) do (mass, reference)
        mass isa Real && !(mass isa Bool) && 0 <= mass <= 1 && abs(mass - reference) <= tolerance
    end
end

function check_blind_fit_conventions(fit_record, retained)
    fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial" &&
        fit_record["lag_days"] == 0 && fit_record["screen"] == "baseline" &&
        Set(fit_record["locations"]) == Set(retained) ||
        throw(ArgumentError("expected the retained fold and baseline observation design at zero lag"))
    fit = fit_record["selected_fit"]
    gradient = fit["gradient_maximum"]
    fit["converged"] === true && gradient isa Real && !(gradient isa Bool) && 0 <= gradient <= 1e-4 ||
        throw(ArgumentError("the prediction fit must meet the gradient criterion"))
    conventions = (daily_waning=WANING, daily_importation_fraction=IMPORTATION_FRACTION,
                   prehistory_days=HISTORY_DAYS, pcr_background="reported_tests")
    all(get(fit_record, string(key), nothing) == value for (key, value) in pairs(conventions)) ||
        throw(ArgumentError("saved fit and predictor conventions disagree"))
    kernels = (generation_mass=MODEL.generation.mass, recovery_mass=MODEL.recovery.mass,
               japan_delay_mass=DELAYS.japan.mass, us_delay_mass=DELAYS.us.mass)
    for (key, expected) in pairs(kernels)
        matches_prediction_kernel(get(fit_record, string(key), nothing), expected) ||
            throw(ArgumentError("saved fit and predictor kernel disagree: $key"))
    end
    return nothing
end

function blind_fit_role(fit_record, retained; temporal=false)
    check_blind_fit_conventions(fit_record, retained)
    variant = fit_record["variant"]
    variant == "no_climate" && return "baseline"
    variant == "linear" && return "comparison"
    variant == "shared_neural" && temporal && return "shared-neural"
    throw(ArgumentError("unsupported blind prediction variant for this fold"))
end

function blind_distribution_rows(target, id, fitted_location, weeks, weather, reference, demography,
                                 fit_record, parameters, demography_pins)
    days = Geo.opening(id):Day(1):last(weeks).stop
    row = pilot_predictor_row(id, days, [week.days for week in weeks], weather, reference, 0, demography)
    row.demography_sha256 == demography_pins[id] ||
        throw(ArgumentError("the prediction demography differs from the pinned release for $id"))
    if target == "none" && row.demography_sha256 != fit_record["demography_sha256"][id]
        throw(ArgumentError("the prediction demography differs from the pinned fit demography for $id"))
    end
    fitted_row = only(training_fit_panel([row], fit_record["variant"];
        hidden_units=get(fit_record, "hidden_units", nothing), reference=reference.standardised))
    japan = Geo.is_japan(id)
    site_counts = japan ? [week.denominator for week in weeks] : nothing
    prediction = fixed_fit_predictions(fitted_row, parameters, fit_record; site_counts, fitted_location)
    population_balance_error(prediction.trajectory, row.demo) < 1e-10 ||
        error("Population balance failed for $id")
    return map(weeks, prediction.means) do week, mean
        fields = if japan
            law = NB2(mean, parameters["japan_nb2_shape"])
            ("nb2", law.mu, law.phi, "", "")
        else
            p = conditional_test_positivity(mean, week.denominator)
            law = BetaBinomialPositivity(p, parameters["pcr_concentration"])
            ("beta_binomial", "", "", law.p, law.concentration)
        end
        return (; week.calibration, line=join((target, id, week.start, week.stop, fields...), ','))
    end
end

function write_blind_distributions(path, rows)
    open(path, "w") do io
        println(io, PREDICTION_DISTRIBUTIONS_HEADER)
        foreach(row -> println(io, row.line), rows)
    end
end

run_temporal_predictions(args...; kwargs...) = run_blind_predictions("none", args...; kwargs...)

function run_same_country_predictions(target, args...; kwargs...)
    target in IDS || throw(ArgumentError("expected a single same-country target location"))
    return run_blind_predictions(target, args...; kwargs...)
end

function run_blind_predictions(target, config_path, fit_directory, run_pin, parameters_pin, demography,
                               weather_path, exposure_path, output;
                               inventory=TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml")),
                               synthetic=false)
    ispath(output) && throw(ArgumentError("choose a new prediction output directory"))
    started_at = now(UTC)
    temporal = target == "none"
    retained = Geo.retained_locations(target)
    locations = temporal ? IDS : (target,)
    donor = temporal ? nothing : only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    configuration = read_training_fit_configuration(config_path)
    fit_record = TOML.parse(read_prediction_pinned(joinpath(fit_directory, "run.toml"), run_pin))
    parameters = TOML.parse(read_prediction_pinned(joinpath(fit_directory, "parameters.toml"), parameters_pin))
    check_pilot_tuning_fit(fit_directory, fit_record, parameters; expected_config=configuration, synthetic)
    get(fit_record, "run_configuration_sha256", nothing) == configuration.sha256 ||
        throw(ArgumentError("the fit recipe differs from the supplied training configuration"))
    role = blind_fit_role(fit_record, retained; temporal)
    if role == "shared-neural"
        linear_config = TOML.parsefile(joinpath(ROOT, "configs", "frozen", "linear-temporal.toml"))
        neural_config = merge(linear_config, Dict("variant" => "shared_neural", "hidden_units" => 4, "l2_penalty" => 0.1))
        configuration.config == neural_config ||
            throw(ArgumentError("expected the preregistered four-unit shared-neural temporal configuration"))
    end
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    get(fit_record, "weekly_sha256", weekly_pin) == weekly_pin ||
        throw(ArgumentError("the prediction fit uses a different weekly release"))
    weather_pin = fit_record["weather_sha256"]
    (synthetic || weather_pin == Geo.REGIONAL_SHA) ||
        throw(ArgumentError("the prediction fit uses a different weather release"))
    weather = Geo.read_weather(weather_path; expected_sha256=weather_pin)
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"][target]
    weeks = blind_prediction_weeks(read_prediction_pinned(exposure_path, exposure_pin), locations;
                                   include_calibration=!temporal)
    demography_pins = inventory["pilot_demography"]["sha256"]
    reference = Geo.weather_reference(weather, retained)
    vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"] ||
        throw(ArgumentError("the fitted weather reference differs from the retained reference"))
    rows = map(locations) do id
        selected = filter(week -> week.id == id, weeks)
        fitted_location = temporal ? id : donor
        return blind_distribution_rows(target, id, fitted_location, selected, weather, reference, demography,
                                       fit_record, parameters, demography_pins)
    end
    distributions = reduce(vcat, rows)

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "prediction"))
        distribution_path = joinpath(result, "distributions.csv")
        write_blind_distributions(distribution_path, distributions)
        prediction_pin = digest(distribution_path)
        evaluation_pin = prediction_pin
        if !temporal
            evaluation_path = joinpath(result, "evaluation-distributions.csv")
            write_blind_distributions(evaluation_path, filter(row -> !row.calibration, distributions))
            evaluation_pin = digest(evaluation_path)
        end
        record = Dict(
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "synthetic" => synthetic,
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
            "target" => target, "role" => role, "screen" => "baseline",
            "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => exposure_pin,
            "prediction_sha256" => prediction_pin, "evaluation_score_inputs_sha256" => evaluation_pin,
            "training_run_sha256" => run_pin, "training_parameters_sha256" => parameters_pin,
            "weather_sha256" => weather_pin,
            "demography_sha256" => Dict(id => demography_pins[id] for id in locations),
            "training_bounds" => fit_record["training_bounds"],
            "evaluation_bounds" => [string(first(PILOT_EVALUATION_PERIOD)), string(last(PILOT_EVALUATION_PERIOD))],
            "run_configuration" => configuration.config, "run_configuration_sha256" => configuration.sha256,
        )
        if !temporal
            record["donor"] = donor
            record["retained_locations"] = collect(retained)
        end
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end
