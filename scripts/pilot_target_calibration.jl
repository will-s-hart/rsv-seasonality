#!/usr/bin/env julia
module PilotTargetCalibration

using Dates, SHA, TOML, RSVSeasonality

include("pilot_weather_directions.jl")
include("pilot_run_config.jl")

const CALIBRATION_FIELDS = (:location_id, :source_id, :source_version, :source_week_code,
    :week_start, :week_end, :first_model_day, :last_model_day, :strict_period, :denominator_kind,
    :denominator, :count)
const DISTRIBUTION_FIELDS = (:target, :location_id, :week_start, :week_end, :family,
    :expected_reports, :nb2_shape, :probability, :concentration)
const EVALUATION = Date(2018, 1, 1):Day(1):Date(2019, 12, 31)
const LOG_BOUNDS = (-4.0, 4.0)
const SCORE_TOLERANCE = 1e-6
const CALIBRATION_SCREEN = "baseline"
const CALIBRATION_ARGUMENTS = "CALIBRATION_CSV " *
    "BASELINE_CSV BASELINE_SHA256 BASELINE_PRODUCER BASELINE_PRODUCER_SHA256 " *
    "COMPARISON_CSV COMPARISON_SHA256 COMPARISON_PRODUCER COMPARISON_PRODUCER_SHA256 " *
    "NEW_OUTPUT_DIR"
const USAGE = "usage: pilot_target_calibration.jl $CALIBRATION_ARGUMENTS --config RUN.toml [--synthetic]\n" *
    "   or: pilot_target_calibration.jl TARGET $CALIBRATION_ARGUMENTS [--synthetic]"

function read_numeric_csv(path, fields; expected_sha256=nothing)
    bytes = read(path)
    digest = bytes2hex(sha256(bytes))
    (expected_sha256 === nothing || digest == expected_sha256) ||
        throw(ArgumentError("blind distribution digest mismatch for $(basename(path))"))
    io = IOBuffer(bytes)
    readline(io) == join(fields, ',') || throw(ArgumentError("unexpected header in $(basename(path))"))
    rows = map(eachline(io)) do line
        values = split(line, ',')
        length(values) == length(fields) && !occursin('"', line) ||
            throw(ArgumentError("invalid row in $(basename(path))"))
        NamedTuple{fields}(Tuple(values))
    end
    return (; rows, sha256=digest)
end

function native_week(row, target)
    start, finish = Date(row.week_start), Date(row.week_end)
    day = Dates.value(start - opening(target)) + 1
    row.location_id == target && string(start) == row.week_start && string(finish) == row.week_end &&
        day >= 1 && mod(day - 1, 7) == 0 && finish == start + Day(6) ||
        throw(ArgumentError("invalid native week for $target on $start"))
    return (; start, finish, day)
end

function calibration_observations(rows, target)
    source, kind = is_japan(target) ? ("NESID", "paediatric_sentinel_sites") :
                                     ("NREVSS:52kb-ccu2", "reported_tests")
    observations = map(rows) do row
        (; start, finish, day) = native_week(row, target)
        row.strict_period == "train" && first(REFERENCE) <= start <= finish <= last(REFERENCE) &&
            parse(Int, row.first_model_day) == day && parse(Int, row.last_model_day) == day + 6 &&
            row.source_id == source && row.denominator_kind == kind ||
            throw(ArgumentError("ineligible calibration observation for $target on $start"))
        exposure, count = parse(Int, row.denominator), parse(Int, row.count)
        exposure > 0 || throw(ArgumentError("calibration observation needs positive exposure on $start"))
        observation = is_japan(target) ? JapanObservation(count, SentinelSites(exposure, ReportingUnknown)) :
                                        USObservation(PCR, count, ReportedTests(PCR, exposure))
        start => observation
    end
    !isempty(observations) && allunique(first.(observations)) ||
        throw(ArgumentError("expected distinct calibration weeks for $target"))
    return Dict(observations)
end

