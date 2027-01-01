#!/usr/bin/env julia
# Compare fitted likelihoods on complete native weeks. Run empirical fits
# only after approval of the Methods.
isdefined(@__MODULE__, :m10_problem) || include("m10_fit.jl")
isdefined(@__MODULE__, :calendar_basis) || include("calendar_regression.jl")

const REGIONAL_RENEWAL_ALTERNATIVES = (
    "constant" => "No climate or seasonality",
    "annual_harmonics" => "Annual seasonality",
    "shared_harmonics" => "Annual and six-monthly, shared",
    "no_climate" => "Annual and six-monthly, local",
)
const REGIONAL_ALTERNATIVES = (REGIONAL_RENEWAL_ALTERNATIVES..., "calendar" => "Calendar regression")
const REGIONAL_WEEK_KEY = Tuple{String,Date,Date}
const REGIONAL_WEEKLY_HEADER = ("location_id", "week_start", "week_end", "log_mass")
const REGIONAL_REFERENCE_HEADER = (REGIONAL_WEEKLY_HEADER..., "surveillance_sha256")
const REGIONAL_FIT_END = Date(2017, 12, 31)

regional_week_key(row, week) = (row.id, row.days[first(week)], row.days[last(week)])
regional_week_keys(panel) = [regional_week_key(row, week) for row in panel for week in row.weeks]

function regional_renewal_scores(problem, fit)
    (; panel, offset) = problem
    waning = fitted_waning(fit, problem.settings.waning)
    response = training_response(fit.weights, first(panel).features)
    return Dict(Iterators.flatten(map(zip(panel, fit.locals)) do (row, nuisance)
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, offset; waning, response)
        population_balance_error(trajectory, row.demo) < 1e-10 || return ()
        dispersion = (; shape=training_location_shape(fit.shape, row), fit.concentration)
        (regional_week_key(row, week) => exact_training_mass(obs, mean, dispersion)
         for (week, obs, mean) in zip(row.weeks, row.observations, means) if isfinite(mean))
    end))
end

"""
    regional_monotonic_scores(problem, result)

Return exact weekly log masses for the selected baseline monotonic fit from
`m10_fit`. Use the direction selected after both directions qualify. A missing
or unqualified fit has no scores. Use `write_regional_reference_scores` to
save these masses for the alternatives runner.
"""
function regional_monotonic_scores(problem, result)
    surface = first(problem.panel).features.surface
    surface isa ClimateNetwork && surface.direction in (:increasing, :decreasing) &&
        !surface.rainfall && problem.estimate_immunity &&
        all(row -> isnothing(row.features.change) && !hasproperty(row, :week_weights), problem.panel) ||
        throw(ArgumentError("expected the baseline monotonic fit"))
    if ismissing(result) || !result.diagnostics["converged"] || !isfinite(result.fit.score)
        return Dict{REGIONAL_WEEK_KEY,Float64}()
    end
    return regional_renewal_scores(problem, result.fit)
end

alternative_start_diagnostics(runs) = [Dict("start" => i, "objective" => -run.score,
    "iterations" => run.iterations, "gradient_maximum" => run.gradient_maximum)
    for (i, run) in enumerate(runs)]

function fit_regional_renewal_alternative(panel, variant; starts=8, seed=SEED, iterations=500)
    variant in first.(REGIONAL_RENEWAL_ALTERNATIVES) ||
        throw(ArgumentError("unknown renewal alternative $variant"))
    problem = m10_renewal_problem(training_fit_panel(panel, variant))
    initial = m10_initial_points(problem; starts, seed)
    (; fit, runs, diagnostics) = m10_optimize(problem, initial; iterations)
    weights = fit.weights
    # The raw coefficient guard is also used for harmonics by training_objective.
    away_from_guard = maximum(abs, weights; init=0) < (1 - 2BOUND_POSITION_TOLERANCE) * CLIMATE_GUARD
    qualified = diagnostics["converged"] && isfinite(fit.score) && away_from_guard
    diagnostics["converged"] = qualified
    diagnostics["seasonal_weight_near_guard"] = !away_from_guard
    diagnostics["start_diagnostics"] = alternative_start_diagnostics(runs)
    diagnostics["coordinates"] = fit.z
    fit.shape !== nothing && (diagnostics["japan_nb2_shape"] = fit.shape)
    fit.concentration !== nothing && (diagnostics["pcr_concentration"] = fit.concentration)
    scores = qualified ? regional_renewal_scores(problem, fit) : Dict{REGIONAL_WEEK_KEY,Float64}()
    return (; scores, diagnostics)
