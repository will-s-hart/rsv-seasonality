# Prepare the local versus shared climate comparison on the original weeks.
module M13LocalClimateComparison

include("m10_fit.jl")
include("m13_figure_five_fits.jl")
include("m12_local_response_export.jl")
using .M12LocalResponseExport: FIT_DEFAULTS, WEATHER_INPUTS, read_weather, training_panel_sha256
using .M9FittingInputs: _geographic_week
using .M9FittingInputs.M9BundleFormat: FIRST_DAY
using RSVSeasonality: LOCAL_WEATHER_REFERENCES, compare_local_climate_responses,
    clears_calibrated_fit_gain, detects_local_climate_difference

# Use the same calibration CSV reader and upper-tail rank rule as the study.
module Calibration
include("simulation_detection_summary.jl")
end

const CLOSE_OF_FITTING = Date(2017, 12, 31)
const CONFIGURATIONS = ("shared", "japan_baseline_change")
const PLANNED_CALIBRATION = first(Calibration.planned_detection_datasets(; local_responses=true))

fit_settings(shared_strength, local_strength; kwargs...) =
    (; FIT_DEFAULTS..., shared_strength, local_strength, kwargs...)

settings_table(settings) =
    Dict(string(key) => value for (key, value) in pairs(settings) if !isnothing(value))

function matched_calibration(directory, setting, settings, weather, panel_hash, panel_matches)
    result = (; cutoff=missing, status="missing", usable=missing, planned=length(PLANNED_CALIBRATION),
              run_sha256=missing)
    isnothing(directory) && return result
    run_path = joinpath(directory, "run.toml")
    table_path = joinpath(directory, "calibration.csv")
    isfile(run_path) && isfile(table_path) || return result
    record = TOML.parsefile(run_path)
    result = (; result..., run_sha256=digest(run_path))
    get(record, "data_kind", nothing) == "synthetic" &&
        get(record, "configuration", nothing) == setting &&
        get(record, "weather_coverage_sha256", nothing) == weather.coverage_hash &&
        get(record, "weather_run_sha256", nothing) == weather.record_hash ||
        return (; result..., status="mismatched")
    all(key -> haskey(record, key), ("fit_settings", "calibration_sha256", "training_panel_sha256")) ||
        return (; result..., status="metadata_unavailable")
    panel_matches && record["fit_settings"] == settings_table(settings) &&
        record["training_panel_sha256"] == panel_hash && record["calibration_sha256"] == digest(table_path) ||
        return (; result..., status="mismatched")

    rows, _ = Calibration.read_comparisons(read(table_path, String), table_path;
                                           local_responses=true, allow_empty=true)
    expected = Dict(PLANNED_CALIBRATION)
    all(row -> get(expected, row.simulation_id, nothing) == row.scenario, rows) ||
        return (; result..., status="mismatched")
    planned = Calibration.complete_comparisons(rows, PLANNED_CALIBRATION, table_path)
    summary = Calibration.calibrate_gain(planned, 0.05)
    return (; result..., summary.cutoff, summary.status, usable=summary.total-summary.unusable)
end

function comparison_calendar(locations, weather)
    return map(locations) do site
        observations = geographic_observations(site)
        weeks = Dict(key => !ismissing(obs) for (key, obs) in observations)
        exposures = Dict((site.id, week.start_date, week.end_date) => week.denominator
                         for week in site.weeks if _geographic_week(week))
        supported = ntuple(i -> get(weather.support, (site.id, site.country_code, i - 2), missing), 3)
        return (; site.id, site.country_code, observations, weeks, exposures, site.population, site.births,
                supported_weather=NamedTuple{LOCAL_WEATHER_REFERENCES}(supported))
    end
end

function comparison_panel_sha256(calendar)
    return training_panel_sha256(calendar) do site
        zip(site.population, Iterators.flatten((site.births, (missing,))))
    end
end