function distribution_parameter(text; probability=false)
    occursin(r"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$", text) ||
        throw(ArgumentError("expected a decimal distribution parameter"))
    value = tryparse(Float64, text)
    value !== nothing && isfinite(value) ||
        throw(ArgumentError("distribution parameter is outside the supported float range"))
    if iszero(value) || (probability && isone(value))
        exact = parse(BigFloat, text; precision=max(256, 4 * ncodeunits(text)))
        exact == value || throw(ArgumentError("distribution parameter rounds to its boundary"))
    end
    return value
end

function distribution_model(row, japan)
    if japan && row.family == "nb2" && isempty(row.probability) && isempty(row.concentration)
        return NB2(distribution_parameter(row.expected_reports), distribution_parameter(row.nb2_shape))
    elseif !japan && row.family == "beta_binomial" && isempty(row.expected_reports) && isempty(row.nb2_shape)
        return BetaBinomialPositivity(distribution_parameter(row.probability; probability=true),
                                      distribution_parameter(row.concentration))
    end
    throw(ArgumentError("unexpected distribution family or parameters on $(row.week_start)"))
end

function fixed_distributions(rows, target)
    weeks = map(rows) do row
        row.target == target || throw(ArgumentError("distribution target differs from $target"))
        (; start, finish) = native_week(row, target)
        training = first(REFERENCE) <= start <= finish <= last(REFERENCE)
        training || first(EVALUATION) <= start <= finish <= last(EVALUATION) ||
            throw(ArgumentError("distribution outside complete calibration and evaluation weeks on $start"))
        return (; start, row, training, model=distribution_model(row, is_japan(target)))
    end
    allunique(week.start for week in weeks) || throw(ArgumentError("duplicate fixed distribution week"))
    training = sort!(filter(week -> week.training, weeks); by=week -> week.start)
    evaluation = sort!(filter(week -> !week.training, weeks); by=week -> week.start)
    isempty(evaluation) && throw(ArgumentError("expected fixed evaluation distributions"))
    dispersions = is_japan(target) ? (week.model.phi for week in weeks) :
                                    (week.model.concentration for week in weeks)
    all(==(first(dispersions)), dispersions) || throw(ArgumentError("expected one fixed dispersion for $target"))
    return (; training, evaluation)
end

function evaluation_distribution_sha256(evaluation)
    io = IOBuffer()
    csv(io, DISTRIBUTION_FIELDS...)
    for week in evaluation
        csv(io, values(week.row)...)
    end
    return bytes2hex(sha256(take!(io)))
end

function fit_multiplier(observations, models::AbstractVector{<:NB2}; log_bounds, score_atol)
    log_multiplier = log(fit_observation_scale(observations, models; log_bounds))
    adjusted = scale_observation.(models, exp(log_multiplier))
    return (; log_multiplier, log_likelihood=total_loglikelihood(observations, adjusted))
end

function fit_multiplier(observations, models::AbstractVector{<:BetaBinomialPositivity}; log_bounds, score_atol)
    return fit_beta_binomial_scale(observations, models; log_bounds, score_atol)
end

function adjusted_row(row, model::NB2, log_multiplier)
    adjusted = scale_observation(model, exp(log_multiplier))
    return merge(row, (; expected_reports=adjusted.mu))
end

function adjusted_row(row, model::BetaBinomialPositivity, log_multiplier)
    # A finite odds multiplier leaves exact zero and one probabilities on their boundary.
    0 < model.p < 1 || return merge(row, (; probability=model.p))
    adjusted = scale_beta_binomial_odds(model, log_multiplier)
    return merge(row, (; probability=adjusted.p))
end