end

function regional_calendar_country(panel, initial_dispersion; starts, seed, iterations)
    rows = map(panel) do row
        basis = [calendar_basis(row.days[first(week)]) for week in row.weeks]
        (; row.id, basis, row.observations, row.constants)
    end
    scores = Dict{REGIONAL_WEEK_KEY,Float64}()
    if any(row -> !isfinite(calendar_intercept(row.observations)), rows)
        return (; scores, diagnostics=Dict("converged" => false, "reason" =>
            "at least one location has no finite empirical intercept"))
    end
    (; fit, runs, natural_gradient) = optimize_calendar_country(rows, initial_dispersion;
        starts, seed, iterations, newton=length(rows) <= 4)
    bound = training_bound_diagnostic("log_dispersion", log(fit.dispersion),
        log.(CALENDAR_DISPERSION_BOUNDS)..., last(natural_gradient))
    qualified = all(isfinite, natural_gradient) && isfinite(fit.score) &&
        max(fit.gradient_maximum, maximum(abs, view(natural_gradient, 1:length(natural_gradient)-1))) <=
        CALENDAR_GRADIENT_LIMIT && bound["status"] != "saturated_transform"
    if qualified
        for (row, model, weights) in zip(panel, rows, eachcol(fit.coefficients))
            for (week, obs, basis) in zip(row.weeks, row.observations, model.basis)
                scores[regional_week_key(row, week)] = calendar_logmass(obs, dot(weights, basis), fit.dispersion)
            end
        end
    end
    score_matches = qualified && isapprox(sum(values(scores)), fit.score; atol=1e-6, rtol=1e-8)
    score_matches || empty!(scores)
    diagnostics = Dict("converged" => qualified, "exact_score_matches_fit" => score_matches,
        "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum, "iterations" => fit.iterations,
        "natural_gradient_maximum" => maximum(abs, natural_gradient),
        "bound_diagnostics" => [bound], "dispersion" => fit.dispersion, "coordinates" => fit.z,
        "start_diagnostics" => alternative_start_diagnostics(runs))
    return (; scores, diagnostics)
end

regional_numerical_fit_failure(err) =
    err isa Union{DomainError,OverflowError,PosDefException,SingularException}
regional_numerical_fit_failure(err::CompositeException) =
    !isempty(err.exceptions) && all(regional_numerical_fit_failure, err.exceptions)
function regional_numerical_fit_failure(err::TaskFailedException)
    exceptions = Base.current_exceptions(err.task)
    return !isempty(exceptions) && regional_numerical_fit_failure(last(exceptions).exception)
end

function regional_fit_or_unavailable(fit)
    try
        return fit()
    catch err
        regional_numerical_fit_failure(err) || rethrow()
        return (; scores=Dict{REGIONAL_WEEK_KEY,Float64}(),
                diagnostics=Dict("converged" => false, "reason" => "numerical fit failure",
                                 "exception_type" => string(typeof(err))))
    end
end

function fit_regional_calendar_alternative(panel; starts=8, seed=SEED, iterations=500)
    scores = Dict{REGIONAL_WEEK_KEY,Float64}()
    diagnostics = Dict{String,Any}()
    for (country, initial_dispersion) in (("JP", 15.0), ("US", 350.0))
        rows = filter(row -> row.country_code == country, panel)
        isempty(rows) && continue
        result = regional_fit_or_unavailable() do
            regional_calendar_country(rows, initial_dispersion; starts, seed, iterations)
        end
        merge!(scores, result.scores)
        diagnostics[country] = result.diagnostics
    end
    return (; scores, diagnostics)
end

available_regional_mass(x) = !ismissing(x) && isfinite(x)

