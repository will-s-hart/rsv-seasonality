#!/usr/bin/env julia
module FigureTwo

using Dates, Printf, TOML, RSVSeasonality
include("m13_paired_regional_refits.jl")
include("m12_humidity_contrast_support.jl")
include("m12_climate_fit_agreement.jl")
const R = M13PairedRegionalRefits
const H = M12HumidityContrastSupport
include("m13_figure_two_inputs.jl")
include("m13_figure_two_svg.jl")

# Keep the tail probabilities exact at integer ranks (e.g. 1 of 40).
const INTERVAL_LEVEL = 95 // 100

function interval(getvalue, original, refits)
    estimate = ismissing(original) ? missing : getvalue(original)
    values = [getvalue(draw) for draw in skipmissing(refits)]
    all(isfinite, values) || error("nonfinite refit prediction")
    bounds = RSVSeasonality._outbreak_refit_interval!(values, INTERVAL_LEVEL)
    lower, upper = ismissing(bounds) ? (missing, missing) : bounds
    return (; estimate, lower, upper, usable=length(values), planned=length(refits))
end

function summarise!(weekly, humidity, panel, support, model, run, original, refit_run, draws)
    wide = run["settings"]["units"] == 8
    series = wide ? Symbol(model, "8") : model
    contrasts = increments(panel, support, model)
    point = project(endpoint(panel, run, original, model), contrasts)
    samples = [project(endpoint(panel, refit_run, draw, model), contrasts) for draw in draws]
    for (k, inc) in pairs(contrasts)
        h = interval(x -> x.humidity[k], point, samples)
        push!(humidity, (; series, temperature_c=inc.t, lower_humidity_g_kg=inc.q,
            upper_humidity_g_kg=inc.q+1, location_id=inc.id, change_percent=h.estimate,
            h.lower, h.upper, prefectures=inc.japan, hhs_regions=inc.us, h.usable, h.planned))
    end
    for (i, row) in pairs(panel), (j, w) in pairs(row.weeks)
        date = row.days[first(w)+3]
        reported = RSVSeasonality._outbreak_observed_activity(row.observations[j])
        climate = interval(x -> x.weekly[i].climate[j], point, samples)
        activity = interval(x -> x.weekly[i].activity[j], point, samples)
        push!(weekly, (; location_id=row.id, row.country_code, series, date, reported,
            multiplier=climate.estimate, climate_lower=climate.lower, climate_upper=climate.upper,
            activity=activity.estimate, activity_lower=activity.lower, activity_upper=activity.upper,
            climate.usable, climate.planned))
    end
end

field(x) = string(x)
field(::Missing) = ""
field(x::AbstractString) = occursin(r"[,\r\n\"]", x) ? "\"" * replace(x, "\"" => "\"\"") * "\"" : x

function table(path, rows, columns)
    open(path, "w") do io
        println(io, join(columns, ','))
        for row in rows
            println(io, join((field(row[k]) for k in columns), ','))
        end
    end
end

function export_figure(bundle_dir, original_dir, paired_dir, output, jp, us;
                       wider=nothing, unsmoothed=nothing)
    started = now(UTC)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    bundle = R.read_m9_bundle(bundle_dir)
    sites = R.available_locations(bundle)
    panel = R.m10_inputs(sites).panel
    selected = [only(s for s in sites if s.id == id && s.country_code == country)
                for (id, country) in ((jp, "JP"), (us, "US"))]
    inputs = Dict(name => R.digest(joinpath(bundle_dir, name)) for name in R.BUNDLE_INPUTS)
    run = read_run(original_dir, inputs, 4)
    original = original_weeks(panel, TOML.parsefile(joinpath(original_dir, "fit.toml")))
    refits = read_run(paired_dir, inputs, 4)
    check_refit_settings(run, refits)
    draws = [read_draw(paired_dir, i) for i in 1:refits["settings"]["draws"]]
    support = humidity_support(sites)
    weekly, humidity, similar = NamedTuple[], NamedTuple[], NamedTuple[]
    for model in R.PAIRED_MODELS
        summarise!(weekly, humidity, panel, support, model, run, original, refits, draws)
    end
    for model in (:free, :varying)
        append!(similar, similar_curves(panel, unsmoothed, inputs, model))
    end
    if !isnothing(wider)
        wide = read_run(wider, inputs, 8)
        fit = original_weeks(panel, TOML.parsefile(joinpath(wider, "fit.toml")))
        for model in (:free, :varying)
            summarise!(weekly, humidity, panel, support, model, wide, fit, nothing, ())
        end
    end
    summary = (; weekly, humidity, similar, selected, synthetic=bundle.data_kind == "synthetic")
    mkpath(output)
    table(joinpath(output, "weekly.csv"), weekly, keys(first(weekly)))
    table(joinpath(output, "humidity-contrasts.csv"), humidity,
          (:series, :temperature_c, :lower_humidity_g_kg, :upper_humidity_g_kg, :location_id,
           :change_percent, :lower, :upper, :prefectures, :hhs_regions, :usable, :planned))
    table(joinpath(output, "humidity-location-support.csv"), support,
          (:location, :country, :temperature_c, :lower_humidity_g_kg, :upper_humidity_g_kg,
           :paired_years, :supported))
    table(joinpath(output, "similar.csv"), similar, (:model, :index, :ll, :id, :date, :value))
    open(io -> render(io, summary), joinpath(output, "figure-two.svg"), "w")
    for (key, dir) in pairs((; original=original_dir, paired=paired_dir, wider, unsmoothed))
        isnothing(dir) && continue
        for (root, _, files) in walkdir(dir), file in files
            endswith(file, ".toml") || continue
            path = joinpath(root, file)
            inputs["$key/$(relpath(path, dir))"] = R.digest(path)
        end
    end
    root = dirname(@__DIR__)
    record = Dict("data_kind"=>bundle.data_kind, "started_at_utc"=>started,
        "finished_at_utc"=>now(UTC), "julia"=>string(VERSION), "locations"=>[jp, us],
        "commit"=>readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes"=>!isempty(readchomp(`git -C $root status --porcelain`)),
        "environment_sha256"=>R.digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
        "inputs_sha256"=>inputs, "refit_settings"=>refits["settings"],
        "absent_draws"=>findall(ismissing, draws), "interval_level"=>Float64(INTERVAL_LEVEL))
    R.write_refit_record(joinpath(output, "run.toml"), record)
    return summary
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in 6:8 || error("Usage: m13_figure_two.jl BUNDLE ORIGINAL PAIRED OUTPUT JP US [WIDER|-] [UNSMOOTHED]")
    optional(i) = i > length(ARGS) || ARGS[i] == "-" ? nothing : ARGS[i]
    FigureTwo.export_figure(ARGS[1:6]...; wider=optional(7), unsmoothed=optional(8))
end
