#!/usr/bin/env julia
module FigureFourErrors

using Dates, Statistics, TOML, RSVSeasonality
using RSVSeasonality: simulation_replicate, simulation_climate_effect, seasonal_outbreaks
include("m12_figure_four.jl")
include("m12_simulation_outbreaks.jl")
include("m12_simulation_batch.jl")
using .FigureFour: MODELS, ERROR_COLUMNS, CURVE_COLUMNS, evaluation_plan
using .M12SimulationOutbreaks: outbreak_counts, read_expected_counts, day_number, csv_row
using .M12SimulationOutbreaks.M9FittingInputs: read_m9_bundle, read_weeks, weekly_observation
using .M12SimulationOutbreaks.M9FittingInputs.M9BundleFormat: geography, read_table, LAST_DAY
using .M12SimulationBatch: read_configuration, job_path, file_hash, FORMULAS

const JOBS = (; network=:free, linear=:linear, linear_interaction=:linear_product,
              quadratic=:quadratic, quadratic_interaction=:quadratic_product)
const FIRST = Date(2013, 1, 1)
const DAYS = FIRST:Day(1):LAST_DAY
const WEEKLY = split("location_id,week_start,week_end,simulated_count,exposure,fitted_count", ',')

# A plan fixes the denominator independently of how many shards have arrived.
function batch_jobs(directories, configurations, plan)
    jobs, settings = Dict(), Dict()
    for directory in directories
        identity = TOML.parsefile(joinpath(directory, "run.toml"))["identity"]
        raw = identity["plan"]
        identity["data_kind"] == "synthetic" && identity["schema_version"] == 1 &&
            raw["role"] == "evaluation" || error("expected an evaluation batch")
        configs = [read_configuration(c, :evaluation) for c in raw["configuration"]
                   if c["name"] in configurations]
        isempty(configs) && error("no selected configuration in batch")
        for dataset in raw["dataset"]
            get(dataset, "reporting", "constant") == "constant" || continue
            scenario = Symbol(dataset["scenario"])
            id = simulation_replicate(scenario, :evaluation, dataset["index"]).simulation_id
            get(plan, id, nothing) == scenario || error("unplanned evaluation $id")
            panel = identity["resolved_panels"][id]
            for config in configs, (model, name) in pairs(JOBS)
                name in config.models || continue
                !config.rainfall && !config.change && (name != :free || config.units == 4) ||
                    error("expected primary temperature and humidity fits")
                job = only(j for j in config.jobs if j.model == name)
                key = (id, model)
                haskey(jobs, key) && error("duplicate fit for $id $model")
                recipe = (config.immunity_days, config.starts, config.iterations, config.seed)
                get!(settings, :recipe, recipe) == recipe || error("incompatible fitting settings")
                get!(settings, model, job.strength) == job.strength || error("mixed smoothing strengths")
                path = job_path(directory, config, (; simulation_id=id), job)
                jobs[key] = (; id, panel, directory, path, config, job)
            end
        end
    end
    isempty(jobs) && error("no constant-reporting evaluation jobs")
    return jobs
end

# These two CSVs are numeric with unquoted location codes and ISO dates.
# Read one fit at a time, retaining only its errors and seasonal counts.
function effects(path, ids; truth=false)
    values = Dict(id => fill(NaN, length(DAYS)) for id in ids)
    open(path) do io
        header = split(readline(io), ',')
        field = truth ? "log_climate_effect" : "fitted_log_climate_effect"
        header[1:3] == ["location_id", "date", field] || error("wrong daily series in $path")
        for line in eachline(io)
            fields = split(line, ','; limit=4)
            id, day = fields[1], Date(fields[2])
            haskey(values, id) && day <= LAST_DAY || error("unmatched $id $day")
            day < FIRST && continue # native opening days are for propagation only
            i = Dates.value(day - FIRST) + 1
            isnan(values[id][i]) || error("duplicate day $id $day")
            value = tryparse(Float64, fields[3])
            !isnothing(value) && isfinite(value) || return nothing
            values[id][i] = value
        end
        return all(id -> all(isfinite, values[id]), ids) ? values : nothing
    end
