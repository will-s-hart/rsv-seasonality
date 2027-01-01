#!/usr/bin/env julia

module FigureFourErrors

using Dates, Statistics, TOML
using RSVSeasonality: climate_parameters, ClimateNetwork, simulation_climate_effect,
    simulation_replicate, prepare_climate_panel, _climate_coverage, outbreak_years, seasonal_outbreaks

include("m12_figure_four.jl")
include("m12_simulation_study_plans.jl")
include("m12_simulation_batch.jl")
include("m12_simulation_outbreaks.jl")
using .FigureFour: MODELS
using .M12SimulationBatch: file_hash, job_path, read_configuration, FORMULAS
using .M12SimulationOutbreaks: read_expected_counts, expected_activity, day_number, csv_row
using .M12SimulationOutbreaks.M9FittingInputs: read_weeks, read_m9_bundle
using .M12SimulationOutbreaks.M9FittingInputs.M9BundleFormat: geography, read_table, parse_measurement, FIRST_DAY, LAST_DAY
using .M12SimulationOutbreaks.M9FittingInputs.M9BundleFormat.DemographyInputCSV: read_csv

const BATCH_MODELS = (; network=:free, linear=:linear, linear_interaction=:linear_product,
                        quadratic=:quadratic, quadratic_interaction=:quadratic_product)
const EXAMPLE = simulation_replicate(:warm_humid_peak, :evaluation, 1).simulation_id
const DAYS = Date(2013, 1, 1):Day(1):LAST_DAY
const WEEKLY = split("location_id,week_start,week_end,simulated_count,exposure,fitted_count", ',')

# Count planned datasets even if a batch has not started or finished.
function study_totals()
    totals = Dict{String,Int}()
    for batch in M12SimulationStudyPlans.study_batches("", false)
        batch.role == :evaluation || continue
        for d in batch.datasets
            d.reporting == :constant || continue
            key = string(d.scenario)
            totals[key] = get(totals, key, 0) + 1
        end
    end
    return totals
end

function batch_inputs(batches, plan)
    inputs = Dict{String,NamedTuple}()
    strengths = Set()
    for root in batches
        identity = TOML.parsefile(joinpath(root, "run.toml"))["identity"]
        raw = identity["plan"]
        identity["data_kind"] == "synthetic" && identity["schema_version"] == 1 &&
            raw["role"] == "evaluation" || error("Expected a synthetic evaluation batch")
        config = read_configuration(only(c for c in raw["configuration"] if c["name"] == "shared"), :evaluation)
        !config.change && !config.rainfall && config.units == 4 &&
            all(in(config.models), values(BATCH_MODELS)) || error("Expected the shared Figure 4 models")
        push!(strengths, only(j.strength for j in config.jobs if j.model == :free))
        for d in raw["dataset"]
            get(d, "reporting", "constant") == "constant" || continue
            draw = simulation_replicate(Symbol(d["scenario"]), :evaluation, d["index"])
            id = draw.simulation_id
            haskey(plan, id) && !haskey(inputs, id) || error("Unplanned or duplicate dataset $id")
            inputs[id] = (; root, config, draw, panel=identity["resolved_panels"][id])
        end
    end
    length(strengths) == 1 || error("Use one shared smoothing strength")
    return inputs
end

# Keep effects by location and calendar day. The generator may also save
# local transmission noise, which is not part of its climate effect.
function daily_values(path, field, sites)
    header, rows = read_csv(path)
    header[1:3] == ["location_id", "date", field] || error("Unexpected daily series in $path")
    data = Dict(id => Vector{Union{Missing,Float64}}(missing, length(DAYS)) for id in sites.ids)
    seen = Set{Tuple{String,Date}}()
    for row in rows
        id, date = row["location_id"], Date(row["date"])
        FIRST_DAY[sites.countries[id]] <= date <= LAST_DAY || error("Unexpected day in $path")
        date < first(DAYS) && continue
        (id, date) in seen && error("Duplicate day in $path")
        push!(seen, (id, date))
        isempty(row[field]) && continue
        value = parse(Float64, row[field])
        isfinite(value) || error("Non-finite daily effect in $path")
        data[id][Dates.value(date - first(DAYS)) + 1] = value
    end
    return data
