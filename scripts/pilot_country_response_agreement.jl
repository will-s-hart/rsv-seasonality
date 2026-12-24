#!/usr/bin/env julia
# Compare the indexed #544 and #550 training fits using exported weather only.
include("pilot_shared_response_agreement.jl")

const MIXED_MAP_INPUTS = (
    "run.toml" => "90bd85dcdaec1f72ec30a7e0191bce3c5417e0a3ea4d39f026992e8d54a0ca24",
    "cells.csv" => "e295f17edb900893d564c5d4fab36a2fb4dac511a154dc61b7323a54e2f8a086",
)
const FIXED_MIXED_INPUTS = (
    "run.toml" => "6d583946e0772cddd4e6941bb3b7134b89ddb85837c19e3f9d137edc402e20b9",
    "unrestricted/run.toml" => "0fcbf7103730c204a9c06bbe965df10271a7da9bdf88bef4d334270cfeac82b9",
    "unrestricted/parameters.toml" => "5656357761d07cb7e2c2d7f17ebdd55634821cc241dd7fddace1a6dd514aa4ba",
)

function indexed_record(directory, (filename, pin))
    content = read(joinpath(directory, filename))
    bytes2hex(sha256(content)) == pin || error("Unexpected digest for $filename")
    return TOML.parse(String(content))
end

# The common temperature feature cancels from Japan minus US. Subtracting
# the response at the shared anchor also cancels the training-mean offset.
function fixed_mixed_log_ratio(t, q, anchor, centre, scale, japan_minus_us)
    joint(t, q) = tanh(((t - centre[1]) / scale[1] + (q - centre[2]) / scale[2]) / 2)
    return japan_minus_us * (joint(t, q) - joint(anchor...))
end

function fixed_mixed_cells(weather, anchor, centre, scale, japan_minus_us)
    keys(weather) == Set((id, day) for id in LOCATIONS for day in REFERENCE) ||
        error("Expected all four training weather calendars")
    cells = Dict{Tuple{Int,Int},NTuple{4,Vector{Float64}}}()
    observed_anchor = false
    for (index, id) in enumerate(LOCATIONS), day in REFERENCE
        predictor_day, t, q, _ = weather[(id, day)]
        predictor_day == day || error("Expected a zero-lag export")
        observed_anchor |= (t, q) == anchor
        values = get!(() -> ntuple(_ -> Float64[], length(LOCATIONS)), cells, agreement_cell(t, q))
        push!(values[index], fixed_mixed_log_ratio(t, q, anchor, centre, scale, japan_minus_us))
    end
    observed_anchor || error("Expected the reference among the observed weather coordinates")
    return cells
end

function compare_country_cells(fixed, neural, support)
    support_counts = Dict((parse(Int, row[1]), parse(Int, row[3])) => Tuple(parse.(Int, row[5:8]))
                          for row in support if any(!=("0"), row[5:8]))
    keys(fixed) == keys(neural) == keys(support_counts) || error("Expected identical occupied cells")
    rows = NamedTuple[]
    for key in sort!(collect(keys(fixed)))
        values = fixed[key]
        counts = length.(values)
        saved_counts, neural_ratio = neural[key]
        counts == support_counts[key] == saved_counts || error("Mismatched location-days in cell $key")
        japan = vcat(values[1], values[2])
        us = vcat(values[3], values[4])
        min_days = min(length(japan), length(us))
        min_days > 0 || continue
        fixed_ratio = (mean(japan) + mean(us)) / 2
        push!(rows, (; key, japan_days=length(japan), us_days=length(us), min_days,
                      location_days=counts, fixed_ratio, neural_ratio))
    end
    return rows
end

function country_agreement(rows)
    fixed = getproperty.(rows, :fixed_ratio)
    neural = getproperty.(rows, :neural_ratio)
    signs = zip(sign.(fixed), sign.(neural))
    both_negative = count(==((-1, -1)), signs)
    both_positive = count(==((1, 1)), signs)
    return (; cells=length(rows), same_sign=both_negative + both_positive, both_negative, both_positive,
            fixed_negative_neural_positive=count(==((-1, 1)), signs),
            fixed_positive_neural_negative=count(==((1, -1)), signs),
            either_zero=count(pair -> any(iszero, pair), signs),
            fixed_median=median(fixed), neural_median=median(neural),
            rms_difference=sqrt(mean(abs2, neural .- fixed)))
end

