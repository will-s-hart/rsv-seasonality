#!/usr/bin/env julia

module FigureFour

using Printf, Statistics, TOML
using RSVSeasonality: TRANSMISSION_SCENARIOS, simulation_replicate, simulation_climate_effect

include("m9_bundle_format.jl")
using .M9BundleFormat: read_table, parse_measurement

const MODELS = (:network, :linear, :linear_interaction, :quadratic, :quadratic_interaction)
const MODEL_NAMES = ("Network", "Linear", "Linear + T×H", "Quadratic", "Quadratic + T×H")
const SHAPES = (
    flat=("No climate", "effect"),
    monotonic=("Decreasing",),
    monotonic_rainfall=("Decreasing", "with rainfall"),
    japan_baseline_change=("Decreasing", "with a change", "in Japan’s baseline"),
    moderate_nonmonotonic=("High at both", "extremes"),
    temperature_humidity_interaction=("Temperature ×", "humidity"),
    warm_humid_peak=("Warm, humid", "peak"),
    calendar=("Calendar", "seasonality only"),
)
const ERROR_COLUMNS = ["simulation_id", "model", "status", "effect_rmse", "count_mae"]
const CURVE_COLUMNS = ["simulation_id", "joint_sd", "truth", string.(MODELS)...]
const NO_FIT = (effect=missing, count=missing)

function evaluation_plan(replicates)
    Set(keys(replicates)) == Set(string.(TRANSMISSION_SCENARIOS)) ||
        error("Supply a planned total for each of the eight transmission scenarios")
    plan = Dict{String,Symbol}()
    for scenario in TRANSMISSION_SCENARIOS
        total = replicates[string(scenario)]
        total isa Int && total > 0 || error("Expected a positive replicate count for $scenario")
        for i in 1:total
            plan[simulation_replicate(scenario, :evaluation, i).simulation_id] = scenario
        end
    end
    return plan
end

function read_errors(path, plan)
    errors = Dict{Tuple{String,Symbol},NamedTuple}()
    for row in read_table(path, ERROR_COLUMNS)
        id, model = row["simulation_id"], Symbol(row["model"])
        haskey(plan, id) && model in MODELS || error("Unplanned comparison $id, $model")
        haskey(errors, (id, model)) && error("Duplicate fit for $id, $model")
        effect = parse_measurement(Float64, row["effect_rmse"], path)
        count = parse_measurement(Float64, row["count_mae"], path)
        if row["status"] == "ok"
            ismissing(effect) && error("Missing climate error for $id, $model")
        elseif row["status"] == "failed"
            ismissing(effect) && ismissing(count) || error("Failed fits cannot supply errors")
        else
            error("Expected ok or failed for $id, $model")
        end
        errors[id, model] = (; effect, count)
    end
    return errors
end

# Always subtract within a dataset before summarising. The paired network
# sample can differ between formulas, and between climate and count errors.
function paired_errors(pairs, field)
    usable = [(a[field], b[field]) for (a, b) in pairs
              if !ismissing(a[field]) && !ismissing(b[field])]
    n = length(usable)
    n == 0 && return (; n, network=missing, formula=missing, low=missing, mid=missing, high=missing)
    if n == 1
        network, formula = only(usable)
        return (; n, network, formula, low=missing, mid=network - formula, high=missing)
    end
    network, formula = first.(usable), last.(usable)
    low, mid, high = quantile(network .- formula, [0.025, 0.5, 0.975])
    return (; n, network=median(network), formula=median(formula), low, mid, high)
end

function summarise(plan, errors)
    rows = NamedTuple[]
    for scenario in TRANSMISSION_SCENARIOS
        ids = [id for (id, s) in plan if s == scenario]
        for model in MODELS[2:end]
            pairs = [(get(errors, (id, :network), NO_FIT), get(errors, (id, model), NO_FIT))
                     for id in ids]
            push!(rows, (; scenario, model, planned=length(ids),
                network_failed=count(p -> ismissing(p[1].effect), pairs),
                formula_failed=count(p -> ismissing(p[2].effect), pairs),
                effect=paired_errors(pairs, :effect), outbreaks=paired_errors(pairs, :count)))
        end
    end
    return rows
end

function read_curves(path, example)
    rows = read_table(path, CURVE_COLUMNS)
    all(r -> r["simulation_id"] == example, rows) || error("Example dataset does not match plan")
    x = [parse(Float64, r["joint_sd"]) for r in rows]
    length(x) >= 2 && all(isfinite, x) && all(>(0), diff(x)) ||
        error("Expected an increasing sequence of joint weather coordinates")
    curves = [[parse_measurement(Float64, r[key], path; strictly_positive=true)
               for r in rows] for key in CURVE_COLUMNS[3:end]]
    any(!ismissing, first(curves)) || error("Expected a known response")
    origin = findfirst(iszero, x)
    isnothing(origin) && error("Include the joint mean in the weather path")
    for curve in curves
        if any(!ismissing, curve)
            !ismissing(curve[origin]) && curve[origin] ≈ 1 ||
                error("Express each multiplier relative to its value at the joint mean")
        end
    end
    return (; x, curves)
