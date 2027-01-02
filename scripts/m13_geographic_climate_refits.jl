#!/usr/bin/env julia

module M13GeographicClimateRefits

include("m13_paired_regional_refits.jl")
include("m12_geographic_climate_sensitivity.jl")

using .M13PairedRegionalRefits: RSVSeasonality, ClimateNetwork, climate_parameters,
    geographic_sensitivity_omissions, Date, UTC, now, TOML, BLAS, ROOT, SEED, BUNDLE_INPUTS,
    digest, csv, read_m9_bundle, available_locations, m10_inputs, m10_fit, m10_weather_window,
    refit_candidate, write_refit_record, MODEL, DELAYS, HISTORY_DAYS, IMPORTATION_FRACTION,
    M10_REPRODUCTION_NUMBER_FLOOR, training_local_lower_bounds, LOCAL_UPPER, JAPAN_SHAPE_BOUNDS,
    KAPPA_BOUNDS, CLIMATE_GUARD, TRAINING_GRADIENT_TOLERANCE, BOUND_POSITION_TOLERANCE,
    IMMUNITY_PRIOR_MEDIAN_DAYS, IMMUNITY_PRIOR_LOG_SD
using .M12GeographicClimateSensitivity: compare_omission

const FIRST_MATCHED_DAY = Date(2013, 1, 1)
const FULL_END = Date(2017, 12, 31)
const SHORT_JAPAN_END = Date(2015, 12, 31)

function geographic_refit_settings(path)
    shared = get(TOML.parsefile(path), "shared", nothing)
    strength = shared isa AbstractDict ? get(shared, "free", nothing) : nothing
    strength isa Real && !(strength isa Bool) && isfinite(strength) && strength >= 0 ||
        throw(ArgumentError("provide a resolved smoothing strength for shared.free"))
    return Dict{String,Any}(
        "configuration" => "shared", "smoothing" => Dict("free" => strength), "units" => 4,
        "coefficient_penalty" => 0.1, "location_input_penalty" => 0.5, "rainfall" => false,
        "japan_baseline_change" => false, "immunity_estimated" => true, "starts" => 8,
        "initial_iterations" => 500, "optimiser_seed" => SEED)
end

function geographic_fit_record(locations, japan_through)
    return Dict{String,Any}(
        "retained_locations" => [site.id for site in locations],
        "first_eligible_week_day" => FIRST_MATCHED_DAY,
        "japan_through" => japan_through, "us_through" => FULL_END)
end

function fit_retained_weather(locations, settings, japan_through, fit_problem)
    record = geographic_fit_record(locations, japan_through)
    function unavailable(failure; error="")
        record["status"] = "unusable"
        record["failure"] = failure
        isempty(error) || (record["error"] = error)
        return (; record, effects=missing)
    end
    isempty(locations) && return unavailable("no_retained_locations")
    inputs = try
        m10_inputs(locations; japan_through)
    catch err
        err isa Union{ArgumentError,DomainError} || rethrow()
        return unavailable("invalid_fitting_inputs"; error=sprint(showerror, err))
    end
    record["n_weeks"] = Dict(row.id => length(row.weeks) for row in inputs.panel)
    record["weather_scale"] = [Dict("mean" => s.centre, "sd" => s.sd) for s in inputs.reference]
    merge!(record, refit_candidate(fit_problem, inputs.panel, settings, :free, :free))
    record["status"] == "ok" || return (; record, effects=missing)

    # The ordinary shared fit stores the raw network coordinates first.
    net = ClimateNetwork(settings["units"])
    weights = view(record["coordinates"], 1:climate_parameters(net))
    reference = (; scale=inputs.reference, centre=record["log_climate_centre"])
    curve(_, x) = net(weights, x)
    effects = Dict(pair for (site, row) in zip(locations, inputs.panel)
        for pair in retained_effects(curve, reference, m10_weather_window(site, row.days)))
    return (; record, effects)
end

function retained_effects(curve, reference, window)
    effects = RSVSeasonality._apply_climate_reference(curve, window, reference)
    return ((window.id, date) => effect for (date, effect) in zip(window.dates, effects)
            if date >= FIRST_MATCHED_DAY)
end

function retained_days(locations, japan_through)
    return sort!([(site.id, day) for site in locations for day in site.dates
                  if FIRST_MATCHED_DAY <= day <= (site.country_code == "JP" ? japan_through : FULL_END)])
end

