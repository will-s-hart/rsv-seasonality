#!/usr/bin/env julia
# Run with --project=environments/pilot-profile. Observed-case fits wait for
# Methods approval. The M9 bundle contains only the training period.
module M13RegionalProfiles

include("m13_paired_regional_refits.jl")
using Dates, SHA, TOML, LinearAlgebra
using .M13PairedRegionalRefits: ForwardDiff,
    ROOT, BUNDLE_INPUTS, CLIMATE_GUARD, TRAINING_GRADIENT_TOLERANCE, BOUND_POSITION_TOLERANCE,
    LOCAL_LOWER, LOCAL_UPPER, LOCAL_BOUND_PARAMETERS, MODEL, DELAYS, HISTORY_DAYS,
    IMPORTATION_FRACTION, M10_REPRODUCTION_NUMBER_FLOOR, JAPAN_SHAPE_BOUNDS, KAPPA_BOUNDS,
    IMMUNITY_PRIOR_MEDIAN_DAYS, IMMUNITY_PRIOR_LOG_SD, JapanObservation, mean_delay, bounded,
    immunity_penalty, LocationObjective, ClimateNetwork, LocationNetwork,
    training_scores, training_bound_diagnostic, training_local_lower_bounds,
    m10_inputs, m10_problem, m10_starts, m10_fit, csv, digest, read_m9_bundle, available_locations,
    paired_local_start, refit_settings, refit_starts!, refit_start_record, numerical_refit_error

include("immunity_profile_grid.jl")
include("nuisance_profile_coordinates.jl")

const PROFILE_MODELS = (:free, :varying)
const REQUIRED_IMMUNITY_DAYS = (200, 300, 400)
const NUISANCE_PARAMETERS = ("opening_fraction" => "opening_susceptible_fraction",
                             "log_reporting_scale" => "reporting_coefficient")

function profile_grids(config, panel)
    days = get(config, "immunity_days", collect(REQUIRED_IMMUNITY_DAYS))
    days isa AbstractVector && allunique(days) &&
        all(d -> d isa Real && !(d isa Bool) && isfinite(d) && d > 0 && -expm1(-inv(d)) < 1, days) &&
        all(in(days), REQUIRED_IMMUNITY_DAYS) ||
        throw(ArgumentError("immunity_days must include 200, 300 and 400 and contain distinct positive durations with daily waning below one"))
    tables = get(config, "locations", nothing)
    tables isa AbstractDict && !isempty(tables) ||
        throw(ArgumentError("provide a [locations.LOCATION_ID] table with nuisance grids for each target"))
    indices = Dict(row.id => i for (i, row) in enumerate(panel))
    grids = NamedTuple[]
    for (id, table) in sort!(collect(tables); by=first)
        target = get(indices, id, nothing)
        isnothing(target) && throw(ArgumentError("profile location $id is absent from the fitting panel"))
        table isa AbstractDict && !isempty(table) && all(in(last.(NUISANCE_PARAMETERS)), keys(table)) ||
            throw(ArgumentError("provide opening_susceptible_fraction or reporting_coefficient grids for $id"))
        for (parameter, label) in NUISANCE_PARAMETERS
            haskey(table, label) || continue
            grid = table[label]
            grid isa AbstractVector && !isempty(grid) && allunique(grid) ||
                throw(ArgumentError("provide distinct $label values for $id"))
            for value in grid
                # Eager validation without evaluating the decoder.
                nuisance_profile_coordinates(identity, 0, target, parameter, value; restrict_history=true)
            end
            push!(grids, (; target, parameter, label, values=sort(grid)))
        end
    end
    return (; days, grids)
end

function regional_nuisance_problem(f, target, parameter, value)
    coordinates = nuisance_profile_coordinates(f.decode, f.nweights, target, parameter, value;
                                               restrict_history=true)
    k = coordinates.coordinate
    # The pin couples only two coordinates of the same location. Preserve
    # its derivative slots and the regional curvature/refinement machinery.
    active = [[j - (j > k) for j in indices if j != k] for indices in f.active]
    constrained = LocationObjective(f.panel, coordinates.pin, f.offset, f.settings,
                                    f.estimate_immunity, f.nweights, coordinates.drop(f.slots), active)
    return constrained, coordinates
end

