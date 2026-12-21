#!/usr/bin/env julia
# Compare the two saved #555 endpoints on shared training weather.
include("pilot_mixed_weather_map.jl")

function nested_temperature_rows(grid, equality, unrestricted)
    z = grid.ref.standardised
    anchor = z[:, grid.anchor:grid.anchor]
    # The same two tanh features as the training pipeline. Centring at
    # the observed anchor cancels the fit's constant centring terms.
    temperature = climate_response([1 0 0 1], z, anchor)
    joint = climate_response([0.5 0.5 0 1], z, anchor)
    features = permutedims(hcat(temperature, joint))
    shared_response = equality * features
    separate_response = unrestricted * features
    return map(grid.cells) do cell
        contrast = if cell.support == 0
            nothing
        else
            paired(response) =
                paired_climate_contrast(view(response, :, cell.jp), view(response, :, cell.us)).paired
            shared, separate = paired(shared_response), paired(separate_response)
            (; shared, separate, change=separate - shared)
        end
        (; cell.key, cell.counts, cell.support, contrast)
    end
end

function nested_temperature_summary(rows, minimum_days)
    cells = filter(row -> row.support >= minimum_days, rows)
    isempty(cells) && return nothing
    contrasts = getproperty.(cells, :contrast)
    shared, separate, change = (getproperty.(contrasts, field) for field in (:shared, :separate, :change))
    return (;
        min_days_per_country=minimum_days, cells=length(cells),
        japan_days=sum(row -> sum(row.counts[1:2]), cells),
        us_days=sum(row -> sum(row.counts[3:4]), cells),
        shared_positive=count(>(0), shared), shared_negative=count(<(0), shared),
        separate_positive=count(>(0), separate), separate_negative=count(<(0), separate),
        positive_to_negative=count(i -> shared[i] > 0 > separate[i], eachindex(shared)),
        negative_to_positive=count(i -> shared[i] < 0 < separate[i], eachindex(shared)),
        shared_median=median(shared), separate_median=median(separate), change_median=median(change),
        change_rms=sqrt(mean(abs2, change)), change_min=minimum(change), change_max=maximum(change),
    )
end

function write_nested_temperature_cells(io, rows)
    csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg",
        "jp_01_days", "jp_47_days", "hhs1_days", "hhs5_days", "min_country_days",
        "shared_temperature_log_ratio", "separate_temperature_log_ratio", "change_log_ratio")
    for row in rows
        contrast = isnothing(row.contrast) ? ("", "", "") : values(row.contrast)
        csv(io, row.key..., row.counts..., row.support, contrast...)
    end
end

function write_nested_temperature_svg(io, rows, reference, synthetic)
    kind = synthetic ? "SYNTHETIC CHECK" : "PILOT TRAINING WEATHER"
    write_training_weather_svg(io, rows, reference;
        kind, title="Japan–US weather contrast in two nested fits",
        description="Log weather-multiplier ratios for Japan relative to the US, compared between two nested fits at identical observed training weather.",
        subtitle=mark -> "Japan minus US in log weather multipliers, anchored at the marked weather pair $mark.",
        panels=((:shared, "A   Shared temperature weight"),
                (:separate, "B   Country-specific temperature weights"),
                (:change, "C   Change after freeing temperature weight")),
        format_value=v -> string(round(v; digits=3)),
        footer=("A–C average fitted contrasts at observed pairs in shared 2 °C × 1 g/kg cells with half the weight from each country.",
                "C shows B minus A on the same log scale. D counts location-days. Blank contrast cells lack paired support. Point estimates."))
end