end

function climate_errors(truth, fitted)
    ids = sort!(collect(keys(truth)))
    common = map(ids) do id
        indices = findall(eachindex(truth[id])) do i
            !ismissing(truth[id][i]) && all(f -> !ismissing(f[id][i]), values(fitted))
        end
        isempty(indices) && error("No common climate days for $id")
        indices
    end
    # Centring the difference is equivalent to centring both log effects
    # on the same reference. A separate mean per location would hide bias.
    errors = Dict{Symbol,Float64}()
    for (model, fit) in fitted
        delta = [[fit[id][i] - truth[id][i] for i in indices] for (id, indices) in zip(ids, common)]
        centre = mean(mean, delta)
        errors[model] = sqrt(mean(x -> mean(d -> abs2(d - centre), x), delta))
    end
    return (; errors, days=sum(length, common))
end

function weekly_values(path, calendar)
    counts = Dict{Tuple{String,Date},Union{Missing,Float64}}()
    for r in read_table(path, WEEKLY)
        key = (r["location_id"], Date(r["week_start"]))
        haskey(counts, key) && error("Duplicate fitted week $key")
        week = calendar[key]
        Date(r["week_end"]) == week.end_date && week.start_date >= first(DAYS) &&
            isequal(parse(Int, r["simulated_count"]), week.count) &&
            isequal(parse(Int, r["exposure"]), week.denominator) ||
            error("Fitted week does not match simulated reports at $key")
        counts[key] = parse_measurement(Float64, r["fitted_count"], path)
    end
    return counts
end

# A gap can change the three-week mean, trough search or peak separation
# in an adjacent, complete year. Mask *before* all these operations, across
# the entire time series. The quiet week still uses the original reports.
function paired_counts(starts, native, reports, generated, predictions)
    years = outbreak_years(starts, reports, native)
    common = [!ismissing(reports[i]) && !ismissing(generated[i]) &&
              all(x -> !ismissing(x[i]), values(predictions)) for i in eachindex(starts)]
    count_series(x) = seasonal_outbreaks(starts, ifelse.(common, x, missing), years)
    return (; years, truth=count_series(generated),
            fitted=Dict(model => count_series(x) for (model, x) in predictions))
end

function count_errors(io, simulation_id, weeks, truth, fitted)
    sums = Dict(m => 0 for m in keys(fitted))
    seasons = 0
    for id in sort!(collect(keys(weeks)))
        series = weeks[id]
        starts = [day_number(w.start_date) for w in series]
        native = [w.source_week_year => starts[i] for (i, w) in enumerate(series)
                  if i == 1 || series[i-1].source_week_year != w.source_week_year]
        reports = [expected_activity(w.count, w.denominator) for w in series]
        activity(data) = [expected_activity(get(data, (id, w.start_date), missing), w.denominator)
                          for w in series]
        predictions = Dict(m => activity(x) for (m, x) in fitted)
        counts = paired_counts(starts, native, reports, activity(truth), predictions)
        for (i, (year, days)) in enumerate(counts.years)
            n = counts.truth[i].count
            if !ismissing(n)
                seasons += 1
                for m in keys(fitted)
                    sums[m] += abs(counts.fitted[m][i].count - n)
                end
            end
            start = ismissing(days) ? missing : first(DAYS) + Day(first(days))
            csv_row(io, simulation_id, id, year, start, n,
                    (haskey(fitted, m) ? counts.fitted[m][i].count : missing for m in MODELS)...)
        end
    end
    errors = Dict(m => total / seasons for (m, total) in sums if seasons > 0)
    return (; errors, seasons)
end