function raw_profile_bounds(problem, fit)
    limit = (1 - 2BOUND_POSITION_TOLERANCE) * CLIMATE_GUARD
    near = findall(w -> abs(w) >= limit, fit.weights)
    isempty(near) && return Dict{String,Any}[]
    # The fit ranks the penalised objective. The raw-bound check follows
    # the unpenalised likelihood derivative in the proposed Methods.
    likelihood(w) = sum(training_scores(problem.panel, (; fit..., weights=w),
                                       problem.offset, problem.settings.waning))
    slope = ForwardDiff.gradient(likelihood, fit.weights)
    return [training_bound_diagnostic("raw_climate_coefficient_$i", fit.weights[i],
                                       -CLIMATE_GUARD, CLIMATE_GUARD, slope[i]) for i in near]
end

function fit_profile_point(fit_problem, problem, initial, settings, records;
                           coordinates=nothing, target=nothing, parameter=nothing, fixed_days=nothing)
    search(f, decode, starts, iterations) = refit_starts!(records, f, decode, starts, iterations)
    result = fit_problem(problem; initial, iterations=settings["initial_iterations"], search_starts=search)
    isempty(records) && append!(records, refit_start_record.(result.runs))
    (; fit, loglikelihood) = result
    diagnostics = result.diagnostics
    diagnostics["starts"] = records
    diagnostics["attempted_starts"] = length(initial)
    diagnostics["coordinates"] = fit.z
    bounds = diagnostics["bound_diagnostics"]
    if !isnothing(coordinates)
        bounds = adjust_profile_bounds!(bounds, problem.panel, fit, target, parameter;
                                        coordinates.history_bounds)
    end
    inside_guard = maximum(abs, fit.weights) <= CLIMATE_GUARD
    finite = isfinite(fit.score) && isfinite(loglikelihood) && all(isfinite, fit.z) &&
        all(s -> all(isfinite, s.effect) && all(isfinite, s.expected), result.predictions)
    if finite && inside_guard
        append!(bounds, raw_profile_bounds(problem, fit))
    end
    diagnostics["bound_diagnostics"] = bounds
    status = if !finite
        "nonfinite_fit"
    elseif !inside_guard
        "climate_coefficient_guard"
    elseif !(fit.gradient_maximum <= TRAINING_GRADIENT_TOLERANCE) ||
           any(d -> !isfinite(d["log_likelihood_derivative"]) || d["status"] == "saturated_transform", bounds)
        "fit_checks_failed"
    else
        "ok"
    end
    qualified = status == "ok"
    diagnostics["converged"] = qualified
    # The fixed-duration optimiser omits this constant. Include it once
    # when reporting the same objective as in the estimated-duration fit.
    prior = isnothing(fixed_days) ? immunity_penalty(fit.log_immunity_days) : immunity_penalty(log(fixed_days))
    penalised = isnothing(fixed_days) ? fit.score : fit.score - prior
    diagnostics["optimiser_objective"] = pop!(diagnostics, "objective", -fit.score)
    diagnostics["penalised_log_likelihood"] = penalised
    diagnostics["unpenalised_log_likelihood"] = loglikelihood
    diagnostics["immunity_penalty"] = prior
    return (; qualified, status, result, diagnostics, loglikelihood, penalised, prior)
end

function profile_network_point(fit_problem, rows, settings, model;
                               fixed_days=nothing, target=nothing, parameter=nothing, value=nothing,
                               warm=nothing, shared=nothing)
    base = ClimateNetwork(settings["units"])
    net = model === :varying ? LocationNetwork(base) : base
    problem = m10_problem(rows, net; smoothing=settings["smoothing"][string(model)],
                          ridge=settings["coefficient_penalty"],
                          shrinkage=settings["location_input_penalty"], immunity_days=fixed_days)
    records = Dict{String,Any}[]
    attempted = 0
    try
        initial = m10_starts(problem; starts=settings["starts"], seed=settings["optimiser_seed"])
        isnothing(warm) || push!(initial, warm)
        isnothing(shared) || push!(initial, paired_local_start(problem, shared))
        coordinates = nothing
        if !isnothing(target)
            problem, coordinates = regional_nuisance_problem(problem, target, parameter, value)
            initial = coordinates.drop.(initial)
        end
        attempted = length(initial)
        return fit_profile_point(fit_problem, problem, initial, settings, records;
                                 coordinates, target, parameter, fixed_days)
    catch err
        numerical = numerical_refit_error(err)
        isnothing(numerical) && rethrow()
        diagnostics = Dict("starts" => records, "error" => sprint(showerror, numerical),
                           "attempted_starts" => attempted, "converged" => false)
        return (; qualified=false, status="numerical_fit_failure", result=nothing, diagnostics,
                loglikelihood=missing, penalised=missing, prior=missing)
    end