end

function effect_error(truth, fitted)
    keys(truth) == keys(fitted) || error("different location sets")
    all(id -> axes(fitted[id]) == axes(truth[id]), keys(truth)) || error("different day sets")
    differences = [fitted[id] .- truth[id] for id in sort!(collect(keys(truth)))]
    centre = mean(mean, differences)
    return sqrt(mean(row -> mean(x -> abs2(x - centre), row), differences))
end

function generating_series(job)
    (; directory, panel, id) = job
    pin = TOML.parsefile(joinpath(directory, "inputs", id * ".toml"))
    bundle = joinpath(panel, id)
    file(name) = joinpath(bundle, name)
    pin["panel"] == panel && pin["input_sha256"]["simulation_run.toml"] == file_hash(joinpath(panel, "run.toml")) ||
        error("different simulation from fitted data for $id")
    run = TOML.parsefile(joinpath(panel, "run.toml"))
    run["data_kind"] == "synthetic" && run["role"] == "evaluation" &&
        any(d -> d["simulation_id"] == id && d["reporting"] == "constant", run["draws"]) ||
        error("wrong generating draw for $id")
    for name in ("locations.csv", "hhs_members.csv", "weekly.csv")
        file_hash(file(name)) == pin["input_sha256"][name] || error("changed $name for $id")
    end
    for name in ("daily_truth.csv", "weekly_truth.csv")
        file_hash(joinpath(panel, name)) == run["truth_sha256"][name] || error("changed $name for $id")
    end
    g = geography(file("locations.csv"), file("hhs_members.csv"))
    weeks = read_weeks(file("weekly.csv"), g.ids, g.countries)
    daily = effects(joinpath(panel, "daily_truth.csv"), g.ids; truth=true)
    isnothing(daily) && error("incomplete daily truth for $id")
    expected = read_expected_counts(joinpath(panel, "weekly_truth.csv"), id, weeks)
    observed = Dict((site, w.start_date) => w for site in g.ids for w in weeks[site]
                    if FIRST <= w.start_date <= w.end_date <= LAST_DAY &&
                       !ismissing(weekly_observation(g.countries[site], w)))
    # Determine the quiet week from all native reports. Then give both
    # expectations exactly the weekly context available in the fitted series.
    filter!(pair -> haskey(observed, first(pair)), expected)
    seasons = Dict(site => outbreak_counts(site, g.countries[site], weeks[site], expected)
                   for site in g.ids)
    return (; g.ids, daily, weeks, observed, seasons, bundle, run, pin)
end

function fitted_counts(path, truth)
    activity = Dict{Tuple{String,Date},Union{Missing,Float64}}()
    for row in read_table(path, WEEKLY)
        key = (row["location_id"], Date(row["week_start"]))
        w = get(truth.observed, key, nothing)
        !isnothing(w) && !haskey(activity, key) && w.end_date == Date(row["week_end"]) &&
            w.count == tryparse(Int, row["simulated_count"]) &&
            w.denominator == tryparse(Int, row["exposure"]) || error("mismatched simulated week $key")
        if isempty(row["fitted_count"])
            activity[key] = missing
            continue
        end
        value = tryparse(Float64, row["fitted_count"])
        !isnothing(value) && isfinite(value) && value >= 0 || return nothing
        activity[key] = value / w.denominator
    end
    length(activity) == length(truth.observed) && any(!ismissing, values(activity)) || return nothing
    return Dict(id => seasonal_outbreaks([day_number(w.start_date) for w in truth.weeks[id]],
                  [get(activity, (id, w.start_date), missing) for w in truth.weeks[id]],
                  truth.seasons[id].years) for id in truth.ids)
end