observation_values(obs::JapanObservation) = (obs.cases, obs.sites.network_sites)
observation_values(obs::USObservation) = (obs.positives, obs.denominator.tests)

function point_fit(fitted, settings, model, calendar, weather)
    unavailable = (; status="missing", masses=Dict(), effects=Dict(), panel_matches=true)
    ismissing(fitted) && return unavailable
    (; problem, result) = fitted
    get(result.diagnostics, "converged", false) === true ||
        return (; unavailable..., status="unqualified")
    (; panel) = problem
    varying = model === :varying
    surface = first(panel).features.surface
    net = surface isa LocationNetwork ? surface.network : surface
    configured_immunity = settings.immunity_days
    immunity_matches = isnothing(configured_immunity) ? problem.estimate_immunity :
        !problem.estimate_immunity && problem.settings.waning ≈ -expm1(-inv(configured_immunity))
    strength = varying ? settings.local_strength : settings.shared_strength
    net isa ClimateNetwork && net.direction === :free && net.units == settings.units &&
        !net.rainfall && (surface isa LocationNetwork) == varying && immunity_matches &&
        problem.settings.l2_penalty == 0.1 &&
        problem.settings.deviation_l2_penalty == (varying ? 0.5 : 0) &&
        all(row -> row.features.smoothing == strength &&
                   row.features.change == (settings.japan_baseline_change ? m10_change_day(row) : nothing),
            panel) || return (; unavailable..., status="configuration_mismatch")
    plan = Dict(site.id => site for site in calendar)
    wrong_calendar = (; unavailable..., status="calendar_mismatch", panel_matches=false)
    allunique(row.id for row in panel) && Set(row.id for row in panel) == keys(plan) ||
        return wrong_calendar
    panel_matches = true
    for row in panel
        site = plan[row.id]
        row.country_code == site.country_code && first(row.days) == FIRST_DAY[site.country_code] &&
            last(row.days) == CLOSE_OF_FITTING &&
            !hasproperty(row, :week_weights) && length(row.weeks) == length(row.observations) ||
            return wrong_calendar
        panel_matches &= length(row.weeks) == count(values(site.weeks)) &&
                         isequal(row.demo.population, site.population) && isequal(row.demo.births, site.births)
        keys_fitted = [(row.id, row.days[first(w)], row.days[last(w)]) for w in row.weeks]
        allunique(keys_fitted) || return wrong_calendar
        for (key, fitted_obs) in zip(keys_fitted, row.observations)
            observed = get(site.observations, key, missing)
            typeof(observed) === typeof(fitted_obs) &&
                observation_values(observed) == observation_values(fitted_obs) ||
                return wrong_calendar
        end
    end

    masses = figure_five_weekly_masses(problem, result)
    effects = Dict(row.id => begin
        curve = m10_surface(problem, result; index=i)
        values = map(-1:1) do offset
            point = [(ref.centre + offset * ref.sd - scale.centre) / scale.sd
                     for (ref, scale) in zip(weather.references, row.scale)]
            curve(nothing, point)
        end
        NamedTuple{LOCAL_WEATHER_REFERENCES}(Tuple(values))
    end for (i, row) in enumerate(panel))
    return (; status="ok", masses, effects, panel_matches)
end

function paired_scores(calendar, local_masses, shared_masses)
    return map(calendar) do site
        rows = map(sort!(collect(keys(site.weeks)))) do key
            observed = site.weeks[key]
            local_mass = get(local_masses, key, missing)
            shared_mass = get(shared_masses, key, missing)
            paired = observed && !any(ismissing, (local_mass, shared_mass)) &&
                     all(isfinite, (local_mass, shared_mass))
            return (; key, observed, paired, local_mass, shared_mass)
        end
        pairs = filter(row -> row.paired, rows)
        paired_weeks = length(pairs)
        observed_weeks = count(values(site.weeks))
        return (; site.id, site.country_code, rows, observed_weeks, paired_weeks,
                complete_comparison=paired_weeks == observed_weeks > 0,
                unconstrained_log_mass=sum(row -> row.local_mass, pairs; init=0),
                monotonic_log_mass=sum(row -> row.shared_mass, pairs; init=0))
    end