end

profile_warm(point) = point.qualified ? point.result.fit.z : nothing

function regional_profile_points(visit, rows, grids, settings; fit_problem=m10_fit)
    models = PROFILE_MODELS
    function both(; fixed_days=nothing, target=nothing, parameter=nothing, value=nothing,
                  label="unconstrained", warm=(free=nothing, varying=nothing))
        points = Dict{Symbol,NamedTuple}()
        for model in models
            shared = model === :varying ? profile_warm(points[:free]) : nothing
            if !isnothing(shared) && !isnothing(target)
                # The shared start is pinned already. Restore its unused slot
                # before mapping to the local-input network, which pins it again.
                n = length(points[:free].result.fit.weights)
                coordinates = nuisance_profile_coordinates(identity, n, target, parameter, value;
                                                           restrict_history=true)
                shared = coordinates.restore(shared)
            end
            point = profile_network_point(fit_problem, rows, settings, model;
                fixed_days, target, parameter, value, warm=warm[model], shared)
            points[model] = point
            visit(model, label, isnothing(target) ? "" : rows[target].id, value, point)
        end
        return points
    end
    reference = both()
    warm_free = NamedTuple{models}(profile_warm(reference[m]) for m in models)
    warm_fixed = map(z -> isnothing(z) ? nothing : z[1:end-1], warm_free)
    previous = map(_ -> NamedTuple[], warm_fixed)
    for duration in ordered_immunity_durations(grids.days)
        warm = map(previous, warm_fixed) do fits, fallback
            nearest = nearest_immunity_fit(fits, duration)
            isnothing(nearest) ? fallback : nearest.z
        end
        points = both(; fixed_days=duration, value=duration, label="immunity_days", warm)
        for model in models
            z = profile_warm(points[model])
            isnothing(z) || push!(previous[model], (; duration, z))
        end
    end
    for grid in grids.grids, value in grid.values
        both(; grid.target, grid.parameter, grid.label, value, warm=warm_free)
    end
    return nothing
end

profile_field(x) = isnothing(x) || ismissing(x) || (x isa AbstractFloat && !isfinite(x)) ? "" : x

function write_regional_profile_tables(output, panel, grids, settings; fit_problem)
    diagnostics = Dict{String,Any}[]
    reference = Dict{Symbol,NamedTuple}()
    open(joinpath(output, "profiles.csv"), "w") do profile
        open(joinpath(output, "climate.csv"), "w") do effects
            open(joinpath(output, "weekly.csv"), "w") do weekly
                write_regional_profile_tables(profile, effects, weekly, diagnostics,
                                              reference, panel, grids, settings; fit_problem)
            end
        end
    end
    return diagnostics
end

function write_regional_profile_tables(profile, effects, weekly, diagnostics, reference,
                                       panel, grids, settings; fit_problem)
    key_header = ("model", "parameter", "profile_location_id", "fixed_value")
    csv(profile, key_header..., "status", "log_likelihood", "penalised_log_likelihood",
        "immunity_penalty", "log_likelihood_change_from_free", "penalised_change_from_free")
    csv(effects, key_header..., "location_id", "date", "status", "centred_log_climate_effect",
        "log_climate_effect_change_from_free")
    csv(weekly, key_header..., "location_id", "week_start", "status", "observed", "fitted_mean")
    regional_profile_points(panel, grids, settings; fit_problem) do model, parameter, target, value, point
        parameter == "unconstrained" && (reference[model] = point)
        base = reference[model]
        compare = point.qualified && base.qualified
        keys = (model, parameter, target, profile_field(value))
        csv(profile, keys..., point.status, profile_field(point.loglikelihood), profile_field(point.penalised),
            profile_field(point.prior), compare ? point.loglikelihood - base.loglikelihood : "",
            compare ? point.penalised - base.penalised : "")
        push!(diagnostics, merge(point.diagnostics, Dict(
             "model" => string(model), "parameter" => parameter, "profile_location_id" => target,
             "fixed_value" => profile_field(value), "status" => point.status)))
        for (i, row) in enumerate(panel)
            for d in row.climate.reference_days
                effect = point.qualified ? point.result.predictions[i].effect[d] : ""
                change = compare ? effect - base.result.predictions[i].effect[d] : ""
                csv(effects, keys..., row.id, row.days[d], point.status, effect, change)
            end
            for (j, week) in enumerate(row.weeks)
                obs = row.observations[j]
                observed = obs isa JapanObservation ? obs.cases : obs.positives
                fitted = point.qualified ? point.result.predictions[i].expected[j] : ""
                csv(weekly, keys..., row.id, row.days[first(week)], point.status, observed, fitted)
            end
        end
    end
    return nothing
