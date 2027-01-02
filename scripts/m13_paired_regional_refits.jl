#!/usr/bin/env julia
# Run with the regional fitter's pinned pilot-profile environment.

module M13PairedRegionalRefits

include("m10_fit.jl")

const PAIRED_MODELS = (:free, :varying, :monotonic)
const MONOTONIC_DIRECTIONS = (:increasing, :decreasing)
const BLOCK_SEED = 2027010102
const BLOCK_WEEKS = 13
const DEFAULT_DRAWS = 100
const BUNDLE_INPUTS = ("manifest.toml", "locations.csv", "hhs_members.csv", "coverage.csv",
                       "weekly.csv", "weather_daily.csv", "demography_daily.csv",
                       "state_population_daily.csv")

function refit_settings(strengths_path; draws=DEFAULT_DRAWS, models=PAIRED_MODELS)
    draws isa Integer && !(draws isa Bool) && draws > 0 ||
        throw(ArgumentError("draws must be a positive integer"))
    configuration = get(TOML.parsefile(strengths_path), "shared", nothing)
    configuration isa AbstractDict || throw(ArgumentError("expected a [shared] table of smoothing strengths"))
    smoothing = Dict{String,Real}()
    for model in string.(models)
        strength = get(configuration, model, nothing)
        strength isa Real && !(strength isa Bool) && isfinite(strength) && strength >= 0 ||
            throw(ArgumentError("provide a resolved smoothing strength for shared.$model"))
        smoothing[model] = strength
    end
    return merge(regional_settings("shared", smoothing), Dict(
        "draws" => draws, "block_weeks" => BLOCK_WEEKS, "block_seed" => BLOCK_SEED))
end

function regional_settings(name, smoothing; units=4, rainfall=false, change=false)
    return Dict{String,Any}(
        "configuration" => name, "smoothing" => smoothing, "units" => units,
        "coefficient_penalty" => 0.1, "location_input_penalty" => 0.5,
        "rainfall" => rainfall, "japan_baseline_change" => change, "immunity_estimated" => true,
        "starts" => 8, "initial_iterations" => 500, "optimiser_seed" => SEED)
end

function regional_block_groups(rows)
    indices = Dict(row.id => i for (i, row) in enumerate(rows))
    !isempty(rows) && length(indices) == length(rows) ||
        throw(ArgumentError("supply distinct retained locations"))
    groups = [(
        name=string(fold.id), indices=[indices[id] for id in fold.targets if haskey(indices, id)],
    ) for fold in geographic_folds()]
    filter!(group -> !isempty(group.indices), groups)
    sum(group -> length(group.indices), groups; init=0) == length(rows) ||
        throw(ArgumentError("each retained location must belong to an adopted geographic group"))
    return groups
end

refit_week_starts(rows) = [[row.days[first(w)] for w in row.weeks] for row in rows]

function paired_regional_problem(rows, settings, model, direction)
    model in PAIRED_MODELS || throw(ArgumentError("unknown regional model: $model"))
    direction in (model === :monotonic ? MONOTONIC_DIRECTIONS : (:free,)) ||
        throw(ArgumentError("invalid direction $direction for $model"))
    base = ClimateNetwork(settings["units"]; direction, rainfall=settings["rainfall"])
    surface = model === :varying ? LocationNetwork(base) : base
    return m10_problem(rows, surface; smoothing=settings["smoothing"][string(model)],
        ridge=settings["coefficient_penalty"], shrinkage=settings["location_input_penalty"],
        change=settings["japan_baseline_change"])
end

# Preserve the shared network, local nuisance and observation parameters, and
# immunity in their optimiser coordinates. Insert zeros for the additional
# hidden-layer weights and the location inputs, before the nuisance parameters.
function paired_local_start(problem, shared)
    surface = first(problem.panel).features.surface
    common = climate_parameters(surface.network)
    # Any Japanese baseline steps already follow the network in the shared fit.
    added = climate_parameters(surface) - common + length(problem.panel)
    length(shared) + added == length(problem.slots) ||
        throw(DimensionMismatch("shared fit does not match the varying-response problem"))
    return vcat(view(shared, 1:common), zeros(eltype(shared), added),
                view(shared, common+1:length(shared)))
end