function checkpoint(job)
    isnothing(job) && return (; status="absent")
    path = joinpath(job.path, "run.toml")
    isfile(path) || return (; status="pending")
    record = TOML.parsefile(path)
    for (key, value) in (("data_kind", "synthetic"), ("role", "evaluation"),
                         ("simulation_id", job.id), ("configuration", job.config.name),
                         ("model", string(job.job.model)), ("direction", "free"),
                         ("smoothing", job.job.strength))
        record[key] == value || error("wrong $key for $(job.id)")
    end
    status = record["status"]
    status in ("unusable", "error", "blocked") && return (; status)
    status == "ok" && record["training_bounds"] == string.([FIRST, LAST_DAY]) &&
        !record["rainfall"] && !record["change"] && isfinite(record["log_likelihood"]) ||
        error("invalid fit for $(job.id)")
    return (; status, record, job)
end

function series_file(fit, name)
    path = joinpath(fit.job.path, name)
    return isfile(path) && file_hash(path) == get(fit.record["series_sha256"], name, "") ? path : nothing
end

function measure(fit, truth)
    failure(status) = (; status, effect=missing, counts=nothing)
    fit.status == "ok" || return failure(fit.status)
    pin = TOML.parsefile(joinpath(fit.job.directory, "inputs", fit.job.id * ".toml"))
    pin == truth.pin && fit.record["locations"] == truth.ids || error("unpaired data for $(fit.job.id)")
    path = series_file(fit, "daily.csv")
    daily = isnothing(path) ? nothing : effects(path, truth.ids)
    isnothing(daily) && return failure("daily_unavailable")
    effect = effect_error(truth.daily, daily)
    weekly = series_file(fit, "weekly.csv")
    counts = isnothing(weekly) ? nothing : fitted_counts(weekly, truth)
    return (; status="ok", effect, counts)
end

function common_seasons(truth, results)
    usable = [r.counts for r in results if !isnothing(r.counts)]
    (isnothing(truth) || isempty(usable)) && return Tuple{String,Int}[]
    return [(id, i) for id in truth.ids for i in eachindex(truth.seasons[id].years)
            if !ismissing(truth.seasons[id].expected[i].count) &&
                all(c -> !ismissing(c[id][i].count), usable)]
end

function write_curves(io, id, truth, fits, results)
    for name in ("weather_daily.csv", "state_population_daily.csv")
        file_hash(joinpath(truth.bundle, name)) == truth.pin["input_sha256"][name] ||
            error("different example weather")
    end
    locations = read_m9_bundle(truth.bundle).locations
    weather = prepare_climate_panel((_, d) -> d >= FIRST, locations)
    grid = collect(-2:0.05:2)
    support = [RSVSeasonality._climate_coverage(weather.rows, (z, z), 0.25, 14, 2).supported for z in grid]
    origin = findfirst(iszero, grid)
    if !support[origin]
        @warn "The joint mean lacks support. Panel A is unavailable for the planned example."
        return
    end
    multiplier = get(get(truth.run, "climate_multipliers", Dict()), "warm_peak_multiplier", 1.2)
    known = simulation_climate_effect(:warm_humid_peak, [grid'; grid']; warm_peak_multiplier=multiplier)
    curves = map(fits, results) do fit, result
        path = ismissing(result.effect) ? nothing : series_file(fit, "parameters.toml")
        isnothing(path) && return fill(missing, length(grid))
        surface = fit.job.job.model == :free ? ClimateNetwork(fit.record["units"]) : FORMULAS[fit.job.job.model]
        weights = TOML.parsefile(path)["weights"]
        scale = fit.record["weather_scale"]
        function evaluate(z)
            x = [(s.centre + z*s.sd - f["centre"]) / f["sd"] for (s, f) in zip(weather.scale, scale)]
            surface(weights, x)
        end
        return evaluate.(grid)
    end
    for (i, z) in pairs(grid)
        ratio(v) = support[i] ? exp(v[i] - v[origin]) : missing
        csv_row(io, id, z, ratio(known), ratio.(curves)...)
    end
