#!/usr/bin/env julia

module M12SimulationStudyPlans

using RSVSeasonality: TRANSMISSION_SCENARIOS, simulation_replicate
using TOML

const GRID = [0, 1, 10, 100]
const STARTS = 8
const ITERATIONS = 500
const DETECTION = (:free, :monotonic)
const LOCAL_RESPONSES = (:free, :varying)
const FORMULAS = (:linear, :linear_product, :quadratic, :quadratic_product)
const FORMULA_RECOVERY = (:free, FORMULAS...)
const NETWORKS = (:free, :monotonic, :varying)

comparison_models(comparisons) = Tuple(unique(Iterators.flatten(comparisons)))

configuration(name, comparisons; rainfall=false, change=false, units=4) =
    (; name, comparisons, models=comparison_models(comparisons), rainfall, change, units)

# The four-unit baseline-change fits also supply the local-response cutoff
# for that sensitivity. The eight-unit checks compare shared responses.
function study_configurations(eight_units)
    configs = [configuration("shared", (DETECTION, LOCAL_RESPONSES)),
               configuration("rainfall", (DETECTION,); rainfall=true),
               configuration("japan_baseline_change", (DETECTION, LOCAL_RESPONSES); change=true)]
    if eight_units
        append!(configs, [configuration(config.name * "_8", (DETECTION,);
                                        config.rainfall, config.change, units=8) for config in configs])
    end
    return configs
end

function dataset(root, role, scenario, index; reporting=:constant)
    history = simulation_replicate(scenario, role, index)
    return (; scenario, index, reporting, panel=joinpath(root, history.simulation_id))
end

function study_batches(root, eight_units)
    configs = study_configurations(eight_units)
    smoothing = [dataset(root, :smoothing, scenario, index)
                 for scenario in TRANSMISSION_SCENARIOS for index in 1:10]
    calibration = [dataset(root, :calibration, :monotonic, index) for index in 1:100]
    batches = [(name="smoothing", role=:smoothing, datasets=smoothing, configurations=configs)]
    for config in configs
        name = "calibration-" * replace(config.name, '_' => '-')
        push!(batches, (; name, role=:calibration, datasets=calibration, configurations=[config]))
    end

    # A batch fitter plan applies every listed model to every listed dataset.
    # Group draws by the models needed, reusing the shared network wherever
    # the detection, recovery and local-response comparisons overlap.
    monotonic_draws(reporting) = [dataset(root, :evaluation, :monotonic, index; reporting) for index in 1:100]
    other_constant = [dataset(root, :evaluation, scenario, index)
                      for scenario in TRANSMISSION_SCENARIOS if scenario !== :monotonic
                      for index in 1:(scenario === :moderate_nonmonotonic ? 100 : 20)]
    for (label, draws, comparisons) in (
        ("monotonic", monotonic_draws(:constant), (DETECTION, LOCAL_RESPONSES, FORMULA_RECOVERY)),
        ("other-constant", other_constant, (DETECTION, FORMULA_RECOVERY)),
        ("seasonal-reporting", monotonic_draws(:seasonal_reporting), (DETECTION,)),
        ("between-location-reporting", monotonic_draws(:between_location_reporting), (LOCAL_RESPONSES,)),
    )
        push!(batches, (name="evaluation-" * label, role=:evaluation, datasets=draws,
                        configurations=[configuration("shared", comparisons)]))
    end
    return batches
end

network_models(config) = filter(in(NETWORKS), config.models)

function read_strengths(path)
    isnothing(path) && return Dict{String,Any}()
    strengths = TOML.parsefile(path)
    configs = Dict(config.name => config for config in study_configurations(true))
    for (name, table) in strengths
        haskey(configs, name) || throw(ArgumentError("unknown smoothing configuration: $name"))
        models = string.(network_models(configs[name]))
        table isa AbstractDict || throw(ArgumentError("expected a table of strengths for $name"))
        for (model, strength) in table
            model in models || throw(ArgumentError("unexpected smoothing model $name.$model"))
            strength isa Real && !(strength isa Bool) && strength in GRID ||
                throw(ArgumentError("expected one of $GRID for $name.$model"))
        end
    end
    return strengths
end