end

function write_summary(io, rows, mock)
    println(io, "mock,scenario,formula,planned,network_failed,formula_failed,measure,pairs,",
            "network_median,formula_median,difference_p025,difference_median,difference_p975")
    for row in rows, measure in (:effect, :outbreaks)
        fields = (mock, row.scenario, row.model, row.planned, row.network_failed,
                  row.formula_failed, measure, values(row[measure])...)
        println(io, join((ismissing(x) ? "" : x for x in fields), ','))
    end
end

# Invented summaries for exercising the display. No fitting or surveillance
# simulation takes place. Write them in the same format the renderer reads.
function mock_inputs(dir)
    mkpath(dir)
    replicates = Dict(string(s) => 20 for s in TRANSMISSION_SCENARIOS)
    example = simulation_replicate(:warm_humid_peak, :evaluation, 1).simulation_id
    open(joinpath(dir, "plan.toml"), "w") do io
        TOML.print(io, Dict("mock" => true, "example_id" => example, "replicates" => replicates);
                   sorted=true)
    end
    open(joinpath(dir, "errors.csv"), "w") do io
        println(io, join(ERROR_COLUMNS, ','))
        for (k, s) in enumerate(TRANSMISSION_SCENARIOS), i in 1:20
            id = simulation_replicate(s, :evaluation, i).simulation_id
            for (j, model) in enumerate(MODELS)
                i == 20 && s == :calendar && j == 5 && continue
                if (i == 3 && j == 1 && iseven(k)) || (i == 6 && j == 2 && isodd(k)) ||
                   (i == 9 && j == 3 && s == :warm_humid_peak)
                    println(io, "$id,$model,failed,,")
                    continue
                end
                # Vary which model has the smaller error. The two measures
                # need not rank the same pair of models in the same order.
                bias = j == 1 ? 0.0 : 0.028cos(k + 0.7j) + 0.008sin(k*j)
                effect = 0.065 + 0.009sin(i) + bias + 0.011sin(1.7i*j + k)
                misses = round(Int, 33 + 8cos(i) + 9sin(k + j) + 6sin(i*j + k))
                count = i == 12 && s == :warm_humid_peak ? "" : string(misses / 228)
                println(io, "$id,$model,ok,$effect,$count")
            end
        end
    end
    open(joinpath(dir, "multipliers.csv"), "w") do io
        println(io, join(CURVE_COLUMNS, ','))
        x = collect(-2:0.05:2)
        truth = simulation_climate_effect(:warm_humid_peak, [x'; x'])
        centre = only(simulation_climate_effect(:warm_humid_peak, zeros(2, 1)))
        for (z, t) in zip(x, truth .- centre)
            estimates = (0.93t + 0.015sin(4z), 0.082z, 0.086z - 0.012z^2,
                         0.064z - 0.018z^2, 0.073z - 0.023z^2)
            println(io, join((example, z, exp(t), exp.(estimates)...), ','))
        end
    end
end

include("m12_figure_four_svg.jl")

function render(source, output)
    (ispath(output) || islink(output)) && error("Choose a new output directory")
    if source == "--mock"
        source = joinpath(output, "inputs")
        mock_inputs(source)
    end
    settings = TOML.parsefile(joinpath(source, "plan.toml"))
    mock = settings["mock"]::Bool
    plan = evaluation_plan(settings["replicates"])
    errors = read_errors(joinpath(source, "errors.csv"), plan)
    example = settings["example_id"]
    get(plan, example, nothing) == :warm_humid_peak || error("Expected a warm, humid example")
    curves = read_curves(joinpath(source, "multipliers.csv"), example)
    for (model, values) in zip(MODELS, curves.curves[2:end])
        if ismissing(get(errors, (example, model), NO_FIT).effect) && any(!ismissing, values)
            error("Cannot draw an estimate for a failed $model fit")
        end
    end
    rows = summarise(plan, errors)
    mkpath(output)
    open(io -> write_summary(io, rows, mock), joinpath(output, "paired-errors.csv"), "w")
    open(io -> write_svg(io, rows, curves, mock), joinpath(output, "figure-four.svg"), "w")
    return rows
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("Usage: m12_figure_four.jl --mock|INPUT_DIR NEW_OUTPUT_DIR")
    FigureFour.render(ARGS...)
end
