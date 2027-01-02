#!/usr/bin/env julia
# Fit original surveillance weeks. Main fits wait for Methods approval.
module M13OriginalRegionalFits

using Dates, TOML
include("m12_simulation_study_plans.jl")
include("m13_paired_regional_refits.jl")
const Plans = M12SimulationStudyPlans
const R = M13PairedRegionalRefits

using .M13PairedRegionalRefits: training_response, fit_expected_reports,
    training_location_shape, exact_training_mass
include("m13_figure_five_fits.jl")

function original_panel(bundle, rainfall)
    excluded = Dict{String,String}()
    locations = R.available_locations(bundle; rainfall)
    for site in bundle.locations
        if site.coverage.status != "available"
            excluded[site.id] = site.coverage.reason
        elseif rainfall && site.coverage.rainfall_missing_days > 0
            excluded[site.id] = "incomplete_rainfall"
        end
    end
    filter!(locations) do site
        eligible = any(!ismissing, values(R.geographic_observations(site)))
        eligible || (excluded[site.id] = "no_eligible_weeks")
        return eligible
    end
    rows = isempty(locations) ? NamedTuple[] : R.m10_inputs(locations; rainfall).panel
    return (; rows, excluded)
end

function fit_original_configuration(bundle_dir, bundle, panel, config, strengths_path,
                                    strengths, directory, fit_problem)
    (; rows, excluded) = panel
    smoothing = get(strengths, config.name, Dict{String,Real}())
    settings = R.regional_settings(config.name, smoothing; config.units, config.rainfall, config.change)
    settings["models"] = string.(collect(config.models))
    run = R.paired_regional_run_record(bundle_dir, bundle.data_kind, rows, settings,
                                       strengths_path, now(UTC); script=@__FILE__)
    run["excluded_locations"] = excluded
    run["original_weeks"] = true
    mkdir(directory)
    path = joinpath(directory, "run.toml")
    R.write_refit_record(path, run)

    # Leave the panel unweighted for the original likelihood and its consumers.
    # Draw zero records unit multiplicities and never enters the bootstrap.
    original = R.fit_regional_models(fit_problem, rows, settings; config.models)
    original["draw"] = 0
    original["week_weights"] = Dict(row.id => ones(Int, length(row.weeks)) for row in rows)
    original["zero_weight_locations"] = String[]
    endpoint_path = joinpath(directory, "original.toml")
    R.write_refit_record(endpoint_path, original)
    run["original_sha256"] = R.digest(endpoint_path)
    run["status"] = original["status"]
    run["finished_at_utc"] = now(UTC)
    R.write_refit_record(path, run)
    @info "Finished original regional fits" configuration=config.name status=original["status"]
end

"""
    run_original_fits(bundle_dir, strengths_path, output; configuration=nothing)

Use the simulation planner's model sets and pooled strengths, including the
eight-unit sensitivities. A missing strength skips only its own model and
any local fit that needs the corresponding shared solution.
"""
function run_original_fits(bundle_dir, strengths_path, output; configuration=nothing,
                           fit_problem=R.m10_fit)
    configs = Plans.study_configurations(true)
    if !isnothing(configuration)
        filter!(c -> c.name == configuration, configs)
        isempty(configs) && throw(ArgumentError("unknown configuration: $configuration"))
    end
    strengths = Plans.read_strengths(strengths_path)
    bundle = R.read_m9_bundle(bundle_dir)
    bundle.data_kind in ("synthetic", "empirical") || throw(ArgumentError("unknown bundle data kind"))
    any(c -> ispath(joinpath(output, c.name)), configs) &&
        throw(ArgumentError("choose a fresh output directory for each configuration"))
    mkpath(output)
    panels = Dict{Bool,NamedTuple}()
    for config in configs
        panel = get!(panels, config.rainfall) do
            original_panel(bundle, config.rainfall)
        end
        fit_original_configuration(bundle_dir, bundle, panel, config, strengths_path,
                                   strengths, joinpath(output, config.name), fit_problem)
    end
    return nothing
end

# Restore the selected endpoints for the weekly likelihood and local-response
# adapters. The unpenalised log likelihood is distinct from the selection score.
function selected_fit(rows, run, original, model)
    endpoint = R.recover_paired_regional_endpoint(rows, run, original, model)
    ismissing(endpoint) && return missing
    diagnostics = original["fits"][string(model)][string(endpoint.direction)]
    result = (; endpoint.fit, endpoint.reference, endpoint.waning, diagnostics,
              loglikelihood=diagnostics["weighted_log_likelihood"])
    return (; endpoint.problem, result, endpoint.direction)
end

function load_original_fits(bundle_dir, directory)
    run = TOML.parsefile(joinpath(directory, "run.toml"))
    path = joinpath(directory, "original.toml")
    get(run, "original_weeks", false) && haskey(run, "finished_at_utc") &&
        R.digest(path) == run["original_sha256"] ||
        throw(ArgumentError("expected a completed original-week fit and its endpoints"))
    for name in R.BUNDLE_INPUTS
        R.digest(joinpath(bundle_dir, name)) == run["inputs_sha256"][name] ||
            throw(ArgumentError("original fitting bundle differs at $name"))
    end
    original = TOML.parsefile(path)
    bundle = R.read_m9_bundle(bundle_dir)
    rows = original_panel(bundle, run["settings"]["rainfall"]).rows
    selected(model) = selected_fit(rows, run, original, model)
    return (; run, original, rows, free=selected(:free), varying=selected(:varying),
            monotonic=selected(:monotonic))
end

"""Supply the weekly log masses and unconstrained climate curve for Figure 5."""
function figure_five_pair(fits)
    masses(fit) = ismissing(fit) ? missing : figure_five_weekly_masses(fit.problem, fit.result)
    climate = if ismissing(fits.free)
        missing
    else
        (; problem, result) = fits.free
        surface = R.m10_surface(problem, result)
        (; surface=x -> surface(nothing, x), result.reference.scale)
    end
    return (; unconstrained=masses(fits.free), monotonic=masses(fits.monotonic), climate)
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (3, 4) ||
        error("Usage: m13_original_regional_fits.jl M9_BUNDLE STRENGTHS.toml OUTPUT [CONFIGURATION]")
    M13OriginalRegionalFits.R.BLAS.set_num_threads(1)
    M13OriginalRegionalFits.run_original_fits(ARGS[1:3]...;
        configuration=length(ARGS) == 4 ? ARGS[4] : nothing)
end
