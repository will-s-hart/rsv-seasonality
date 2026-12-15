#!/usr/bin/env julia
# Usage: pilot_target_calibration.jl TARGET CALIBRATION_CSV BASELINE_CSV BASELINE_SHA256 COMPARISON_CSV COMPARISON_SHA256 NEW_OUTPUT_DIR [--synthetic]
module PilotTargetCalibration

using Dates, SHA, TOML, RSVSeasonality

include("pilot_weather_directions.jl")

const CALIBRATION_FIELDS = (:location_id, :source_id, :source_version, :source_week_code,
    :week_start, :week_end, :first_model_day, :last_model_day, :strict_period, :denominator_kind,
    :denominator, :count)
const DISTRIBUTION_FIELDS = (:target, :location_id, :week_start, :week_end, :family,
    :expected_reports, :nb2_shape, :probability, :concentration)
const EVALUATION = Date(2018, 1, 1):Day(1):Date(2019, 12, 31)
const LOG_BOUNDS = (-4.0, 4.0)
const SCORE_TOLERANCE = 1e-6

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

function distribution_model(row, japan)
    if japan && row.family == "nb2" && isempty(row.probability) && isempty(row.concentration)
        return NB2(parse(Float64, row.expected_reports), parse(Float64, row.nb2_shape))
    elseif !japan && row.family == "beta_binomial" && isempty(row.expected_reports) && isempty(row.nb2_shape)
        return BetaBinomialPositivity(parse(Float64, row.probability), parse(Float64, row.concentration))
    end
    throw(ArgumentError("unexpected distribution family or parameters on $(row.week_start)"))
end

function fixed_distributions(rows, target, observations)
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
    issetequal((week.start for week in training), keys(observations)) ||
        throw(ArgumentError("fixed distributions and released observations must match on calibration weeks"))
    isempty(evaluation) && throw(ArgumentError("expected fixed evaluation distributions"))
    dispersions = is_japan(target) ? (week.model.phi for week in weeks) :
                                    (week.model.concentration for week in weeks)
    all(==(first(dispersions)), dispersions) || throw(ArgumentError("expected one fixed dispersion for $target"))
    return (; training, evaluation)
end

function fit_multiplier(observations, models::AbstractVector{<:NB2})
    log_multiplier = log(fit_observation_scale(observations, models; log_bounds=LOG_BOUNDS))
    adjusted = scale_observation.(models, exp(log_multiplier))
    return (; log_multiplier, log_likelihood=total_loglikelihood(observations, adjusted))
end

function fit_multiplier(observations, models::AbstractVector{<:BetaBinomialPositivity})
    return fit_beta_binomial_scale(observations, models; log_bounds=LOG_BOUNDS, score_atol=SCORE_TOLERANCE)
end

function adjusted_row(row, model::NB2, log_multiplier)
    adjusted = scale_observation(model, exp(log_multiplier))
    return merge(row, (; expected_reports=adjusted.mu))
end

function adjusted_row(row, model::BetaBinomialPositivity, log_multiplier)
    # A finite odds multiplier leaves exact zero and one probabilities on their boundary.
    0 < model.p < 1 || return row
    adjusted = scale_beta_binomial_odds(model, log_multiplier)
    return merge(row, (; probability=adjusted.p))
end

function calibrate_fixed_distributions(target, observation_path, baseline_path, comparison_path, output;
                                       blind_sha256::Tuple{AbstractString,AbstractString}, synthetic=false)
    target in LOCATIONS || throw(ArgumentError("expected one of the four same-country target locations"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    blind_files = map((baseline_path, comparison_path), blind_sha256) do path, pin
        read_numeric_csv(path, DISTRIBUTION_FIELDS; expected_sha256=pin)
    end
    observations_file = read_numeric_csv(observation_path, CALIBRATION_FIELDS)
    observations = calibration_observations(observations_file.rows, target)
    files = map(blind_files) do contents
        return (; fixed_distributions(contents.rows, target, observations)..., contents.sha256)
    end
    getproperty.(first(files).evaluation, :start) == getproperty.(last(files).evaluation, :start) ||
        throw(ArgumentError("baseline and comparison must share the same evaluation weeks"))

    root = dirname(@__DIR__)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root status --porcelain --untracked-files=no`)),
        "julia_version" => string(VERSION), "synthetic" => synthetic, "role" => "calibration",
        "target" => target, "screen" => "baseline", "started_at_utc" => string(started_at),
        "calibration_observations_sha256" => observations_file.sha256,
        "training_bounds" => string.([first(REFERENCE), last(REFERENCE)]),
        "evaluation_bounds" => string.([first(EVALUATION), last(EVALUATION)]),
        "calibration_weeks" => length(observations), "evaluation_weeks" => length(first(files).evaluation),
        "family" => is_japan(target) ? "nb2" : "beta_binomial", "log_bounds" => collect(LOG_BOUNDS),
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    is_japan(target) || (record["score_atol"] = SCORE_TOLERANCE)

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        staged = mkdir(joinpath(scratch, "calibration"))
        for (role, file) in zip(("baseline", "comparison"), files)
            fit = fit_multiplier([observations[week.start] for week in file.training],
                                 [week.model for week in file.training])
            path = joinpath(staged, "$role-distributions.csv")
            open(path, "w") do io
                csv(io, DISTRIBUTION_FIELDS...)
                for week in file.evaluation
                    row = adjusted_row(week.row, week.model, fit.log_multiplier)
                    csv(io, values(row)...)
                end
            end
            record[role] = Dict{String,Any}(
                (string(key) => value for (key, value) in pairs(fit))...,
                "at_bound" => fit.log_multiplier in LOG_BOUNDS,
                "blind_distributions_sha256" => file.sha256,
                "evaluation_score_inputs_sha256" => bytes2hex(open(sha256, path)),
            )
        end
        record["finished_at_utc"] = string(now(UTC))
        open(io -> TOML.print(io, record; sorted=true), joinpath(staged, "run.toml"), "w")
        mv(staged, destination)
    end
    return record
end

function main(args)
    synthetic = length(args) == 8 && last(args) == "--synthetic"
    length(args) == 7 || synthetic ||
        throw(ArgumentError("usage: pilot_target_calibration.jl TARGET CALIBRATION_CSV BASELINE_CSV BASELINE_SHA256 COMPARISON_CSV COMPARISON_SHA256 NEW_OUTPUT_DIR [--synthetic]"))
    target, observations, baseline, baseline_pin, comparison, comparison_pin, output = args
    calibrate_fixed_distributions(target, observations, baseline, comparison, output;
                                  blind_sha256=(baseline_pin, comparison_pin), synthetic)
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    PilotTargetCalibration.main(ARGS)
end