function read_blind_producer(path, pin, file, target, synthetic, weekly_pin, prediction_exposure_pin;
                            role, screen, require_configured_metadata)
    bytes = read(path)
    bytes2hex(sha256(bytes)) == pin ||
        throw(ArgumentError("blind producer digest mismatch for $(basename(path))"))
    producer = TOML.parse(String(bytes))
    get(producer, "target", nothing) == target &&
        get(producer, "weekly_sha256", nothing) == weekly_pin &&
        get(producer, "prediction_exposure_sha256", nothing) == prediction_exposure_pin &&
        get(producer, "synthetic", false) === synthetic ||
        throw(ArgumentError("blind producer record uses a different target, release or synthetic setting"))
    producer_role = get(producer, "role", require_configured_metadata ? nothing : role)
    producer_screen = get(producer, "screen", require_configured_metadata ? nothing : screen)
    producer_role == role && producer_screen == screen ||
        throw(ArgumentError("blind producer record must match the expected role and screen"))
    get(producer, "prediction_sha256", nothing) == file.sha256 ||
        throw(ArgumentError("blind producer record does not pin its distribution CSV"))
    evaluation_pin = get(producer, "evaluation_score_inputs_sha256", nothing)
    if require_configured_metadata || !isnothing(evaluation_pin)
        evaluation_pin == file.evaluation_sha256 ||
            throw(ArgumentError("blind producer record does not pin its evaluation distribution slice"))
    end
    return nothing
end