function selected_strength(strengths, config, model)
    table = get(strengths, config.name, nothing)
    return isnothing(table) ? nothing : get(table, string(model), nothing)
end

function ready_configurations(batch, strengths)
    batch.role === :smoothing && return batch.configurations
    ready = NamedTuple[]
    for config in batch.configurations
        selected(model) = model ∉ NETWORKS || !isnothing(selected_strength(strengths, config, model))
        comparisons = filter(comparison -> all(selected, comparison), config.comparisons)
        isempty(comparisons) || push!(ready, merge(config, (; models=comparison_models(comparisons))))
    end
    return ready
end

function configuration_table(config, role, strengths)
    smoothing = Dict(string(model) => (role === :smoothing ? GRID : selected_strength(strengths, config, model))
                     for model in network_models(config))
    return Dict("name" => config.name, "models" => string.(collect(config.models)),
                "rainfall" => config.rainfall, "japan_baseline_change" => config.change,
                "units" => config.units, "starts" => STARTS, "iterations" => ITERATIONS,
                "smoothing" => smoothing)
end

function plan_text(batch, strengths)
    plan = Dict("role" => string(batch.role),
                "dataset" => [Dict("scenario" => string(draw.scenario), "index" => draw.index,
                                   "reporting" => string(draw.reporting), "panel" => draw.panel)
                              for draw in batch.datasets],
                "configuration" => [configuration_table(config, batch.role, strengths)
                                    for config in batch.configurations])
    return sprint(io -> TOML.print(io, plan; sorted=true))
end

function workload_csv(io, batches)
    println(io, "plan,role,configuration,model,datasets,strengths,directions,fits,starts_per_fit,starts")
    for batch in batches, config in batch.configurations, model in config.models
        datasets = length(batch.datasets)
        strengths = batch.role === :smoothing ? length(GRID) : 1
        directions = model === :monotonic ? 2 : 1
        fits = datasets * strengths * directions
        starts = STARTS + (model === :varying)
        println(io, join((batch.name, batch.role, config.name, model, datasets, strengths,
                          directions, fits, starts, fits * starts), ','))
    end
end

function check_plan_file(path, contents)
    ispath(path) && (!isfile(path) || read(path, String) != contents) &&
        throw(ArgumentError("plan changed at $path. Choose a fresh plan directory"))
end

function write_study_plans(root, output; strengths_path=nothing, eight_units=false)
    strengths = read_strengths(strengths_path)
    batches = study_batches(abspath(root), eight_units)
    plans = map(batches) do batch
        configurations = ready_configurations(batch, strengths)
        contents = isempty(configurations) ? nothing : plan_text(merge(batch, (; configurations)), strengths)
        missing_strengths = batch.role === :smoothing ? String[] :
            ["$(config.name).$model" for config in batch.configurations for model in network_models(config)
             if isnothing(selected_strength(strengths, config, model))]
        return (; filename=batch.name * ".toml", contents, missing_strengths)
    end
    # Check deferred plans too, before adding any files to an existing directory.
    workload_path = joinpath(output, "workload.csv")
    workload = sprint(io -> workload_csv(io, batches))
    check_plan_file(workload_path, workload)
    for plan in plans
        check_plan_file(joinpath(output, plan.filename), plan.contents)
    end

    mkpath(output)
    isfile(workload_path) || write(workload_path, workload)
    for plan in plans
        path = joinpath(output, plan.filename)
        if !isnothing(plan.contents)
            isfile(path) || write(path, plan.contents)
            println(plan.filename)
        end
        if !isempty(plan.missing_strengths)
            println("Planned fits in ", plan.filename, " await smoothing selection for ",
                    join(plan.missing_strengths, ", "))
        end
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    arguments = copy(ARGS)
    eight_units = !isempty(arguments) && last(arguments) == "--eight-units"
    eight_units && pop!(arguments)
    length(arguments) in (2, 3) && all(arg -> !startswith(arg, "--"), arguments) ||
        error("Usage: m12_simulation_study_plans.jl PANELS OUTPUT [STRENGTHS.toml] [--eight-units]")
    root, output = arguments
    strengths_path = length(arguments) == 3 ? arguments[3] : nothing
    M12SimulationStudyPlans.write_study_plans(root, output; strengths_path, eight_units)
end
