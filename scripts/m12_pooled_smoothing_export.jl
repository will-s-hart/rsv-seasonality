#!/usr/bin/env julia

module M12PooledSmoothingExport

using Dates: Date
using TOML

include("m12_simulation_batch.jl")
include("m12_pooled_smoothing.jl")
using .M12SimulationBatch: read_batch_plan, job_path, atomic_write, write_toml
using .M12SimulationBatch.M9FittingInputs.M9BundleFormat: read_table
using .M12PooledSmoothing: STUDY_SMOOTHING_GRID, pooled_smoothing, smoothing_simulation_ids, finite_score

const ELIGIBILITY_COLUMNS = ["configuration", "location_id", "week_start"]
const TUNING_COLUMNS = ["location_id", "week_start", "log_score"]

week_key(row) = (row["location_id"], tryparse(Date, row["week_start"]))

function read_eligible_weeks(path, configurations)
    weeks = Dict(config.name => Tuple{String,Date}[] for config in configurations)
    for row in read_table(path, ELIGIBILITY_COLUMNS)
        configuration = row["configuration"]
        haskey(weeks, configuration) || error("$path: unknown configuration $configuration")
        key = week_key(row)
        isnothing(last(key)) && error("$path: invalid eligible week date $(row["week_start"])")
        push!(weeks[configuration], key)
    end
    return weeks
end

function checkpoint_candidate(path, direction)
    status_path = joinpath(path, "status.toml")
    isfile(status_path) || return nothing
    status = TOML.parsefile(status_path)
    objective = get(status, "objective", missing)
    converged = get(status, "status", "") == "ok" && finite_score(objective)
    # The checkpoint stores a loss. The pool maximises penalised likelihood.
    score = converged ? -float(objective) : missing
    result = (; fit=(; score), diagnostics=Dict("converged" => converged))
    return (; direction, path, result)
end

function tuning_scores(_, candidate)
    path = joinpath(candidate.path, "tuning.csv")
    isfile(path) || return missing
    return [week_key(row) => tryparse(Float64, row["log_score"])
            for row in read_table(path, TUNING_COLUMNS)]
end

function pool_model(batch, datasets, config, model, weeks, replicates_per_scenario)
    jobs = filter(job -> job.model === model, config.jobs)
    grid = unique(job.strength for job in jobs)
    issetequal(grid, STUDY_SMOOTHING_GRID) ||
        error("$(config.name).$model requires smoothing strengths $(join(STUDY_SMOOTHING_GRID, ", "))")
    trials = NamedTuple[]
    for dataset in datasets, smoothing in grid
        candidates = [checkpoint_candidate(job_path(batch, config, dataset, job), job.direction)
                      for job in jobs if job.strength == smoothing]
        filter!(!isnothing, candidates)
        isempty(candidates) && continue
        push!(trials, (; configuration=config.name, model, dataset.simulation_id, smoothing, candidates))
    end
    results = pooled_smoothing(tuning_scores, trials, weeks, (config.name,);
                               grid, models=(model,), replicates_per_scenario)
    return results[config.name, model]
end

function pool_batch(plan_path, batch, eligible_path; replicates_per_scenario=10)
    plan = read_batch_plan(plan_path)
    plan.role === :smoothing || error("Expected a smoothing batch plan")
    identity = TOML.parsefile(joinpath(batch, "run.toml"))["identity"]
    identity["schema_version"] == 1 && identity["data_kind"] == "synthetic" &&
        identity["plan_sha256"] == plan.plan_hash || error("Saved batch does not match the smoothing plan")
    expected = Set(smoothing_simulation_ids(replicates_per_scenario))
    all(dataset -> dataset.simulation_id in expected, plan.datasets) ||
        error("Batch contains a dataset outside the planned smoothing simulations")
    weeks = read_eligible_weeks(eligible_path, plan.configurations)
    return Dict((config.name, model) =>
                    pool_model(batch, plan.datasets, config, model, weeks[config.name], replicates_per_scenario)
                for config in plan.configurations for model in config.models)
end

function write_strengths(plan_path, batch, eligible_path, output; replicates_per_scenario=10)
    results = pool_batch(plan_path, batch, eligible_path; replicates_per_scenario)
    strengths = Dict{String,Dict{String,Real}}()
    for (configuration, model) in sort!(collect(keys(results)))
        smoothing = results[configuration, model].smoothing
        if ismissing(smoothing)
            println("$configuration.$model remains unresolved")
        else
            get!(Dict{String,Real}, strengths, configuration)[string(model)] = smoothing
            println("$configuration.$model = $smoothing")
        end
    end
    output = abspath(output)
    mkpath(dirname(output))
    atomic_write(io -> write_toml(io, strengths), output)
    return results
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 ||
        error("Usage: m12_pooled_smoothing_export.jl PLAN.toml BATCH_OUTPUT ELIGIBLE_WEEKS.csv STRENGTHS.toml")
    M12PooledSmoothingExport.write_strengths(ARGS...)
end