end

function export_errors(plan_path, configurations, output, directories)
    ispath(output) && error("choose a new output")
    started = now(UTC)
    settings = TOML.parsefile(plan_path)
    settings["mock"] isa Bool || error("declare whether predictions are mock data")
    plan = evaluation_plan(settings["replicates"])
    example = settings["example_id"]
    get(plan, example, nothing) == :warm_humid_peak || error("expected a planned warm, humid example")
    jobs = batch_jobs(directories, split(configurations, ','), plan)
    mktempdir(mkpath(dirname(abspath(output)))) do tmp
        cp(plan_path, joinpath(tmp, "plan.toml"))
        errors, coverage, curves = IOBuffer(), IOBuffer(), IOBuffer()
        csv_row(errors, ERROR_COLUMNS...)
        csv_row(curves, CURVE_COLUMNS...)
        csv_row(coverage, "simulation_id", "model", "fit_status", "count_status", "locations",
                "reference_days", "planned_seasons", "common_seasons")
        for id in sort!(collect(keys(plan)))
            fits = [checkpoint(get(jobs, (id, model), nothing)) for model in MODELS]
            # Even if every fit fails, draw the prespecified truth when available.
            sources = [jobs[id, model] for model in MODELS if haskey(jobs, (id, model))]
            source = findfirst(j -> isfile(joinpath(j.directory, "inputs", id * ".toml")), sources)
            truth = isnothing(source) ? nothing : generating_series(sources[source])
            isnothing(truth) && any(f -> f.status == "ok", fits) && error("missing simulation pin for $id")
            results = [measure(f, truth) for f in fits]
            seasons = common_seasons(truth, results)
            n = isnothing(truth) ? missing : length(truth.ids)
            for (model, r) in zip(MODELS, results)
                count_status = ismissing(r.effect) ? "no_fit" : isnothing(r.counts) ? "weekly_unavailable" :
                               isempty(seasons) ? "no_common_season" : "ok"
                mae = count_status == "ok" ? mean(abs(r.counts[site][k].count -
                    truth.seasons[site].expected[k].count) for (site, k) in seasons) : missing
                csv_row(errors, id, model, ismissing(r.effect) ? "failed" : "ok", r.effect, mae)
                csv_row(coverage, id, model, r.status, count_status, n, n*length(DAYS), 4n,
                        count_status == "ok" ? length(seasons) : 0)
            end
            if id == example && !isnothing(truth)
                write_curves(curves, id, truth, fits, results)
            elseif id == example
                @warn "Planned example has no simulation yet. Error tables are available, panel A is pending."
            end
        end
        for (name, io) in (("errors", errors), ("coverage", coverage), ("multipliers", curves))
            write(joinpath(tmp, name * ".csv"), take!(io))
        end
        record = Dict("data_kind" => "synthetic", "mock" => settings["mock"],
            "execution" => M12SimulationBatch.execution_record(), "fit_starts" => 0,
            "training_bounds" => string.([FIRST, LAST_DAY]), "reporting" => "constant",
            "example_id" => example, "role" => "evaluation",
            "configurations" => configurations, "plan_sha256" => file_hash(plan_path),
            "batch_run_sha256" => [file_hash(joinpath(d, "run.toml")) for d in directories],
            "julia_version" => string(VERSION), "started_at_utc" => started, "finished_at_utc" => now(UTC))
        open(io -> TOML.print(io, record; sorted=true), joinpath(tmp, "run.toml"), "w")
        mv(tmp, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) >= 4 || error("usage: m12_figure_four_errors.jl PLAN.toml CONFIG[,CONFIG] OUTPUT BATCH...")
    FigureFourErrors.export_errors(ARGS[1], ARGS[2], ARGS[3], ARGS[4:end])
end