function simulation(input)
    (; root, panel, draw) = input
    id = draw.simulation_id
    directory = joinpath(panel, id)
    pin = TOML.parsefile(joinpath(root, "inputs", id * ".toml"))
    pin["panel"] == panel && pin["observation_seed"] == draw.seed || error("Wrong draw for $id")
    files = pin["input_sha256"]
    run = joinpath(panel, "run.toml")
    file_hash(run) == files["simulation_run.toml"] || error("Changed simulation for $id")
    record = TOML.parsefile(run)
    record["data_kind"] == "synthetic" && record["role"] == "evaluation" &&
        simulation_replicate(Symbol(record["scenario"]), :evaluation, record["replicate_index"]) == draw ||
        error("Expected the matching evaluation simulation")
    path(name) = joinpath(directory, name)
    for name in ("locations.csv", "hhs_members.csv", "weekly.csv", "manifest.toml")
        file_hash(path(name)) == files[name] || error("Changed $name for $id")
    end
    for name in ("daily_truth.csv", "weekly_truth.csv")
        file_hash(joinpath(panel, name)) == record["truth_sha256"][name] || error("Changed $name for $id")
    end
    sites = geography(path("locations.csv"), path("hhs_members.csv"))
    weeks = read_weeks(path("weekly.csv"), sites.ids, sites.countries)
    calendar = Dict((id, w.start_date) => w for (id, rows) in weeks for w in rows)
    return (; directory, sites, weeks, calendar, record, files)
end

function checkpoint(input, model, sim)
    (; root, config, draw) = input
    job = only(j for j in config.jobs if j.model == BATCH_MODELS[model])
    dir = job_path(root, config, draw, job)
    path = joinpath(dir, "run.toml")
    isfile(path) || return (; status="pending")
    fit = TOML.parsefile(path)
    fit["data_kind"] == "synthetic" && fit["simulation_id"] == draw.simulation_id &&
        fit["role"] == "evaluation" && fit["configuration"] == config.name &&
        fit["model"] == string(job.model) && fit["direction"] == "free" &&
        fit["smoothing"] == job.strength || error("Wrong checkpoint at $path")
    fit["status"] == "ok" || return (; status=fit["status"])
    fit["locations"] == sim.sites.ids && fit["training_bounds"] == string.([first(DAYS), last(DAYS)]) &&
        !fit["rainfall"] && !fit["change"] && fit["units"] == (model == :network ? 4 : 0) ||
        error("Incompatible fit at $path")
    function series(name)
        file = joinpath(dir, name)
        isfile(file) || return nothing
        file_hash(file) == fit["series_sha256"][name] || error("Changed $file")
        return file
    end
    daily = series("daily.csv")
    isnothing(daily) && return (; status="missing_daily")
    effect = daily_values(daily, "fitted_log_climate_effect", sim.sites)
    any(x -> all(ismissing, x), values(effect)) && return (; status="missing_daily")
    weekly = series("weekly.csv")
    counts = isnothing(weekly) ? nothing : weekly_values(weekly, sim.calendar)
    !isnothing(counts) && all(ismissing, values(counts)) && (counts = nothing)
    return (; status="ok", effect, counts, fit)
end

function example_curves(io, sim, fits)
    for name in ("weather_daily.csv", "state_population_daily.csv")
        file_hash(joinpath(sim.directory, name)) == sim.files[name] || error("Changed example $name")
    end
    bundle = read_m9_bundle(sim.directory)
    weather = prepare_climate_panel((_, date) -> date >= first(DAYS), bundle.locations)
    grid = collect(-2:0.05:2)
    supported = [_climate_coverage(weather.rows, (z, z), 0.25, 14, 2).supported for z in grid]
    origin = findfirst(iszero, grid)
    supported[origin] || error("Example lacks support at the joint mean")
    peak = sim.record["climate_multipliers"]["warm_peak_multiplier"]
    truth = simulation_climate_effect(:warm_humid_peak, [grid'; grid']; warm_peak_multiplier=peak)
    curves = map(MODELS) do model
        result = fits[model]
        result.status == "ok" || return fill(missing, length(grid))
        surface = model == :network ? ClimateNetwork(4) : FORMULAS[BATCH_MODELS[model]]
        weights = result.fit["coordinates"][1:climate_parameters(surface)]
        scale = result.fit["weather_scale"]
        length(scale) == 2 && all(i -> scale[i]["centre"] ≈ weather.scale[i].centre &&
                                    scale[i]["sd"] ≈ weather.scale[i].sd, 1:2) ||
            error("Example weather scale differs for $model")
        return [surface(weights, (z, z)) for z in grid]
    end
    csv_row(io, FigureFour.CURVE_COLUMNS...)
    for (i, z) in enumerate(grid)
        relative(curve) = supported[i] ? exp(curve[i] - curve[origin]) : missing
        csv_row(io, EXAMPLE, z, relative(truth), relative.(curves)...)
    end