end

function transition_rows(setting, calendar, contrasts, shared_effects)
    return map(contrasts) do contrast
        (; from, to, ids, changes, difference) = contrast
        known = Dict(zip(ids, changes))
        rows = map(calendar) do site
            support = site.supported_weather[from] & site.supported_weather[to]
            effect = get(shared_effects, site.id, missing)
            shared_change = support === true && !ismissing(effect) ? effect[to] - effect[from] : missing
            if !ismissing(shared_change) && !isfinite(shared_change)
                shared_change = missing
            end
            return (; setting, from, to, site.id, site.country_code,
                    support_from=site.supported_weather[from], support_to=site.supported_weather[to],
                    supported=support, local_log_change=get(known, site.id, missing),
                    shared_log_change=shared_change)
        end
        unknown = count(r -> ismissing(r.supported), rows)
        status = if unknown > 0
            "weather_unavailable"
        elseif !contrast.comparable
            "no_common_transition"
        elseif ismissing(difference)
            "effect_unavailable"
        else
            "ok"
        end
        summary = (; setting, from, to, status, supported_locations=length(ids),
                   unknown_locations=unknown,
                   log_change_range=status == "ok" ? difference : missing)
        return (; summary, rows)
    end
end

function summarize_setting(setting, calendar, pair, calibration_directory, weather, panel_hash)
    (; settings, shared, varying) = pair
    settings.japan_baseline_change == (setting == "japan_baseline_change") && !settings.rainfall ||
        throw(ArgumentError("$setting requires the corresponding temperature and humidity settings"))
    common = point_fit(shared, settings, :free, calendar, weather)
    by_location = point_fit(varying, settings, :varying, calendar, weather)
    calibration = matched_calibration(calibration_directory, setting, settings, weather, panel_hash,
                                      common.panel_matches && by_location.panel_matches)
    scores = paired_scores(calendar, by_location.masses, common.masses)
    # The package contrast uses Boolean support. Keep unknowns in the export
    # and leave the shape unresolved whenever they can change eligibility.
    planned = [(; site..., supported_weather=map(v -> coalesce(v, false), site.supported_weather))
               for site in calendar]
    comparison = compare_local_climate_responses(planned; scores, effects=by_location.effects)
    transitions = transition_rows(setting, calendar, comparison.contrasts, common.effects)
    unknown_weather = any(t -> t.summary.unknown_locations > 0, transitions)
    shape = unknown_weather ? missing : comparison.shape_difference
    gain_passes = any(ismissing, (comparison.gain, calibration.cutoff)) ? missing :
                  clears_calibrated_fit_gain(comparison.gain, calibration.cutoff)
    detected = detects_local_climate_difference(comparison.gain, calibration.cutoff, shape)
    joint = (; setting, local_status=by_location.status, shared_status=common.status,
             local_loglik=comparison.local_loglik, shared_loglik=comparison.shared_loglik,
             gain=comparison.gain, calibration.cutoff, calibration_status=calibration.status,
             calibration_usable=calibration.usable, calibration_planned=calibration.planned,
             gain_passes, supported_shape_difference=shape, criteria_met=detected)
    countries = map((:JP, :US)) do country
        score = comparison.countries[country]
        complete = score.complete && isfinite(score.gain)
        (; setting, country, locations=score.expected_locations,
           native_weeks=sum(c -> c.expected_weeks, values(score.coverage); init=0),
           eligible_weeks=sum(c -> c.planned_observed_weeks, values(score.coverage); init=0),
           unavailable_weeks=sum(c -> c.planned_unavailable_weeks, values(score.coverage); init=0),
           score.paired_weeks, complete,
           local_loglik=complete ? score.first_log_mass : missing,
           shared_loglik=complete ? score.second_log_mass : missing,
           gain=complete ? score.gain : missing)
    end
    weekly = [(; setting, score.id, score.country_code, week_start=row.key[2],
               week_end=row.key[3], row.observed, row.paired, row.local_mass, row.shared_mass)
              for score in scores for row in score.rows]
    return (; joint, countries, transitions, weekly, calibration, settings)
