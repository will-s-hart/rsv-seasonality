#!/usr/bin/env julia
# Produce the two common-dispersion pairs from the pinned temporal blind distributions.
include("pilot_evaluation_score.jl")

function common_dispersion_input(role, fit_pins, producer_path, producer_pin, distributions_path, distributions_pin,
                                 weekly_pin, exposure_pin)
    producer = TOML.parse(String(read_score_input(producer_path, producer_pin)))
    expected = (target="none", screen="baseline", role=role, weekly_sha256=weekly_pin,
                prediction_exposure_sha256=exposure_pin)
    all(get(producer, string(key), nothing) == value for (key, value) in pairs(expected)) &&
        !haskey(producer, "calibration_run_sha256") ||
        throw(ArgumentError("$role producer must be blind and match the temporal role, screen and release"))

    pin_fields = ("training_run_sha256", "training_parameters_sha256")
    for key in pin_fields
        pin = get(fit_pins, key, nothing)
        pin isa String && occursin(r"\A[a-f0-9]{64}\z", pin) ||
            throw(ArgumentError("$role configuration requires a SHA-256 in $key"))
        get(producer, key, nothing) == pin ||
            throw(ArgumentError("$role producer does not use the configured temporal fit"))
    end

    evaluation_pin = get(producer, "evaluation_score_inputs_sha256", get(producer, "prediction_sha256", nothing))
    evaluation_pin == distributions_pin ||
        throw(ArgumentError("$role distributions differ from the producer evaluation distribution SHA-256"))
    synthetic = get(producer, "synthetic", false)
    synthetic isa Bool || throw(ArgumentError("$role producer must record synthetic as a boolean"))

    locations = SCORE_TARGETS["none"]
    bytes = read_score_input(distributions_path, distributions_pin)
    weeks = read_scoring_weeks(bytes, SCORE_DISTRIBUTION_HEADER, "$role distributions") do fields
        fields[1] == "none" || throw(ArgumentError("$role distribution row uses a different target"))
        key = score_week_key(fields[2:4]..., locations)
        law = score_distribution(key[1], fields[5:end]...; allow_binomial=false)
        dispersion = law isa NB2 ? law.phi : law.concentration
        return key, (; fields=String.(fields), dispersion)
    end
    issetequal((key[1] for key in keys(weeks)), locations) ||
        throw(ArgumentError("$role distributions must cover all four pilot locations"))
    shape = unique(row.dispersion for (key, row) in weeks if is_japan_score(key[1]))
    concentration = unique(row.dispersion for (key, row) in weeks if !is_japan_score(key[1]))
    length(shape) == length(concentration) == 1 ||
        throw(ArgumentError("$role distributions must use one fitted dispersion per country"))
    return (; weeks, synthetic, japan_nb2_shape=only(shape), pcr_concentration=only(concentration),
            producer_pin, distributions_pin)
end

function write_common_dispersion(path, weeks, keys, source)
    open(path, "w") do io
        println(io, SCORE_DISTRIBUTION_HEADER)
        for key in keys
            fields = copy(weeks[key].fields)
            if is_japan_score(key[1])
                fields[7] = string(source.japan_nb2_shape)
            else
                fields[9] = string(source.pcr_concentration)
            end
            println(io, join(fields, ','))
        end
    end
end

function run_temporal_common_dispersion(config_path,
                                        baseline_producer, baseline_producer_pin, baseline_csv, baseline_csv_pin,
                                        comparison_producer, comparison_producer_pin, comparison_csv, comparison_csv_pin,
                                        output)
    ispath(output) && throw(ArgumentError("choose a new common-dispersion output directory"))
    started_at = now(UTC)
    configuration = read_pilot_run_config(config_path, (baseline=Dict, comparison=Dict))
    inventory = TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml"))
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]

    roles = ("baseline", "comparison")
    artifacts = ((baseline_producer, baseline_producer_pin, baseline_csv, baseline_csv_pin),
                 (comparison_producer, comparison_producer_pin, comparison_csv, comparison_csv_pin))
    primary = map(roles, artifacts) do role, paths
        common_dispersion_input(role, configuration.config[role], paths..., weekly_pin, exposure_pin)
    end
    baseline, comparison = primary
    baseline.synthetic == comparison.synthetic ||
        throw(ArgumentError("temporal distributions must agree on the synthetic setting"))
    keys(baseline.weeks) == keys(comparison.weeks) ||
        throw(ArgumentError("temporal distributions must cover identical native weeks"))
    weeks = sort!(collect(keys(baseline.weeks)))

    record = Dict(
        "commit" => readchomp(`git -C $SCORE_ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $SCORE_ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => baseline.synthetic,
        "started_at_utc" => started_at,
        "target" => "none", "screen" => "baseline",
        "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => exposure_pin,
        "run_configuration" => configuration.config, "run_configuration_sha256" => configuration.sha256,
        "primary_predictions" => Dict(role => Dict("run_sha256" => input.producer_pin,
                                                   "distributions_sha256" => input.distributions_pin)
                                      for (role, input) in zip(roles, primary)),
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = score_digest(read(manifest)))

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        staged = mkdir(joinpath(scratch, "common-dispersion"))
        for (source_role, source) in zip(roles, primary)
            pair_dir = mkdir(joinpath(staged, "$source_role-dispersion"))
            for (role, input) in zip(roles, primary)
                role_dir = mkdir(joinpath(pair_dir, role))
                path = joinpath(role_dir, "distributions.csv")
                write_common_dispersion(path, input.weeks, weeks, source)
                pin = score_digest(read(path))
                producer = merge(record, Dict(
                    "role" => role, "dispersion_source_role" => source_role,
                    "japan_nb2_shape" => source.japan_nb2_shape, "pcr_concentration" => source.pcr_concentration,
                    "prediction_sha256" => pin, "evaluation_score_inputs_sha256" => pin, "finished_at_utc" => now(UTC),
                ))
                open(io -> TOML.print(io, producer; sorted=true), joinpath(role_dir, "run.toml"), "w")
            end
        end
        mv(staged, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    usage = "usage: pilot_temporal_common_dispersion.jl --config RUN.toml " *
            "BASELINE_PRODUCER_TOML BASELINE_PRODUCER_SHA256 BASELINE_CSV BASELINE_CSV_SHA256 " *
            "COMPARISON_PRODUCER_TOML COMPARISON_PRODUCER_SHA256 COMPARISON_CSV COMPARISON_CSV_SHA256 NEW_OUTPUT"
    length(ARGS) == 11 && ARGS[1] == "--config" || throw(ArgumentError(usage))
    run_temporal_common_dispersion(ARGS[2:end]...)
end
