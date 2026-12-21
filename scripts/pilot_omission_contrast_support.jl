#!/usr/bin/env julia
# Compare saved fixed-mixed readouts on identical observed weather.
include("pilot_country_response_agreement.jl")
using .AgreementWeather: REGIONAL_SHA, read_weather, weather_matrix

const OMISSION_CONTRAST_INPUTS = (
    "omit_hokkaido" => (
        "run.toml" => "c3c54e3e3b472e39bd741996a5ca7507ed4e2fd149a40563cb117b3b5ea1cf4b",
        "unrestricted/run.toml" => "e7986f64eb9401d9fbdf727cf85fed85dbbb32a55c6ed13e09333d530418b48e",
        "unrestricted/parameters.toml" => "349936e878965b0013b7d4d630f975fffb2071edb0c1b5e31cd8bb3e1c766422",
    ),
    "omit_okinawa" => (
        "run.toml" => "30a0e03a1320fed17f4a0012dfe44a78096457466070adc6c8f3ef8b02b1627c",
        "unrestricted/run.toml" => "b144a120711a5b3a0de424479c3a7299cdb6f999a00c154afc3dee2a49604f1e",
        "unrestricted/parameters.toml" => "b2e3a404ab0161340edf302fd3800186874252ced1d58e32a01b3258bd871587",
    ),
    "all_locations" => FIXED_MIXED_INPUTS,
)

function omission_weather_grid(weather, dates=REFERENCE)
    points = reduce(hcat, (weather_matrix(weather[id], dates) for id in LOCATIONS))
    members = Dict{Tuple{Int,Int},NTuple{4,Vector{Int}}}()
    for (i, point) in enumerate(eachcol(points))
        cell = get!(() -> ntuple(_ -> Int[], 4), members, agreement_cell(point...))
        push!(cell[cld(i, length(dates))], i)
    end
    cells = map(sort!(collect(keys(members)))) do key
        hokkaido, okinawa, region1, region5 = members[key]
        counts = length.(members[key])
        groups = (hokkaido, okinawa, vcat(region1, region5))
        (; key, counts, groups, min_group_days=minimum(length, groups))
    end
    # Maximise the smallest group count. Ties use the sorted cell order.
    # The anchor is the first day in Hokkaido in that cell.
    best = argmax(cell -> cell.min_group_days, cells)
    best.min_group_days > 0 || error("No cell contains both prefectures and the pooled US")
    anchor = Tuple(points[:, first(best.groups[1])])
    return (; points, cells, anchor)
end

function omission_cell_contrasts(grid, readouts)
    return map(filter(cell -> cell.min_group_days > 0, grid.cells)) do cell
        contrasts = map(readouts) do fit
            function log_ratio(i)
                return fixed_mixed_log_ratio(view(grid.points, :, i)..., grid.anchor, fit.centre,
                                             fit.scale, fit.japan_minus_us)
            end
            return mean(group -> mean(log_ratio, group), cell.groups)
        end
        return (; cell.counts, cell.min_group_days, contrasts)
    end
end

function omission_agreement(rows, fit_names, minimum_days)
    subset = filter(row -> row.min_group_days >= minimum_days, rows)
    return [
        let a = [row.contrasts[i] for row in subset], b = [row.contrasts[j] for row in subset]
            (; first_fit=fit_names[i], second_fit=fit_names[j], minimum_days,
               cells=length(subset), same_nonzero_sign=count(pair -> pair[1] == pair[2] != 0,
                                                           zip(sign.(a), sign.(b))),
               first_median=median(a), second_median=median(b),
               first_rms=sqrt(mean(abs2, a)), second_rms=sqrt(mean(abs2, b)),
               rms_difference=sqrt(mean(abs2, a .- b)))
        end
        for i in 1:length(fit_names) for j in i+1:length(fit_names) if !isempty(subset)
    ]
end

function run_omission_contrast_support(weather_path, fit_directories, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    grid = omission_weather_grid(read_weather(weather_path))
    source_fits = Dict{String,Any}()
    fit_names = first.(OMISSION_CONTRAST_INPUTS)
    readouts = map(fit_directories, OMISSION_CONTRAST_INPUTS) do directory, (name, pins)
        fit, selection, parameters = map(pin -> indexed_record(directory, pin), pins)
        fit["weather_sha256"] == REGIONAL_SHA || error("Saved fit uses different weather")
        weights = parameters["weights"]
        difference = weights[2] - weights[3]
        difference ≈ -selection["us_minus_japan"] || error("Saved contrast mismatch")
        source_fits[name] = Dict("input_sha256" => Dict(pins), "fit" => fit, "unrestricted" => selection)
        return (; centre=fit["weather_mean"], scale=fit["weather_sd"], japan_minus_us=difference)
    end
    rows = omission_cell_contrasts(grid, readouts)
    thresholds = (1, 10)
    summary = vcat(map(days -> omission_agreement(rows, fit_names, days), thresholds)...)

    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started_at,
        "regional_sha256" => REGIONAL_SHA, "source_fits" => source_fits,
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "weather_bin_widths_c_g_kg" => [2, 1],
        "bin_interval" => "zero origin, lower inclusive, upper exclusive",
        "minimum_days_per_group" => collect(thresholds),
        "anchor_rule" => "maximise minimum group count, ties by lower temperature then humidity edge; earliest Hokkaido day in that cell",
        "anchor_temperature_c" => grid.anchor[1], "anchor_specific_humidity_g_kg" => grid.anchor[2],
        "weighting" => "equal across Hokkaido, Okinawa and pooled US within cell, equal across days within each group, equal across cells",
        "contrast" => "Japan minus US fitted log weather multiplier relative to the shared anchor",
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "comparison"))
        open(joinpath(result, "support.csv"), "w") do io
            csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg",
                "hokkaido_days", "okinawa_days", "hhs1_days", "hhs5_days", "min_group_days")
            for cell in grid.cells
                csv(io, cell.key..., cell.counts..., cell.min_group_days)
            end
        end
        open(joinpath(result, "agreement.csv"), "w") do io
            csv(io, keys(first(summary))...)
            foreach(row -> csv(io, values(row)...), summary)
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 5 || error("usage: pilot_omission_contrast_support.jl REGIONAL_CSV OMIT_HOKKAIDO_PROFILE OMIT_OKINAWA_PROFILE ALL_LOCATIONS_PROFILE NEW_OUTPUT_DIR")
    run_omission_contrast_support(ARGS[1], Tuple(ARGS[2:4]), ARGS[5])
end