"""
    compare_regional_refits(locations, settings; fit_problem=m10_fit, save_fit=(id, record) -> nothing)

Fit the ordinary shared temperature–humidity network on the full panel, each
prespecified omission, and a panel restricting Japan to 2013–2015. Each fit
builds its weather reference and likelihood from its own retained inputs.
Compare population-weighted log effects on the same physical member-days,
after centring each effect on the matched location-days. The shorter-Japan
comparison includes US weather through 2017. Keep each fit record, including
failed fits, and report coverage independently of its success. If a planned
geographic omission removes no fitted location, skip the refit and keep the
comparison unavailable.
"""
function compare_regional_refits(locations, settings; fit_problem=m10_fit, save_fit=(id, record) -> nothing)
    !isempty(locations) && allunique(site.id for site in locations) ||
        throw(ArgumentError("supply distinct available fitting locations"))
    full = fit_retained_weather(locations, settings, FULL_END, fit_problem)
    save_fit(:full, full.record)
    function compare(specification, japan_through)
        retained = filter(site -> site.id ∉ specification.targets, locations)
        removed_locations = [site.id for site in locations if site.id in specification.targets]
        planned = retained_days(retained, japan_through)
        if !isempty(specification.targets) && isempty(removed_locations)
            record = geographic_fit_record(retained, japan_through)
            record["removed_locations"] = removed_locations
            record["status"] = "unusable"
            record["failure"] = "no_locations_removed"
            save_fit(specification.id, record)
            return (; specification.id, omitted_locations=specification.targets, removed_locations,
                    status=:no_locations_removed, planned_days=length(planned), paired_days=0,
                    daily=missing)
        end
        refit = fit_retained_weather(retained, settings, japan_through, fit_problem)
        refit.record["removed_locations"] = removed_locations
        save_fit(specification.id, refit.record)
        comparison = compare_omission(specification, planned, full.effects,
                                      Dict(specification.id => refit.effects))
        return (; comparison..., removed_locations)
    end
    geography = map(spec -> compare(spec, FULL_END), geographic_sensitivity_omissions())
    shorter_japan = compare((; id=:japan_2013_2015, targets=()), SHORT_JAPAN_END)
    return (; geography, shorter_japan)
end

function write_matched_effects(output, comparison)
    comparisons = (comparison.geography..., comparison.shorter_japan)
    open(joinpath(output, "coverage.csv"), "w") do io
        csv(io, "comparison", "omitted_locations", "status", "planned_days", "paired_days",
            "removed_locations")
        for row in comparisons
            csv(io, row.id, join(row.omitted_locations, ' '), row.status, row.planned_days,
                row.paired_days, join(row.removed_locations, ' '))
        end
    end
    open(joinpath(output, "daily.csv"), "w") do io
        csv(io, "comparison", "location", "date", "full_log_effect", "refit_log_effect", "difference")
        for comparison in comparisons
            ismissing(comparison.daily) && continue
            for row in comparison.daily
                csv(io, comparison.id, row.location, row.date, row.full_log_effect, row.refit_log_effect,
                    row.difference)
            end
        end
    end
end

function geographic_run_record(bundle_dir, data_kind, strengths_path, settings)
    return Dict{String,Any}(
        "schema_version" => 1, "data_kind" => data_kind, "started_at_utc" => now(UTC),
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "inputs_sha256" => merge(Dict(name => digest(joinpath(bundle_dir, name)) for name in BUNDLE_INPUTS),
                                 Dict("smoothing_strengths" => digest(strengths_path))),
        "settings" => settings, "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "screen" => "complete native weeks with counts and positive exposure",
        "japan_law" => "nb2_log_sentinel_offset", "pcr_law" => "beta_binomial",
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "prehistory_days" => HISTORY_DAYS, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "local_lower_bounds" => training_local_lower_bounds(M10_REPRODUCTION_NUMBER_FLOOR),
        "local_upper_bounds" => LOCAL_UPPER, "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
        "pcr_concentration_bounds" => collect(KAPPA_BOUNDS), "climate_coefficient_guard" => CLIMATE_GUARD,
        "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
        "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
        "immunity_prior_median_days" => IMMUNITY_PRIOR_MEDIAN_DAYS,
        "immunity_prior_log_sd" => IMMUNITY_PRIOR_LOG_SD)
end

function run_geographic_climate_refits(bundle_dir, strengths_path, output)
    settings = geographic_refit_settings(strengths_path)
    bundle = read_m9_bundle(bundle_dir)
    bundle.data_kind in ("empirical", "synthetic") || throw(ArgumentError("unknown bundle data kind"))
    locations = available_locations(bundle)
    isempty(locations) && throw(ArgumentError("the fitting bundle has no available locations"))
    record = geographic_run_record(bundle_dir, bundle.data_kind, strengths_path, settings)
    output = abspath(output)
    mkpath(dirname(output))
    mkdir(output)
    fits = mkdir(joinpath(output, "fits"))
    run_path = joinpath(output, "run.toml")
    write_refit_record(run_path, record)
    function save_fit(id, fit_record)
        write_refit_record(joinpath(fits, "$id.toml"), fit_record)
        @info "Completed shared regional fit" comparison=id status=fit_record["status"]
    end
    comparison = compare_regional_refits(locations, settings; save_fit)
    write_matched_effects(output, comparison)
    record["finished_at_utc"] = now(UTC)
    write_refit_record(run_path, record)
    return output
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 ||
        error("usage: m13_geographic_climate_refits.jl BUNDLE POOLED_STRENGTHS NEW_OUTPUT")
    M13GeographicClimateRefits.run_geographic_climate_refits(ARGS...)
end