function numerical_refit_error(err)
    if err isa Union{DomainError,OverflowError,PosDefException,SingularException}
        return err
    elseif err isa ArgumentError
        # An extreme trial can deplete both pools before the demographic exits.
        return occursin(r"^net exits on day \d+ exceed the susceptible and recovered pools$", err.msg) ?
            err : nothing
    end
    exceptions = if err isa TaskFailedException
        [entry.exception for entry in current_exceptions(err.task)]
    elseif err isa CompositeException
        err.exceptions
    else
        return nothing
    end
    failures = numerical_refit_error.(exceptions)
    return isempty(failures) || any(isnothing, failures) ? nothing : first(failures)
end

function refit_start(f, start, decode, iterations)
    run = try
        optimize_start(f, start, decode, iterations)
    catch err
        failure = numerical_refit_error(err)
        isnothing(failure) && rethrow()
        return failure
    end
    isfinite(run.score) || return DomainError(-run.score, "nonfinite start objective")
    isfinite(run.gradient_maximum) || return DomainError(run.gradient_maximum, "nonfinite start gradient")
    all(isfinite, run.z) || return DomainError(nothing, "nonfinite start coordinates")
    return run
end

refit_start_record(err::Exception) = Dict("status" => "failed", "error" => sprint(showerror, err))
refit_start_record(run) = Dict("status" => "completed", "objective" => -run.score,
                              "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations)

function refit_starts!(records, f, decode, starts, iterations)
    # Join every start before recording results or propagating unexpected errors.
    tasks = @sync [Threads.@spawn refit_start(f, start, decode, iterations) for start in starts]
    outcomes = fetch.(tasks)
    append!(records, refit_start_record.(outcomes))
    completed = filter(r -> !(r isa Exception), outcomes)
    isempty(completed) && throw(first(outcomes))
    return completed
end

function refit_candidate(fit_problem, panel, settings, model, direction; shared=nothing)
    problem = paired_regional_problem(panel, settings, model, direction)
    record, _ = regional_candidate(fit_problem, problem; shared, starts=settings["starts"],
        seed=settings["optimiser_seed"], iterations=settings["initial_iterations"])
    return record
end

# Geographic tuning also needs the fitted response to predict the next year.
function regional_candidate(fit_problem, problem; starts, seed, iterations, shared=nothing)
    warm = shared !== nothing
    attempted_starts = 0
    start_records = Dict{String,Any}[]
    search_starts(f, decode, initial, iterations) = refit_starts!(start_records, f, decode, initial, iterations)
    result = try
        initial = m10_starts(problem; starts, seed)
        warm && pushfirst!(initial, paired_local_start(problem, shared))
        attempted_starts = length(initial)
        fit_problem(problem; starts=attempted_starts, seed,
                    iterations, initial, search_starts)
    catch err
        numerical_error = numerical_refit_error(err)
        isnothing(numerical_error) && rethrow()
        return Dict("status" => "unusable", "failure" => "numerical_fit_error",
                    "error" => sprint(showerror, numerical_error), "shared_warm_start" => warm,
                    "attempted_starts" => attempted_starts, "starts" => start_records), missing
    end
    isempty(start_records) && append!(start_records, refit_start_record.(result.runs))
    fit = result.fit
    failure = if !isfinite(fit.score) || !isfinite(result.loglikelihood) ||
                 !isfinite(result.reference.centre) || !all(isfinite, fit.z)
        "nonfinite_fit"
    elseif maximum(abs, fit.weights) > CLIMATE_GUARD
        "climate_coefficient_guard"
    elseif !result.diagnostics["converged"]
        "fit_checks_failed"
    else
        ""
    end
    record = merge(result.diagnostics, Dict{String,Any}(
        "status" => isempty(failure) ? "ok" : "unusable",
        "coordinates" => fit.z,
        "weighted_log_likelihood" => result.loglikelihood,
        "weighted_penalised_log_likelihood" => fit.score,
        "log_climate_centre" => result.reference.centre,
        "shared_warm_start" => warm, "attempted_starts" => attempted_starts,
        "starts" => start_records))
    isempty(failure) || (record["failure"] = failure)
    return record, isempty(failure) ? result : missing
end

fit_available(record) = record["status"] == "ok"

function refit_draw(fit_problem, panel, weights, settings)
    zero_locations = [row.id for (row, w) in zip(panel, weights) if all(iszero, w)]
    record = Dict{String,Any}(
        "week_weights" => Dict(row.id => w for (row, w) in zip(panel, weights)),
        "zero_weight_locations" => zero_locations,
        "selected_monotonic_direction" => "unavailable")
    if !isempty(zero_locations)
        skipped() = Dict("status" => "skipped", "failure" => "zero_weight_location")
        record["status"] = "unusable"
        record["failure"] = "zero_weight_location"
        record["fits"] = Dict(
            "free" => Dict("free" => skipped()),
            "varying" => Dict("free" => skipped()),
            "monotonic" => Dict(string(d) => skipped() for d in MONOTONIC_DIRECTIONS))
        return record
    end

    weighted = [(; row..., week_weights=w) for (row, w) in zip(panel, weights)]
    return merge!(record, fit_regional_models(fit_problem, weighted, settings))
end

# Use the same qualification, additional local start and direction selection
# for original weeks and resampled weeks. Only some settings plan local fits.
function fit_regional_models(fit_problem, panel, settings; models=PAIRED_MODELS)
    record = Dict{String,Any}("selected_monotonic_direction" => "unavailable")
    function candidate(model, direction; shared=nothing)
        isempty(panel) && return Dict("status" => "skipped", "failure" => "no_eligible_locations")
        haskey(settings["smoothing"], string(model)) ||
            return Dict("status" => "skipped", "failure" => "unresolved_smoothing")
        if model === :varying && isnothing(shared)
            return Dict("status" => "blocked", "failure" => "shared_fit_unavailable")
        end
        return refit_candidate(fit_problem, panel, settings, model, direction; shared)
    end
    shared = candidate(:free, :free)
    fits = record["fits"] = Dict{String,Any}("free" => Dict("free" => shared))
    available = Int(fit_available(shared))
    if :varying in models
        initial = fit_available(shared) ? shared["coordinates"] : nothing
        varying = candidate(:varying, :free; shared=initial)
        fits["varying"] = Dict("free" => varying)
        available += fit_available(varying)
    end
    increasing, decreasing = map(d -> candidate(:monotonic, d), MONOTONIC_DIRECTIONS)
    fits["monotonic"] = Dict("increasing" => increasing, "decreasing" => decreasing)
    both_directions = fit_available(increasing) && fit_available(decreasing)
    if both_directions
        increasing_score = increasing["weighted_penalised_log_likelihood"]
        decreasing_score = decreasing["weighted_penalised_log_likelihood"]
        record["selected_monotonic_direction"] = increasing_score >= decreasing_score ?
            "increasing" : "decreasing"
    end
    available += both_directions
    record["status"] = available == length(models) ? "ok" : (available > 0 ? "partial" : "unusable")
    if iszero(available)
        record["failure"] = "no_usable_selected_fit"
    end
    return record
end

"""
    paired_regional_refits(visit, panel, settings; rng, fit_problem)

Sample weights once per draw and call `visit(record)` after each draw. Each
model receives the same vector of multiplicities on the original weeks.
Weather scaling and the fitted reference days are independent of the draws.
"""
function paired_regional_refits(visit, panel, settings;
                                rng=Xoshiro(settings["block_seed"]), fit_problem=m10_fit)
    all(row -> length(row.weeks) == length(row.observations) == length(row.constants), panel) ||
        throw(DimensionMismatch("need an observation and likelihood constant for each fitting week"))
    groups = regional_block_groups(panel)
    starts = [Dates.value.(days) for days in refit_week_starts(panel)]
    draw = 0
    week_block_refits(rng, starts, getproperty.(groups, :indices);
                      block_weeks=settings["block_weeks"], draws=settings["draws"]) do weights
        draw += 1
        record = refit_draw(fit_problem, panel, weights, settings)
        record["draw"] = draw
        visit(record)
        return nothing
    end
    return nothing
end

"""
    recover_paired_regional_endpoint(rows, run, draw, model)

Decode a usable saved fit on the original unweighted panel. For
`:monotonic`, use the direction selected within this draw. A model with
no qualified selected endpoint returns `missing`.
"""
function recover_paired_regional_endpoint(rows, run, draw, model)
    model in PAIRED_MODELS || throw(ArgumentError("unknown regional model: $model"))
    direction = model === :monotonic ? draw["selected_monotonic_direction"] : "free"
    direction == "unavailable" && return missing
    haskey(draw["fits"], string(model)) || return missing
    record = draw["fits"][string(model)][direction]
    fit_available(record) || return missing
    getproperty.(rows, :id) == run["locations"] ||
        throw(ArgumentError("original fitted location order is required"))
    any(row -> hasproperty(row, :week_weights), rows) &&
        throw(ArgumentError("restore the endpoint on the original unweighted panel"))
    for (row, starts) in zip(rows, refit_week_starts(rows))
        starts == run["week_starts"][row.id] ||
            throw(ArgumentError("original fitting weeks are required for $(row.id)"))
    end
    LOCAL_UPPER == run["local_upper_bounds"] ||
        throw(ArgumentError("local parameter bounds differ from the recorded fit"))
    problem = paired_regional_problem(rows, run["settings"], model, Symbol(direction))
    fit = problem.decode(record["coordinates"])
    response = training_response(fit.weights, first(problem.panel).features)
    waning = fitted_waning(fit, problem.settings.waning)
    return (; problem, fit, response, waning, direction=Symbol(direction),
            reference=(; first(problem.panel).scale, response.centre))
end

function paired_regional_run_record(bundle_dir, data_kind, rows, settings, strengths_path, started;
                                    script=@__FILE__)
    groups = isempty(rows) ? () : regional_block_groups(rows)
    return Dict{String,Any}(
        "schema_version" => 1, "data_kind" => data_kind, "synthetic" => data_kind == "synthetic",
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "script_sha256" => digest(script), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
        "inputs_sha256" => merge(Dict(name => bytes2hex(open(sha256, joinpath(bundle_dir, name)))
                                     for name in BUNDLE_INPUTS),
                                 Dict("smoothing_strengths" => digest(strengths_path))),
        "training_bounds" => [Date(2013, 1, 1), Date(2017, 12, 31)],
        "locations" => getproperty.(rows, :id),
        "week_starts" => Dict(row.id => starts for (row, starts) in zip(rows, refit_week_starts(rows))),
        "geographic_groups" => Dict(g.name => [rows[i].id for i in g.indices] for g in groups),
        "settings" => settings, "started_at_utc" => started,
        "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "lag_days" => 0,
        "screen" => "complete native weeks with counts and positive exposure",
        "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
        "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
        "local_lower_bounds" => training_local_lower_bounds(0.5), "local_upper_bounds" => LOCAL_UPPER,
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "immunity_prior_median_days" => IMMUNITY_PRIOR_MEDIAN_DAYS,
        "immunity_prior_log_sd" => IMMUNITY_PRIOR_LOG_SD, "climate_coefficient_guard" => CLIMATE_GUARD,
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "prehistory_days" => HISTORY_DAYS, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "weather_scale" => isempty(rows) ? [] :
            [Dict("mean" => x.centre, "sd" => x.sd) for x in first(rows).scale])
end

function write_refit_record(path, record)
    mktemp(dirname(path)) do temporary, io
        TOML.print(io, record; sorted=true)
        close(io)
        Base.Filesystem.rename(temporary, path)
    end
end

function run_paired_regional_refits(bundle_dir, strengths_path, output; draws=DEFAULT_DRAWS)
    started = now(UTC)
    settings = refit_settings(strengths_path; draws)
    output = abspath(output)
    ispath(output) && throw(ArgumentError("choose a fresh refit output directory"))
    bundle = read_m9_bundle(bundle_dir)
    bundle.data_kind in ("empirical", "synthetic") || throw(ArgumentError("unknown bundle data kind"))
    locations = available_locations(bundle)
    isempty(locations) && throw(ArgumentError("the fitting bundle has no available locations"))
    rows = m10_inputs(locations).panel
    record = paired_regional_run_record(bundle_dir, bundle.data_kind, rows, settings, strengths_path, started)

    mkpath(dirname(output))
    mkdir(output)
    directory = mkdir(joinpath(output, "draws"))
    run_path = joinpath(output, "run.toml")
    write_refit_record(run_path, record)
    paired_regional_refits(rows, settings) do draw
        index = lpad(draw["draw"], 3, '0')
        write_refit_record(joinpath(directory, "draw-$index.toml"), draw)
        @info "Finished paired regional refit" draw=draw["draw"] status=draw["status"]
    end
    record["finished_at_utc"] = now(UTC)
    write_refit_record(run_path, record)
    return nothing
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (3, 4) ||
        error("Usage: m13_paired_regional_refits.jl M9_BUNDLE STRENGTHS.toml OUTPUT [DRAWS]")
    M13PairedRegionalRefits.BLAS.set_num_threads(1)
    draws = length(ARGS) == 4 ? parse(Int, ARGS[4]) : M13PairedRegionalRefits.DEFAULT_DRAWS
    M13PairedRegionalRefits.run_paired_regional_refits(ARGS[1:3]...; draws)
end
