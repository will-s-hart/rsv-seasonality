#!/usr/bin/env julia
include("pilot_shared_response_agreement.jl")

const RESPONSE_CHANGE_THRESHOLDS = (1e-7, 0.01)

function daily_response_changes(linear, neural, shared_cells, location, dates)
    daily = map(dates) do day
        weather_day, t, q, a = linear[(location, day)]
        neural_day, nt, nq, b = neural[(location, day)]
        (weather_day, t, q) == (neural_day, nt, nq) && weather_day == day ||
            error("Unmatched zero-lag weather for $location on $day")
        return (; a, b, shared=agreement_cell(t, q) in shared_cells)
    end

    return [
        (linear=daily[i].a - daily[i - 1].a,
         neural=daily[i].b - daily[i - 1].b,
         shared=daily[i].shared && daily[i - 1].shared)
        for i in 2:length(dates) if dates[i] - dates[i - 1] == Day(1)
    ]
end

function change_sign_counts(changes, threshold)
    same_sign = 0
    opposite_sign = 0
    ties = 0
    for change in changes
        if min(abs(change.linear), abs(change.neural)) <= threshold
            ties += 1
        elseif signbit(change.linear) == signbit(change.neural)
            same_sign += 1
        else
            opposite_sign += 1
        end
    end
    return (; same_sign, opposite_sign, ties)
end

function write_response_changes(io, support, linear, neural)
    shared_cells = Set((parse(Int, row[1]), parse(Int, row[3])) for row in support if parse(Bool, row[11]))
    expected_keys = Set((location, day) for location in LOCATIONS for day in REFERENCE)
    keys(linear) == keys(neural) == expected_keys || error("Expected complete paired training dates")

    csv(io, "location_id", "weather_subset", "paired_transitions", "zero_threshold",
        "same_sign", "opposite_sign", "either_at_or_below_threshold",
        "median_abs_linear_change", "p90_abs_linear_change",
        "median_abs_neural_change", "p90_abs_neural_change")
    for location in LOCATIONS
        changes = daily_response_changes(linear, neural, shared_cells, location, REFERENCE)
        for (subset, selected) in (("all", changes), ("both_endpoints_shared", filter(x -> x.shared, changes)))
            linear_abs = [abs(change.linear) for change in selected]
            neural_abs = [abs(change.neural) for change in selected]
            for threshold in RESPONSE_CHANGE_THRESHOLDS
                counts = change_sign_counts(selected, threshold)
                csv(io, location, subset, length(selected), threshold, counts...,
                    median(linear_abs), quantile(linear_abs, 0.9),
                    median(neural_abs), quantile(neural_abs, 0.9))
            end
        end
    end
end

function summarize_response_changes(archive, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    support, linear, neural = map(pair -> agreement_rows(archive, pair...), AGREEMENT_INPUTS)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false,
        "input_sha256" => Dict(AGREEMENT_INPUTS), "locations" => collect(LOCATIONS),
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "variants" => ["linear", "shared_neural"], "hidden_units" => 4, "l2_penalty" => 0.1,
        "lag_days" => 0, "bin_widths_c_g_kg" => [2, 1],
        "bin_interval" => "zero-origin, lower inclusive, upper exclusive",
        "subsets" => ["all consecutive pairs", "both endpoints in cells occupied by both countries"],
        "zero_thresholds" => collect(RESPONSE_CHANGE_THRESHOLDS),
        "response_units" => "natural-log weather term",
        "started_at_utc" => started_at,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "changes"))
        open(joinpath(result, "changes.csv"), "w") do io
            write_response_changes(io, support, agreement_responses(linear), agreement_responses(neural))
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_shared_response_changes.jl TRAINING_EXPORT_ARCHIVE NEW_OUTPUT_DIR")
    summarize_response_changes(ARGS...)
end