function calibrate_fixed_distributions(target, observation_path, baseline_path, comparison_path, output;
                                       blind_sha256::Tuple{AbstractString,AbstractString},
                                       producer_files::Tuple{AbstractString,AbstractString},
                                       producer_sha256::Tuple{AbstractString,AbstractString}, synthetic=false,
                                       configuration=nothing)
    target in LOCATIONS || throw(ArgumentError("expected one of the four same-country target locations"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    config = configuration === nothing ?
        Dict("target" => target, "screen" => CALIBRATION_SCREEN, "log_bounds" => collect(LOG_BOUNDS),
             "score_atol" => SCORE_TOLERANCE) : configuration.config
    config["target"] == target || throw(ArgumentError("configuration target does not match the calibration target"))
    screen = config["screen"]
    screen == CALIBRATION_SCREEN || throw(ArgumentError("target calibration requires the baseline screen"))
    bounds = config["log_bounds"]
    bounds_error = ArgumentError("expected two finite, increasing calibration log bounds")
    length(bounds) == 2 && all(bound -> bound isa Real && !(bound isa Bool), bounds) || throw(bounds_error)
    log_bounds = Tuple(float.(bounds))
    lower, upper = log_bounds
    lower < upper && isfinite(upper - lower) || throw(bounds_error)
    if is_japan(target) && !(exp(lower) > 0 && isfinite(exp(upper)))
        throw(ArgumentError("NB2 log bounds must give finite, positive multipliers"))
    end
    score_atol = config["score_atol"]
    isfinite(score_atol) && score_atol > 0 || throw(ArgumentError("score_atol must be finite and positive"))

    started_at = now(UTC)
    files = map((baseline_path, comparison_path), blind_sha256) do path, pin
        contents = read_numeric_csv(path, DISTRIBUTION_FIELDS; expected_sha256=pin)
        (; training, evaluation) = fixed_distributions(contents.rows, target)
        return (; training, evaluation, contents.sha256, evaluation_sha256=evaluation_distribution_sha256(evaluation))
    end
    root = dirname(@__DIR__)
    inventory = TOML.parsefile(joinpath(root, "data", "analysis-inputs.toml"))
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    prediction_exposure_pin = inventory["pilot_prediction_exposure"]["sha256"][target]
    roles = ("baseline", "comparison")
    for (role, path, pin, file) in zip(roles, producer_files, producer_sha256, files)
        read_blind_producer(path, pin, file, target, synthetic, weekly_pin, prediction_exposure_pin;
                            role, screen, require_configured_metadata=configuration !== nothing)
    end
    getproperty.(first(files).evaluation, :start) == getproperty.(last(files).evaluation, :start) ||
        throw(ArgumentError("baseline and comparison must share the same evaluation weeks"))
    observations_file = read_numeric_csv(observation_path, CALIBRATION_FIELDS)
    observations = calibration_observations(observations_file.rows, target)
    for file in files
        issetequal((week.start for week in file.training), keys(observations)) ||
            throw(ArgumentError("fixed distributions and released observations must match on calibration weeks"))
    end

    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root status --porcelain --untracked-files=no`)),
        "julia_version" => string(VERSION), "synthetic" => synthetic, "role" => "calibration",
        "target" => target, "screen" => screen, "started_at_utc" => string(started_at),
        "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => prediction_exposure_pin,
        "calibration_observations_sha256" => observations_file.sha256,
        "training_bounds" => string.([first(REFERENCE), last(REFERENCE)]),
        "evaluation_bounds" => string.([first(EVALUATION), last(EVALUATION)]),
        "calibration_weeks" => length(observations), "evaluation_weeks" => length(first(files).evaluation),
        "family" => is_japan(target) ? "nb2" : "beta_binomial", "log_bounds" => collect(log_bounds),
        "run_configuration" => config,
    )
    configuration === nothing || (record["run_configuration_sha256"] = configuration.sha256)
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    is_japan(target) || (record["score_atol"] = score_atol)

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        staged = mkdir(joinpath(scratch, "calibration"))
        for (role, file, producer_pin) in zip(roles, files, producer_sha256)
            fit = try
                fit_multiplier([observations[week.start] for week in file.training],
                               [week.model for week in file.training]; log_bounds, score_atol)
            catch error
                error isa ArgumentError || rethrow()
                throw(ArgumentError("$target $role calibration failed ($(error.msg))"))
            end
            path = joinpath(staged, "$role-distributions.csv")
            open(path, "w") do io
                csv(io, DISTRIBUTION_FIELDS...)
                for week in file.evaluation
                    row = try
                        adjusted_row(week.row, week.model, fit.log_multiplier)
                    catch error
                        error isa ArgumentError || rethrow()
                        throw(ArgumentError("$target $role calibration failed on evaluation week $(week.start) ($(error.msg))"))
                    end
                    csv(io, values(row)...)
                end
            end
            record[role] = Dict{String,Any}(
                (string(key) => value for (key, value) in pairs(fit))...,
                "at_bound" => fit.log_multiplier in log_bounds,
                "blind_distributions_sha256" => file.sha256,
                "blind_evaluation_score_inputs_sha256" => file.evaluation_sha256,
                "blind_producer_run_sha256" => producer_pin,
                "evaluation_score_inputs_sha256" => bytes2hex(open(sha256, path)),
            )
        end
        record["finished_at_utc"] = string(now(UTC))
        pair_path = joinpath(staged, "run.toml")
        open(io -> TOML.print(io, record; sorted=true), pair_path, "w")
        pair_pin = bytes2hex(open(sha256, pair_path))
        for role in roles
            producer = Dict(
                "target" => target, "screen" => record["screen"], "role" => role, "synthetic" => synthetic,
                "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => prediction_exposure_pin,
                "prediction_sha256" => record[role]["evaluation_score_inputs_sha256"],
                "calibration_run_sha256" => pair_pin,
            )
            open(io -> TOML.print(io, producer; sorted=true), joinpath(staged, "$role-producer.toml"), "w")
        end
        mv(staged, destination)
    end
    return record
end

function main(args)
    synthetic = !isempty(args) && last(args) == "--synthetic"
    args = synthetic ? args[1:end-1] : args
    if length(args) == 12 && args[end-1] == "--config"
        required = (target=String, screen=String, log_bounds=Vector, score_atol=Real)
        configuration = read_pilot_run_config(last(args), required)
        target = configuration.config["target"]
        inputs = args[1:end-2]
    elseif length(args) == 11
        configuration = nothing
        target = first(args)
        inputs = args[2:end]
    else
        throw(ArgumentError(USAGE))
    end
    observations, baseline, baseline_pin, baseline_producer, baseline_producer_pin,
        comparison, comparison_pin, comparison_producer, comparison_producer_pin, output = inputs
    calibrate_fixed_distributions(target, observations, baseline, comparison, output;
        blind_sha256=(baseline_pin, comparison_pin), producer_files=(baseline_producer, comparison_producer),
        producer_sha256=(baseline_producer_pin, comparison_producer_pin), synthetic, configuration)
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    PilotTargetCalibration.main(ARGS)
end