end

function export_dataset(io, id, input)
    if isnothing(input) || !isfile(joinpath(input.root, "inputs", id * ".toml"))
        for m in MODELS
            csv_row(io.errors, id, m, "failed", missing, missing)
            csv_row(io.coverage, id, m, "pending", 0, 0)
        end
        return
    end
    sim = simulation(input)
    fits = Dict(m => checkpoint(input, m, sim) for m in MODELS)
    effects = Dict(m => r.effect for (m, r) in fits if r.status == "ok")
    predictions = Dict(m => r.counts for (m, r) in fits if r.status == "ok" && !isnothing(r.counts))
    daily = daily_values(joinpath(input.panel, "daily_truth.csv"), "log_climate_effect", sim.sites)
    climate = climate_errors(daily, effects)
    truth = read_expected_counts(joinpath(input.panel, "weekly_truth.csv"), id, sim.weeks)
    counts = count_errors(io.seasons, id, sim.weeks, truth, predictions)
    for m in MODELS
        ok = haskey(effects, m)
        csv_row(io.errors, id, m, ok ? "ok" : "failed",
                get(climate.errors, m, missing), get(counts.errors, m, missing))
        csv_row(io.coverage, id, m, fits[m].status, ok ? climate.days : 0,
                haskey(predictions, m) ? counts.seasons : 0)
    end
    id == EXAMPLE && example_curves(io.curves, sim, fits)
end

function export_figure(output, batches; mock=false)
    ispath(output) && error("Choose a new output directory")
    totals = study_totals()
    plan = FigureFour.evaluation_plan(totals)
    inputs = batch_inputs(batches, plan)
    settings = Dict("mock" => mock, "example_id" => EXAMPLE, "replicates" => totals)
    io = (; errors=IOBuffer(), coverage=IOBuffer(), seasons=IOBuffer(), curves=IOBuffer())
    csv_row(io.errors, FigureFour.ERROR_COLUMNS...)
    csv_row(io.coverage, "simulation_id", "model", "status", "location_days", "location_years")
    csv_row(io.seasons, "simulation_id", "location_id", "year", "season_start", "truth", MODELS...)
    for id in sort!(collect(keys(plan)))
        export_dataset(io, id, get(inputs, id, nothing))
    end
    source = mkpath(joinpath(output, "inputs"))
    open(f -> TOML.print(f, settings; sorted=true), joinpath(source, "plan.toml"), "w")
    write(joinpath(source, "errors.csv"), take!(io.errors))
    write(joinpath(output, "coverage.csv"), take!(io.coverage))
    write(joinpath(output, "seasons.csv"), take!(io.seasons))
    if position(io.curves) == 0
        @warn "Errors exported without a figure. The planned example $EXAMPLE has no simulation inputs."
        return nothing
    end
    write(joinpath(source, "multipliers.csv"), take!(io.curves))
    return FigureFour.render(source, joinpath(output, "figure"))
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) >= 2 || error("Usage: m12_figure_four_errors.jl NEW_OUTPUT EVALUATION_BATCH...")
    FigureFourErrors.export_figure(first(ARGS), ARGS[2:end])
end
