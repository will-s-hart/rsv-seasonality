#!/usr/bin/env julia
using Dates
using SHA
using TOML
using RSVSeasonality

include("pilot_run_config.jl")

const SCORE_ROOT = dirname(@__DIR__)
const SCORE_TARGETS = Dict(
    "none" => ("JP-01", "JP-47", "hhs1", "hhs5"),
    "japan" => ("JP-01", "JP-47"), "us" => ("hhs1", "hhs5"),
    "JP-01" => ("JP-01",), "JP-47" => ("JP-47",), "hhs1" => ("hhs1",), "hhs5" => ("hhs5",),
)
const SCORE_SCREENS = ("baseline", "unflagged", "min_25_tests", "unflagged_min_25_tests",
                       "min_100_tests", "unflagged_min_100_tests")
const TEMPORAL_SECONDARY_SCORE_ROLES = ("seasonal-profile-linear", "shared-neural")
const SCORE_KEY_HEADER = "target,location_id,week_start,week_end"
const SCORE_DISTRIBUTION_HEADER = "$SCORE_KEY_HEADER,family,expected_reports,nb2_shape,probability,concentration"
const SCORE_OBSERVATION_HEADER = "location_id,source_id,source_version,source_week_code,week_start,week_end," *
    "first_model_day,last_model_day,strict_period,denominator_kind,denominator,count"

score_digest(bytes) = bytes2hex(sha256(bytes))

function read_score_input(path, pin)
    bytes = read(path)
    score_digest(bytes) == pin || throw(ArgumentError("$(basename(path)): SHA-256 mismatch"))
    return bytes
end

is_japan_score(location) = startswith(location, "JP-")

function score_week_key(location, start_text, end_text, locations)
    location in locations || throw(ArgumentError("$location is outside the scoring fold"))
    start, stop = Date(start_text), Date(end_text)
    weekday = is_japan_score(location) ? 1 : 7
    if string(start) != start_text || string(stop) != end_text ||
       stop != start + Day(6) || dayofweek(start) != weekday
        throw(ArgumentError("$location $start_text to $end_text is not a complete native week"))
    end
    Date(2018, 1, 1) <= start <= stop <= Date(2019, 12, 31) ||
        throw(ArgumentError("$location $start_text to $end_text is outside the evaluation years"))
    return (String(location), start, stop)
end

function read_scoring_weeks(parse_row, bytes, header, label)
    stream = IOBuffer(bytes)
    readline(stream) == header || throw(ArgumentError("$label: unexpected columns"))
    columns = count(==(','), header) + 1
    rows = Dict{Tuple{String,Date,Date},Any}()
    for (i, line) in enumerate(eachline(stream))
        fields = split(line, ','; keepempty=true)
        length(fields) == columns || throw(ArgumentError("$label line $(i + 1): incomplete row"))
        key, value = parse_row(fields)
        haskey(rows, key) && throw(ArgumentError("$label: duplicate evaluation interval $key"))
        rows[key] = value
    end
    isempty(rows) && throw(ArgumentError("$label: no evaluation intervals"))
    return rows
end

function score_parameter(text; probability=false)
    occursin(r"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$", text) ||
        throw(ArgumentError("expected a decimal distribution parameter"))
    value = parse(Float64, text)
    isfinite(value) || throw(ArgumentError("distribution parameter exceeds the supported float range"))
    if iszero(value) || (probability && isone(value))
        exact = parse(BigFloat, text; precision=max(256, 4 * ncodeunits(text)))
        exact == value || throw(ArgumentError("distribution parameter rounds to its boundary"))
    end
    return value
end

function score_distribution(location, family, mean, shape, probability, concentration; allow_binomial=true)
    if is_japan_score(location) && family == "nb2" && isempty(probability) && isempty(concentration)
        return NB2(score_parameter(mean), score_parameter(shape))
    elseif !is_japan_score(location) && isempty(mean) && isempty(shape)
        if family == "beta_binomial"
            return BetaBinomialPositivity(score_parameter(probability; probability=true), score_parameter(concentration))
        elseif family == "binomial" && isempty(concentration)
            allow_binomial || throw(ArgumentError("$location: configured evaluation requires beta_binomial"))
            return BinomialPositivity(score_parameter(probability; probability=true))
        end
    end
    throw(ArgumentError("$location: incompatible observation family or parameter columns"))