function nested_temperature_endpoint(source, directory, label, expected_count)
    endpoint = only(filter(fit -> fit["fit"] == label, source["fits"]))
    selected = endpoint["selected_fit"]
    selected["converged"] === true && 0 <= selected["gradient_maximum"] <= 1e-4 ||
        throw(ArgumentError("Saved $label endpoint failed the gradient criterion"))
    contents = read(joinpath(directory, label, "parameters.toml"), String)
    parameters = TOML.parse(contents)
    w = parameters["weights"]
    length(w) == expected_count && all(isfinite, w) ||
        throw(ArgumentError("Incorrect weights for the saved $label endpoint"))
    # The top-level vector follows the saved mixed or separate design.
    weights = label == "equality" ? [w[1] w[2]; w[1] w[3]] : [w[1] w[2]; w[3] w[4]]
    for id in IDS
        country = Geo.is_japan(id) ? 1 : 2
        parameters["locations"][id]["weights"] == weights[country, :] ||
            throw(ArgumentError("Saved $label weights disagree for $id"))
    end
    pin = Dict("parameters_sha256" => bytes2hex(sha256(contents)),
               "japan_weights" => weights[1, :], "us_weights" => weights[2, :],
               "selected_fit" => selected)
    return (; weights, pin)
end

function run_nested_temperature_map(directory, weather_path, output; synthetic=false)
    ispath(output) && throw(ArgumentError("Choose a new output directory"))
    started = now(UTC)
    source_text = read(joinpath(directory, "run.toml"), String)
    source = TOML.parse(source_text)
    settings = source["run_configuration"]
    settings["training_only"] === true && settings["synthetic"] === synthetic &&
        settings["training_bounds"] == string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]) &&
        sort(settings["locations"]) == sort(collect(IDS)) && settings["lag_days"] == 0 &&
        settings["screen"] == "baseline" && settings["japan_law"] == "nb2_offset" &&
        settings["pcr_law"] == "beta_binomial" ||
        throw(ArgumentError("Expected the zero-lag, four-location training endpoints from #555"))
    pin = source["weather_sha256"]
    synthetic || pin == Geo.REGIONAL_SHA || throw(ArgumentError("Expected the pinned regional weather"))
    grid = mixed_weather_cells(Geo.read_weather(weather_path; expected_sha256=pin))
    vec(grid.ref.centre) ≈ source["weather_mean"] && vec(grid.ref.scale) ≈ source["weather_sd"] ||
        throw(ArgumentError("Weather scaling differs from the saved fits"))
    equality = nested_temperature_endpoint(source, directory, "equality", 3)
    unrestricted = nested_temperature_endpoint(source, directory, "unrestricted", 4)
    rows = nested_temperature_rows(grid, equality.weights, unrestricted.weights)
    summaries = filter(!isnothing, [nested_temperature_summary(rows, n) for n in (1, 10)])
    record = Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => synthetic,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_fit_commit" => source["commit"], "source_fit_run_sha256" => bytes2hex(sha256(source_text)),
        "source_fit_settings" => settings, "weather_sha256" => pin,
        "weather_mean" => source["weather_mean"], "weather_sd" => source["weather_sd"],
        "equality" => equality.pin, "unrestricted" => unrestricted.pin,
        "bin_widths_c_g_kg" => [2, 1], "bins" => "zero-origin, lower inclusive, upper exclusive",
        "reference_rule" => "maximise min country days, nearest observed point to country-balanced standardised cell mean",
        "reference_temperature_c" => grid.reference[1], "reference_specific_humidity_g_kg" => grid.reference[2],
        "weighting" => "half per country within cell, equal location-days within country, equal cells in summaries",
        "contrast" => "Japan minus US log weather multiplier relative to common reference",
        "change" => "unrestricted minus equality", "occupied_cells" => length(rows),
        "shared_cells" => first(summaries).cells, "started_at_utc" => started,
    )
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do temp
        result = mkdir(joinpath(temp, "figure"))
        open(io -> write_nested_temperature_cells(io, rows), joinpath(result, "cells.csv"), "w")
        open(joinpath(result, "summary.csv"), "w") do io
            csv(io, keys(first(summaries))...)
            for summary in summaries
                csv(io, values(summary)...)
            end
        end
        open(io -> write_nested_temperature_svg(io, rows, grid.reference, synthetic),
             joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return summaries
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || throw(ArgumentError(
        "usage: pilot_nested_temperature_map.jl SAVED_TEMPERATURE_CONTRAST_DIR REGIONAL_WEATHER_CSV NEW_OUTPUT_DIR"))
    summaries = run_nested_temperature_map(ARGS...)
    println("Compared saved temperature endpoints over $(first(summaries).cells) shared training-weather cells.")
end