end

function write_rows(path, rows)
    open(path, "w") do io
        println(io, join(keys(first(rows)), ','))
        for row in rows
            M12LocalResponseExport.csv(io, values(row)...)
        end
    end
end

"""
    write_local_climate_comparison(output, bundle_path, weather_path, fits, calibrations)

Export the Figure 2 comparison. Use two entries keyed by `CONFIGURATIONS` in
`fits`. Each contains `settings` from `fit_settings`, and `shared` and `varying`
qualified regional endpoints as `(; problem, result)` or `missing`. Supply the
corresponding #755 export directories in `calibrations`, omitting absent ones.
A cutoff requires a matching training-panel identity in the calibration run record.
"""
function write_local_climate_comparison(output, bundle_path, weather_path, fits, calibrations)
    started = now(UTC)
    weather = read_weather(weather_path)
    length(weather.references) == 2 || throw(ArgumentError("use temperature and humidity reference weather"))
    input_names = ("manifest.toml", "weekly.csv", "demography_daily.csv", "coverage.csv", WEATHER_INPUTS...)
    inputs = Dict(name => digest(joinpath(bundle_path, name)) for name in input_names)
    all(name -> inputs[name] == weather.inputs[name], WEATHER_INPUTS) ||
        throw(ArgumentError("weather coverage must come from this bundle's covariates"))
    bundle = read_m9_bundle(bundle_path)
    calendar = comparison_calendar(available_locations(bundle), weather)
    !isempty(calendar) || throw(ArgumentError("no eligible locations in bundle"))
    panel_hash = comparison_panel_sha256(calendar)
    results = [summarize_setting(setting, calendar, fits[setting], get(calibrations, setting, nothing),
                                 weather, panel_hash) for setting in CONFIGURATIONS]

    dest = abspath(output)
    ispath(dest) && throw(ArgumentError("output already exists at $dest"))
    mktempdir(mkpath(dirname(dest))) do root
        staged = mkdir(joinpath(root, "summary"))
        write_rows(joinpath(staged, "fit_gains.csv"), [r.joint for r in results])
        write_rows(joinpath(staged, "country_scores.csv"), [row for r in results for row in r.countries])
        write_rows(joinpath(staged, "native_weeks.csv"), [row for r in results for row in r.weekly])
        write_rows(joinpath(staged, "weather_transitions.csv"), [t.summary for r in results for t in r.transitions])
        write_rows(joinpath(staged, "weather_contrasts.csv"), [row for r in results for t in r.transitions for row in t.rows])
        record = Dict("data_kind" => bundle.data_kind, "training_bounds" => [Date(2013, 1, 1), CLOSE_OF_FITTING],
            "locations" => [site.id for site in calendar], "inputs_sha256" => inputs,
            "training_panel_sha256" => panel_hash,
            "weather_run_sha256" => weather.record_hash, "weather_coverage_sha256" => weather.coverage_hash,
            "calibration_run_sha256" => Dict(r.joint.setting => r.calibration.run_sha256 for r in results
                                            if !ismissing(r.calibration.run_sha256)),
            "fit_settings" => Dict(r.joint.setting => settings_table(r.settings) for r in results),
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
            "environment_sha256" => digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
            "julia" => string(VERSION), "started_at_utc" => started, "finished_at_utc" => now(UTC))
        open(io -> TOML.print(io, record; sorted=true), joinpath(staged, "run.toml"), "w")
        mv(staged, dest)
    end
    return results
end

end