end

"""
    run_regional_profiles(bundle_dir, strengths_path, grid_path, output)

Profile the shared and location-varying neural responses on complete, unweighted
2013–2017 native weeks. Supply the pooled smoothing settings and a TOML file
with optional `immunity_days` (defaults to 200, 300 and 400, which must be present
in a custom grid) and a `[locations.LOCATION_ID]` table per nuisance target.
Each table supplies `opening_susceptible_fraction` (total S/N at opening) and/or
`reporting_coefficient` (on the coefficient scale) arrays. Fix one value at one
location at a time. Each point refits all other parameters on the full panel.

Scores are evaluated at the endpoint selected by the penalised fit. Compare
them with the unconstrained fit of the same network when both qualify.
The climate effects use the same observed location-days and reference-weather
weights throughout. The run record retains coordinates and diagnostics.
"""
function run_regional_profiles(bundle_dir, strengths_path, grid_path, output; fit_problem=m10_fit)
    started = now(UTC)
    output = abspath(output)
    ispath(output) && throw(ArgumentError("choose a fresh regional profile output directory"))
    settings = refit_settings(strengths_path; models=PROFILE_MODELS)
    for key in ("draws", "block_weeks", "block_seed", "immunity_estimated")
        delete!(settings, key)
    end
    bundle = read_m9_bundle(bundle_dir)
    bundle.data_kind in ("empirical", "synthetic") || throw(ArgumentError("unknown bundle data kind"))
    locations = available_locations(bundle)
    isempty(locations) && throw(ArgumentError("the fitting bundle has no available locations"))
    panel = m10_inputs(locations).panel
    grids = profile_grids(TOML.parsefile(grid_path), panel)
    input_digests = Dict(name => bytes2hex(open(SHA.sha256, joinpath(bundle_dir, name))) for name in BUNDLE_INPUTS)
    input_digests["smoothing_strengths"] = digest(strengths_path)
    input_digests["profile_grids"] = digest(grid_path)
    record = Dict{String,Any}(
        "schema_version" => 1, "data_kind" => bundle.data_kind, "synthetic" => bundle.data_kind == "synthetic",
        "started_at_utc" => started, "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "blas_threads" => BLAS.get_num_threads(), "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "inputs_sha256" => input_digests, "settings" => settings, "locations" => getproperty.(panel, :id),
        "training_bounds" => [Date(2013, 1, 1), Date(2017, 12, 31)], "lag_days" => 0,
        "screen" => "complete native weeks with observed counts and positive exposure",
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "prehistory_days" => HISTORY_DAYS, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "immunity_prior_median_days" => IMMUNITY_PRIOR_MEDIAN_DAYS,
        "immunity_prior_log_sd" => IMMUNITY_PRIOR_LOG_SD,
        "local_lower_bounds" => training_local_lower_bounds(M10_REPRODUCTION_NUMBER_FLOOR),
        "local_upper_bounds" => LOCAL_UPPER, "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
        "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "climate_coefficient_guard" => CLIMATE_GUARD, "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
        "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
        "weather_scale" => [Dict("mean" => x.centre, "sd" => x.sd) for x in first(panel).scale])
    mktempdir(mkpath(dirname(output))) do scratch
        results = mkdir(joinpath(scratch, "regional-profiles"))
        record["fits"] = write_regional_profile_tables(results, panel, grids, settings; fit_problem)
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(results, "run.toml"), "w")
        mv(results, output)
    end
    return output
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 || error("Usage: m13_regional_profiles.jl BUNDLE STRENGTHS.toml GRIDS.toml NEW_OUTPUT")
    M13RegionalProfiles.BLAS.set_num_threads(1)
    M13RegionalProfiles.run_regional_profiles(ARGS...)
end