function location_agreement(rows, threshold)
    subset = filter(row -> minimum(row.location_days) >= threshold, rows)
    stats = country_agreement(subset)
    fixed_min, fixed_max = extrema(row.fixed_ratio for row in subset)
    neural_min, neural_max = extrema(row.neural_ratio for row in subset)
    location_days = map(index -> sum(row.location_days[index] for row in subset), eachindex(LOCATIONS))
    return (; min_location_days=threshold, stats..., fixed_min, fixed_max, neural_min, neural_max,
            location_days)
end

function write_location_agreement(io, rows, thresholds)
    summary = map(threshold -> location_agreement(rows, threshold), thresholds)
    csv(io, Base.front(keys(first(summary)))..., string.(LOCATIONS, "_days")...)
    for row in summary
        csv(io, Base.front(values(row))..., row.location_days...)
    end
end

function run_country_response_agreement(weather_dir, neural_dir, fixed_dir, output;
                                        four_location_support=false)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    support, linear = map(pair -> agreement_rows(weather_dir, pair...), AGREEMENT_INPUTS[1:2])
    neural_record = indexed_record(neural_dir, MIXED_MAP_INPUTS[1])
    fit, selection, parameters = map(pair -> indexed_record(fixed_dir, pair), FIXED_MIXED_INPUTS)
    neural_fit = neural_record["source_fit"]
    for key in ("weather_sha256", "weather_mean", "weather_sd", "training_bounds",
                "lag_days", "japan_law", "pcr_law", "locations", "screen")
        fit[key] == neural_fit[key] || error("Training fits disagree on $key")
    end
    neural = Dict((parse(Int, row[1]), parse(Int, row[2])) =>
                  (Tuple(parse.(Int, row[3:6])), isempty(row[10]) ? nothing : parse(Float64, row[10]))
                  for row in agreement_rows(neural_dir, MIXED_MAP_INPUTS[2]...))
    anchor = (neural_record["reference_temperature_c"], neural_record["reference_specific_humidity_g_kg"])
    weather = agreement_responses(linear)
    weights = parameters["weights"]
    weights[3] - weights[2] ≈ selection["us_minus_japan"] || error("Fixed-mixed contrast mismatch")
    fixed = fixed_mixed_cells(weather, anchor, fit["weather_mean"], fit["weather_sd"], weights[2] - weights[3])
    rows = compare_country_cells(fixed, neural, support)
    summary = map((1, 10)) do threshold
        (; min_country_days=threshold, country_agreement(filter(row -> row.min_days >= threshold, rows))...)
    end
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started_at,
        "weather_export_sha256" => Dict(AGREEMENT_INPUTS[1:2]),
        "neural_map_sha256" => Dict(MIXED_MAP_INPUTS), "fixed_mixed_profile_sha256" => Dict(FIXED_MIXED_INPUTS),
        "variants" => [fit["variant"], neural_fit["variant"]],
        "reference_temperature_c" => anchor[1], "reference_specific_humidity_g_kg" => anchor[2],
        "weather_bin_widths_c_g_kg" => [2, 1],
        "minimum_days_per_country" => [1, 10],
        "weighting" => "half per country in each cell, equal days within each country and equal cells in each summary",
        "contrast" => "Japan minus US fitted log weather multiplier relative to the shared observed reference",
    )
    for key in ("locations", "training_bounds", "lag_days", "screen", "japan_law", "pcr_law", "weather_sha256")
        record[key] = fit[key]
    end
    location_thresholds = (1, 10)
    if four_location_support
        record["minimum_days_per_location"] = collect(location_thresholds)
        record["training_days_per_location"] = length(REFERENCE)
    end
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "agreement"))
        open(joinpath(result, "cells.csv"), "w") do io
            csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg", "japan_days", "us_days",
                "fixed_mixed_log_ratio", "country_mixed_neural_log_ratio")
            for row in rows
                csv(io, row.key..., row.japan_days, row.us_days, row.fixed_ratio, row.neural_ratio)
            end
        end
        open(joinpath(result, "agreement.csv"), "w") do io
            csv(io, keys(first(summary))...)
            foreach(row -> csv(io, values(row)...), summary)
        end
        if four_location_support
            open(joinpath(result, "location-agreement.csv"), "w") do io
                write_location_agreement(io, rows, location_thresholds)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return summary
end

if abspath(PROGRAM_FILE) == @__FILE__
    four_location_support = !isempty(ARGS) && first(ARGS) == "--four-location-support"
    arguments = four_location_support ? ARGS[2:end] : ARGS
    length(arguments) == 4 || error("usage: pilot_country_response_agreement.jl [--four-location-support] WEATHER_EXPORT_DIR NEURAL_MAP_DIR FIXED_PROFILE_DIR NEW_OUTPUT_DIR")
    run_country_response_agreement(arguments...; four_location_support)
end