end

function score_observation(location, period, kind, denominator, count)
    period == "holdout" || throw(ArgumentError("$location: expected an evaluation observation"))
    occursin(r"^[0-9]+$", denominator) && occursin(r"^[0-9]+$", count) ||
        throw(ArgumentError("$location: expected integer exposure and count"))
    n, y = parse(Int, denominator), parse(Int, count)
    n > 0 || throw(ArgumentError("$location: expected positive exposure"))
    if is_japan_score(location) && kind == "paediatric_sentinel_sites"
        return JapanObservation(y, SentinelSites(n, ReportingUnknown))
    elseif !is_japan_score(location) && kind == "reported_tests"
        return USObservation(PCR, y, ReportedTests(PCR, n))
    end
    throw(ArgumentError("$location: incompatible evaluation exposure"))
end

function run_evaluation_score(target, screen, role, producer_file, producer_pin, distributions_file,
                              distributions_pin, observations_file, observations_pin, output;
                              inventory=TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml")),
                              configuration=nothing)
    haskey(SCORE_TARGETS, target) || throw(ArgumentError("unknown pilot target $target"))
    screen in SCORE_SCREENS || throw(ArgumentError("unknown pilot screen $screen"))
    secondary = role in TEMPORAL_SECONDARY_SCORE_ROLES
    role in ("baseline", "comparison") || secondary || throw(ArgumentError("unknown evaluation score role"))
    if secondary && (configuration === nothing || target != "none" || screen != "baseline")
        throw(ArgumentError("secondary scoring requires the configured baseline-screened temporal fold"))
    end
    ispath(output) && throw(ArgumentError("choose a new scoring output directory"))
    started_at = now(UTC)
    locations = SCORE_TARGETS[target]
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    exposure_pin = inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"]
    prediction_exposure_pin = inventory["pilot_prediction_exposure"]["sha256"][target]
    producer = TOML.parse(String(read_score_input(producer_file, producer_pin)))
    producer["target"] == target && producer["weekly_sha256"] == weekly_pin &&
        producer["prediction_exposure_sha256"] == prediction_exposure_pin ||
        throw(ArgumentError("producer record uses a different target, weekly panel or prediction exposure"))
    prediction_pin = get(producer, "prediction_sha256", nothing)
    prediction_pin isa AbstractString && occursin(r"\A[a-f0-9]{64}\z", prediction_pin) ||
        throw(ArgumentError("invalid producer prediction SHA-256"))
    calibration_pin = get(producer, "calibration_run_sha256", nothing)
    mode = isnothing(calibration_pin) ? "blind" : "calibrated"
    secondary && mode != "blind" && throw(ArgumentError("secondary scoring requires a blind producer"))
    settings = Dict("target" => target, "screen" => screen, "role" => role, "mode" => mode)
    if configuration !== nothing && configuration.config != settings
        throw(ArgumentError("configured scoring settings do not match the run"))
    end
    if !isnothing(calibration_pin)
        calibration_pin isa AbstractString && occursin(r"\A[a-f0-9]{64}\z", calibration_pin) ||
            throw(ArgumentError("invalid producer calibration SHA-256"))
        get(producer, "role", nothing) == role && get(producer, "screen", nothing) == screen ||
            throw(ArgumentError("calibrated producer uses a different role or screen"))
        prediction_pin == distributions_pin ||
            throw(ArgumentError("calibrated distributions differ from the producer prediction SHA-256"))
    else
        if configuration !== nothing && !(haskey(producer, "role") && haskey(producer, "screen"))
            throw(ArgumentError("configured blind scoring requires producer role and screen"))
        end
        get(producer, "role", role) == role && get(producer, "screen", screen) == screen ||
            throw(ArgumentError("blind producer uses a different role or screen"))
        if configuration !== nothing && length(locations) == 1 && !haskey(producer, "evaluation_score_inputs_sha256")
            throw(ArgumentError("configured same-country blind scoring requires the producer evaluation distribution SHA-256"))
        end
        evaluation_pin = get(producer, "evaluation_score_inputs_sha256", prediction_pin)
        evaluation_pin isa AbstractString && occursin(r"\A[a-f0-9]{64}\z", evaluation_pin) ||
            throw(ArgumentError("invalid producer evaluation distribution SHA-256"))
        evaluation_pin == distributions_pin ||
            throw(ArgumentError("blind distributions differ from the producer evaluation distribution SHA-256"))
    end

    allow_binomial = configuration === nothing
    distributions = read_scoring_weeks(read_score_input(distributions_file, distributions_pin),
                                       SCORE_DISTRIBUTION_HEADER, "distributions") do row
        row[1] == target || throw(ArgumentError("distribution row uses a different target"))
        key = score_week_key(row[2:4]..., locations)
        return key, score_distribution(key[1], row[5:end]...; allow_binomial)
    end
    observations_accessed_at = now(UTC)
    observations = read_scoring_weeks(read_score_input(observations_file, observations_pin),
                                      SCORE_OBSERVATION_HEADER, "observations") do row
        key = score_week_key(row[1], row[5], row[6], locations)
        return key, score_observation(key[1], row[9:end]...)
    end
    keys(distributions) == keys(observations) ||
        throw(ArgumentError("observations and distributions must cover identical native intervals"))
    weeks = sort!(collect(keys(observations)))
    masses = [observation_loglikelihood(observations[key], distributions[key]) for key in weeks]
    all(<=(0), masses) || error("an evaluation log mass is invalid")

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "score"))
        key_path, score_path = joinpath.(result, ("keys.csv", "weekly-scores.csv"))
        open(key_path, "w") do key_io
            open(score_path, "w") do score_io
                println(key_io, SCORE_KEY_HEADER)
                println(score_io, "$SCORE_KEY_HEADER,log_mass")
                for (week, mass) in zip(weeks, masses)
                    line = join((target, week...), ',')
                    println(key_io, line)
                    println(score_io, line, ',', mass)
                end
            end
        end
        record = Dict(
            "commit" => readchomp(`git -C $SCORE_ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $SCORE_ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "synthetic" => get(producer, "synthetic", false),
            "started_at_utc" => string(started_at), "observations_accessed_at_utc" => string(observations_accessed_at),
            "finished_at_utc" => string(now(UTC)), "target" => target, "screen" => screen, "role" => role,
            "weekly_sha256" => weekly_pin, "evaluation_exposure_sha256" => exposure_pin,
            "prediction_exposure_sha256" => prediction_exposure_pin,
            "prediction_sha256" => prediction_pin, "prediction_run_sha256" => producer_pin,
            "evaluation_observations_sha256" => observations_pin, "evaluation_score_inputs_sha256" => distributions_pin,
            "evaluation_keys_sha256" => score_digest(read(key_path)), "evaluation_scores_sha256" => score_digest(read(score_path)),
            "run_configuration" => settings,
        )
        if !isnothing(calibration_pin)
            record["calibration_run_sha256"] = calibration_pin
        end
        configuration === nothing || (record["run_configuration_sha256"] = configuration.sha256)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

function run_configured_evaluation_score(path, artifacts...)
    required = (target=String, screen=String, role=String, mode=String)
    configuration = read_pilot_run_config(path, required)
    config = configuration.config
    config["mode"] in ("blind", "calibrated") || throw(ArgumentError("expected blind or calibrated score mode"))
    return run_evaluation_score(config["target"], config["screen"], config["role"], artifacts...; configuration)
end

if abspath(PROGRAM_FILE) == @__FILE__
    artifacts = "PRODUCER_TOML PRODUCER_SHA256 DISTRIBUTIONS_CSV DISTRIBUTIONS_SHA256 " *
                "OBSERVATIONS_CSV OBSERVATIONS_SHA256 NEW_OUTPUT"
    usage = "usage: pilot_evaluation_score.jl --config RUN.toml $artifacts\n" *
            "   or: pilot_evaluation_score.jl TARGET SCREEN ROLE $artifacts"
    if !isempty(ARGS) && first(ARGS) == "--config"
        length(ARGS) == 9 || throw(ArgumentError(usage))
        run_configured_evaluation_score(ARGS[2], ARGS[3:end]...)
    else
        length(ARGS) == 10 || throw(ArgumentError(usage))
        run_evaluation_score(ARGS...)
    end
end