"""
    regional_alternative_gain(panel, monotonic, alternative)

Pair log masses by native week within each location. The fitting panel defines
every expected complete week. Leave the joint gain unavailable if either fit
lacks a finite mass on any expected week. Return coverage by country.
"""
function regional_alternative_gain(panel, monotonic, alternative)
    expected = regional_week_keys(panel)
    !isempty(expected) && allunique(expected) && all(row -> !isempty(row.weeks), panel) ||
        throw(ArgumentError("expected unique native week keys and at least one week per location"))
    eligible = Set(expected)
    issubset(keys(monotonic), eligible) && issubset(keys(alternative), eligible) ||
        throw(ArgumentError("a score is outside the fitting panel's complete native weeks"))
    coverage = Dict{String,Any}()
    gain = 0.0
    for country in unique(row.country_code for row in panel)
        weeks = regional_week_keys(filter(row -> row.country_code == country, panel))
        reference_weeks, alternative_weeks, paired_weeks = 0, 0, 0
        for week in weeks
            reference = get(monotonic, week, missing)
            other = get(alternative, week, missing)
            reference_ok = available_regional_mass(reference)
            other_ok = available_regional_mass(other)
            reference_weeks += reference_ok
            alternative_weeks += other_ok
            if reference_ok && other_ok
                paired_weeks += 1
                gain += other - reference
            end
        end
        coverage[country] = Dict("eligible_weeks" => length(weeks),
            "monotonic_weeks" => reference_weeks, "alternative_weeks" => alternative_weeks,
            "paired_weeks" => paired_weeks)
    end
    complete = all(c -> c["paired_weeks"] == c["eligible_weeks"], values(coverage))
    status = complete && isfinite(gain) ? "available" : "unavailable"
    return (; gain=status == "available" ? gain : missing, status, coverage)
end

regional_observation_fields(obs::JapanObservation) = (obs.cases, obs.sites.network_sites)
regional_observation_fields(obs::USObservation) = (obs.positives, obs.denominator.tests)

# Separate simulation draws can share the same dates and exposures. Bind the
# reference masses to the observed counts and exposures used for comparison.
function regional_surveillance_digest(panel)
    buffer = IOBuffer()
    for row in sort(panel; by=row -> row.id), (week, obs) in zip(row.weeks, row.observations)
        csv(buffer, regional_week_key(row, week)..., row.country_code, regional_observation_fields(obs)...)
    end
    return bytes2hex(sha256(take!(buffer)))
end

function write_regional_reference_scores(path, problem, result)
    scores = regional_monotonic_scores(problem, result)
    fingerprint = regional_surveillance_digest(problem.panel)
    return open(path, "w") do io
        csv(io, REGIONAL_REFERENCE_HEADER...)
        for key in regional_week_keys(problem.panel)
            csv(io, key..., regional_mass_field(get(scores, key, missing)), fingerprint)
        end
    end
end

regional_mass_field(value) = available_regional_mass(value) ? value : ""

function read_regional_reference_scores(path, panel)
    scores = Dict{REGIONAL_WEEK_KEY,Union{Missing,Float64}}()
    fingerprint = regional_surveillance_digest(panel)
    source = read(path, String)
    Tuple(split(first(split(source, '\n')), ','; keepempty=true)) == REGIONAL_REFERENCE_HEADER ||
        throw(ArgumentError("expected reference columns $(join(REGIONAL_REFERENCE_HEADER, ',')) in $path"))
    for row in plain_csv(source)
        row["surveillance_sha256"] == fingerprint ||
            throw(ArgumentError("the reference and alternatives have different eligible observations"))
        key = (row["location_id"], Date(row["week_start"]), Date(row["week_end"]))
        haskey(scores, key) && throw(ArgumentError("duplicate reference score for $key"))
        value = row["log_mass"]
        scores[key] = isempty(value) ? missing : parse(Float64, value)
    end
    return scores
end

function write_regional_alternative_tables(output, panel, fits, comparisons)
    open(joinpath(output, "alternative-scores.csv"), "w") do io
        csv(io, "model", "gain")
        for (variant, label) in REGIONAL_ALTERNATIVES
            println(io, '"', label, '"', ',', regional_mass_field(comparisons[variant].gain))
        end
    end
    weeks = regional_week_keys(panel)
    open(joinpath(output, "weekly-scores.csv"), "w") do io
        csv(io, "variant", REGIONAL_WEEKLY_HEADER...)
        for (variant, _) in REGIONAL_ALTERNATIVES, key in weeks
            csv(io, variant, key..., regional_mass_field(get(fits[variant].scores, key, missing)))
        end
    end
end

function run_regional_alternatives(bundle_dir, reference_file, output; starts=8, seed=SEED, iterations=500)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    starts > 0 && iterations > 0 || throw(ArgumentError("expected positive fit budgets"))
    started = now(UTC)
    bundle = read_m9_bundle(bundle_dir)
    bundle.data_kind in ("empirical", "synthetic") || throw(ArgumentError("unknown bundle data kind"))
    panel = [m10_row(site, REGIONAL_FIT_END) for site in available_locations(bundle)]
    monotonic = read_regional_reference_scores(reference_file, panel)
    # Validate the reference before any expensive fits, even when it is incomplete.
    regional_alternative_gain(panel, monotonic, Dict{REGIONAL_WEEK_KEY,Float64}())
    settings = (; starts, seed, iterations)
    fits = Dict{String,NamedTuple}()
    for (variant, _) in REGIONAL_RENEWAL_ALTERNATIVES
        fits[variant] = regional_fit_or_unavailable() do
            fit_regional_renewal_alternative(panel, variant; settings...)
        end
    end
    fits["calendar"] = fit_regional_calendar_alternative(panel; settings...)
    comparisons = Dict(variant => regional_alternative_gain(panel, monotonic, fit.scores)
                       for (variant, fit) in fits)

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "regional-alternatives"))
        write_regional_alternative_tables(result, panel, fits, comparisons)
        input_files = ("manifest.toml", "locations.csv", "hhs_members.csv", "weather_daily.csv",
                       "demography_daily.csv", "state_population_daily.csv", "weekly.csv", "coverage.csv")
        record = Dict{String,Any}(
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "bundle_sha256" => Dict(name => digest(joinpath(bundle_dir, name)) for name in input_files),
            "monotonic_weekly_scores_sha256" => digest(reference_file),
            "started_at_utc" => started, "finished_at_utc" => now(UTC),
            "synthetic" => bundle.data_kind == "synthetic", "locations" => [row.id for row in panel],
            "first_eligible_week_day" => string(SEASONAL_ORIGIN), "last_day" => string(REGIONAL_FIT_END),
            "japan_law" => "nb2_log_sentinel_offset", "pcr_law" => "beta_binomial",
            "renewal_pcr_link" => "conditional_positivity", "calendar_pcr_link" => "logit",
            "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
            "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
            "renewal_parameter_lower_bounds" => training_local_lower_bounds(M10_REPRODUCTION_NUMBER_FLOOR),
            "renewal_parameter_upper_bounds" => LOCAL_UPPER,
            "renewal_japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
            "renewal_pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
            "calendar_dispersion_bounds" => collect(CALENDAR_DISPERSION_BOUNDS),
            "raw_seasonal_coefficient_guard" => CLIMATE_GUARD,
            "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
            "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
            "seed" => seed, "starts" => starts, "maximum_iterations" => iterations,
            "threads" => Threads.nthreads(), "daily_importation_fraction" => IMPORTATION_FRACTION,
            "prehistory_days" => HISTORY_DAYS, "seasonal_period_days" => SEASONAL_PERIOD_DAYS,
            "calendar_phase" => "native week midpoint as a fraction of its year",
            "fits" => Dict(variant => fit.diagnostics for (variant, fit) in fits),
            "comparisons" => Dict(variant => Dict("status" => c.status, "coverage" => c.coverage)
                                  for (variant, c) in comparisons))
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 ||
        error("usage: m13_regional_alternatives.jl BUNDLE MONOTONIC_WEEKLY_SCORES NEW_OUTPUT")
    run_regional_alternatives(ARGS...)
end
