#!/usr/bin/env julia
# Run with --project=environments/pilot-profile.

module M13FigureThreeScenarios

using Dates, RSVSeasonality, Statistics, TOML
using RSVSeasonality: _climate_coverage, _outbreak_observed_activity,
    _outbreak_refit_interval!, _second_outbreak_activity, _second_outbreak_climate,
    _second_outbreak_fixed, remove_hot_humid_rise

include("m13_paired_regional_refits.jl")
include("m13_figure_three_supplement.jl")

const Refits = M13PairedRegionalRefits
const SCENARIOS = FigureThreeSupplement.SCENARIOS
const MODELS = (:free, :varying)
const INTERVAL_LEVEL = 19//20
const CALIBRATION_YEARS = 4
const POINT_FIT_SETTINGS = ("smoothing", "units", "coefficient_penalty", "location_input_penalty",
                            "rainfall", "japan_baseline_change", "immunity_estimated")

function recover_endpoint(panel, run, record, model)
    ismissing(record) && return (; endpoint=missing, failure="draw_record_missing")
    endpoint = Refits.recover_paired_regional_endpoint(panel, run, record, model)
    if ismissing(endpoint)
        direction = model === :monotonic ? record["selected_monotonic_direction"] : "free"
        failure = direction == "unavailable" ? "monotonic_direction_unavailable" :
            get(record["fits"][string(model)][direction], "failure", "fit_unusable")
        return (; endpoint, failure)
    end
    return (; endpoint, failure="")
end

function model_calendar(location, row)
    location.id == row.id || throw(ArgumentError("fitting location order differs"))
    native = location.weeks
    # Retain the native opening week for the same outbreak calendar as the reports.
    selected = filter(w -> first(row.days) <= w.start_date <= w.end_date <= last(row.days), native)
    weeks = [GeographicWeek(w.start_date, w.end_date, w.days, w.denominator) for w in selected]
    starts = first.(getproperty.(weeks, :days))
    reported = map(selected) do week
        obs = Refits.weekly_observation(location, week)
        return ismissing(obs) ? missing : _outbreak_observed_activity(obs)
    end
    native_years = [w.source_week_year => first(w.days) for (i, w) in enumerate(native)
        if 2013 <= w.source_week_year <= 2017 &&
           (i == 1 || native[i - 1].source_week_year != w.source_week_year)]
    years = outbreak_years(starts, reported, native_years)
    return (; location.id, location.name, location.country_code, row.days, weeks, starts,
            day_one=first(row.days), reported, years)
end

function daily_climate(endpoint, i)
    row = endpoint.problem.panel[i]
    return Refits.m10_effect(view(endpoint.fit.weights, row.weights), row.features, endpoint.response)
end

function capped_climate(endpoint, i, point)
    row = endpoint.problem.panel[i]
    features = row.features
    climate = features.panel.rows[i]
    weights = view(endpoint.fit.weights, row.weights)
    common = view(weights, 1:features.shared)
    surface = features.surface isa LocationNetwork ?
        location_surface(features.surface, common, weights[features.shared + 1]) :
        x -> features.surface(common, x)
    centred(x) = surface(x) - endpoint.response.centre
    reference = (; temperature=point[1], humidity=point[2], log_effect=centred(point))
    return remove_hot_humid_rise(map(centred, climate.weather), first.(climate.weather),
                                 getindex.(climate.weather, 2), climate.shares; reference)
end

unavailable(status, failure="") = (; trajectory=missing, status, failure)

function run_scenario(simulate; missing_reason="scenario_unavailable")
    trajectory = try
        simulate()
    catch err
        failure = Refits.numerical_refit_error(err)
        if isnothing(failure) && err isa ArgumentError &&
                occursin(r"^reproduction on day \d+ must be finite$", err.msg)
            failure = err
        end
        isnothing(failure) && rethrow()
        return unavailable("simulation_failed", sprint(showerror, failure))
    end
    ismissing(trajectory) && return unavailable(missing_reason)
    all(series -> all(isfinite, series), (trajectory.susceptible_fraction,
        trajectory.effective_reproduction, trajectory.daily_reports, trajectory.daily_infections)) ||
        return unavailable("simulation_failed", "nonfinite trajectory")
    return (; trajectory, status="ok", failure="")
end

function scenario_trajectories(neural, monotonic, i, cap_point)
    endpoint = neural.endpoint
    ismissing(endpoint) && return NamedTuple{SCENARIOS}(
        ntuple(_ -> unavailable("neural_fit_unavailable", neural.failure), length(SCENARIOS)))
    row = endpoint.problem.panel[i]
    nuisance = endpoint.fit.locals[i]
    population = first(row.demo.population)
    initial = InitialState(Refits.opening_susceptible_fraction(nuisance) * population,
                           fill(exp(nuisance[3]) * population, Refits.HISTORY_DAYS))
    importation = Refits.IMPORTATION_FRACTION * population
    ascertainment = exp(nuisance[4])
    delay = Refits.training_is_japan(row) ? Refits.DELAYS.japan : Refits.DELAYS.us
    climate = daily_climate(endpoint, i)
    baseline = if isnothing(row.features.change)
        nuisance[1]
    else
        [d >= row.features.change ? nuisance[1] + endpoint.fit.weights[last(row.weights)] : nuisance[1]
         for d in eachindex(row.days)]
    end
    simulate(effect) = _second_outbreak_climate(Refits.MODEL, row.demo, initial, delay, baseline,
        effect; endpoint.waning, importation, ascertainment)

    fitted = run_scenario(() -> simulate(climate))
    no_climate = run_scenario(() -> simulate(zero.(climate)))
    monotonic_scenario = if ismissing(monotonic.endpoint)
        unavailable("monotonic_fit_unavailable", monotonic.failure)
    else
        run_scenario(() -> simulate(daily_climate(monotonic.endpoint, i)))
    end
    capped = ismissing(cap_point) ? unavailable("intermediate_weather_unsupported") :
        run_scenario(() -> simulate(capped_climate(endpoint, i, cap_point)))

    calibration_days = Dates.value((first(row.days) + Year(CALIBRATION_YEARS)) - first(row.days))
    fixed_susceptibility = if ismissing(fitted.trajectory)
        unavailable("fitted_trajectory_unavailable", fitted.status)
    elseif calibration_days > length(row.days)
        unavailable("calibration_window_unavailable")
    else
        run_scenario(; missing_reason="incidence_balance_unavailable") do
            _second_outbreak_fixed(Refits.MODEL, row.demo, initial, delay, fitted.trajectory,
                calibration_days; importation, ascertainment)
        end
    end
    return (; fitted, no_climate, monotonic=monotonic_scenario, capped, fixed_susceptibility)
end

const HEADERS = (;
    daily="location_id,scenario,date,effective_r,susceptible,r_lower,r_upper,s_lower,s_upper,available_draws",
    weekly="location_id,country_code,scenario,date,activity,lower,upper,available_draws",
    annual="location_id,country_code,scenario,year,start_date,end_date,count,lower,upper,available_draws",
    peaks="location_id,country_code,scenario,year,peak_number,date,height,lower_date,upper_date,lower_height,upper_height,available_draws",
    peak_date_pairs="location_id,country_code,scenario,year,draw,peak_number,fitted_status,fitted_date,scenario_status,scenario_date,date_change_days",
    scenarios="location_id,draw,scenario,status,reason,log_baseline_adjustment",
    locations="location_id,location_name")

csv_row(io, values...) = println(io, join(map(FigureThreeSupplement.csv_field, values), ','))
calendar_date(day_one, day) = ismissing(day) ? missing : day_one + Day(day - 1)
limits(interval) = ismissing(interval) ? (missing, missing) : interval

function location_series(io, calendar, neural, monotonic, i, cap_point, draw)
    results = scenario_trajectories(neural, monotonic, i, cap_point)
    series = map(SCENARIOS) do scenario
        (; trajectory, status, failure) = results[scenario]
        adjustment = ismissing(trajectory) ? missing : get(trajectory, :log_baseline_adjustment, missing)
        csv_row(io, calendar.id, draw, scenario, status, failure, adjustment)
        ismissing(trajectory) && return missing
        weekly = _second_outbreak_activity(trajectory, calendar.weeks, calendar.country_code)
        annual = seasonal_outbreaks(calendar.starts, weekly, calendar.years)
        return (; trajectory.effective_reproduction, trajectory.susceptible_fraction, weekly, annual)
    end
    return NamedTuple{SCENARIOS}(series)
end

function series_interval(draws, field, i)
    samples = [getproperty(d, field)[i] for d in skipmissing(draws)]
    values = collect(skipmissing(samples))
    return limits(_outbreak_refit_interval!(values, INTERVAL_LEVEL)), length(values)
end

function write_annual(files, calendar, scenario, points, refits)
    (; id, country_code, day_one, years) = calendar
    for (i, (year, days)) in enumerate(years)
        point = points[i]
        observed = [r[i] for r in skipmissing(refits) if !ismissing(r[i].count)]
        counts = [r.count for r in observed]
        count = ismissing(point) ? missing : point.count
        bounds = ismissing(days) ? (missing, missing) :
            calendar_date.(Ref(day_one), (first(days), last(days)))
        interval = limits(_outbreak_refit_interval!(counts, INTERVAL_LEVEL))
        csv_row(files.annual, id, country_code, scenario, year, bounds..., count, interval..., length(counts))
        highest = maximum(counts; init=coalesce(count, 0))
        for k in 1:highest
            found = [r.peaks[k] for r in observed if r.count >= k]
            dates = collect(skipmissing(getproperty.(found, :midpoint)))
            heights = collect(skipmissing(getproperty.(found, :height)))
            peak = !ismissing(count) && count >= k ? point.peaks[k] : missing
            date = ismissing(peak) ? missing : calendar_date(day_one, peak.midpoint)
            height = ismissing(peak) ? missing : peak.height
            dates_interval = limits(_outbreak_refit_interval!(dates, INTERVAL_LEVEL))
            heights_interval = limits(_outbreak_refit_interval!(heights, INTERVAL_LEVEL))
            csv_row(files.peaks, id, country_code, scenario, year, k, date, height,
                    calendar_date.(Ref(day_one), dates_interval)..., heights_interval..., length(found))
        end
    end
end

function write_location(files, calendar, point, draws)
    (; id, name, country_code, days, weeks, reported, starts, years) = calendar
    csv_row(files.locations, id, name)
    for (week, value) in zip(weeks, reported)
        csv_row(files.weekly, id, country_code, :reported, week.start_date + Day(3),
                value, missing, missing, missing)
    end
    reported_counts = seasonal_outbreaks(starts, reported, years)
    write_annual(files, calendar, :reported, reported_counts, [])
    for scenario in SCENARIOS
        central = point[scenario]
        samples = getindex.(draws, scenario)
        available = count(!ismissing, samples)
        if !ismissing(central) || available > 0
            for (i, day) in enumerate(days)
                day >= Date(2013, 1, 1) || continue
                r, s = ismissing(central) ? (missing, missing) :
                    (central.effective_reproduction[i], central.susceptible_fraction[i])
                r_interval, _ = series_interval(samples, :effective_reproduction, i)
                s_interval, _ = series_interval(samples, :susceptible_fraction, i)
                csv_row(files.daily, id, scenario, day, r, s, r_interval..., s_interval..., available)
            end
            for (i, week) in enumerate(weeks)
                activity = ismissing(central) ? missing : central.weekly[i]
                interval, n = series_interval(samples, :weekly, i)
                csv_row(files.weekly, id, country_code, scenario, week.start_date + Day(3),
                        activity, interval..., n)
            end
        end
        point_annual = ismissing(central) ? fill(missing, length(years)) : central.annual
        refit_annual = [series.annual for series in skipmissing(samples)]
        write_annual(files, calendar, scenario, point_annual, refit_annual)
    end
end

function write_supplement_rows(io, rows)
    position(io) == 0 && csv_row(io, keys(first(rows))...)
    for row in rows
        csv_row(io, values(row)...)
    end
end

function paired_peak_date(row, k, day_one)
    ismissing(row) && return :trajectory_unavailable, missing
    ismissing(row.count) && return :count_unavailable, missing
    k > row.count && return :absent, missing
    date = calendar_date(day_one, row.peaks[k].midpoint)
    return ismissing(date) ? (:date_unavailable, missing) : (:dated, date)
end

function write_peak_date_pairs(io, calendar, draws)
    (; id, country_code, day_one, years) = calendar
    for (i, (year, _)) in enumerate(years)
        annual = map(draws) do scenarios
            map(series -> ismissing(series) ? missing : series.annual[i], scenarios)
        end
        for scenario in SCENARIOS[2:end]
            # Keep the first two slots and any higher ordinal seen on either
            # side of this comparison, even in draws with unavailable counts.
            highest = maximum((coalesce(row.count, 0) for draw in annual
                               for row in skipmissing((draw.fitted, draw[scenario]))); init=2)
            for (j, draw) in enumerate(annual), k in 1:highest
                fitted_status, fitted_date = paired_peak_date(draw.fitted, k, day_one)
                scenario_status, scenario_date = paired_peak_date(draw[scenario], k, day_one)
                change = fitted_status === :dated && scenario_status === :dated ?
                    Dates.value(scenario_date - fitted_date) : missing
                csv_row(io, id, country_code, scenario, year, j, k, fitted_status, fitted_date,
                        scenario_status, scenario_date, change)
            end
        end
    end
end

function write_location_supplement(files, calendar, draws, neural_draws, monotonic_draws)
    (; id, day_one, years) = calendar
    seasons = Dict((id, year) => (; days, day_one) for (year, days) in years)
    refits = map(draws, neural_draws) do scenarios, neural
        ismissing(neural.endpoint) && return missing
        return Dict((id, year) => merge((; year), map(scenarios) do series
            ismissing(series) ? missing : series.annual[i]
        end) for (i, (year, _)) in enumerate(years))
    end
    monotonic_fit_failed = [ismissing(draw.endpoint) for draw in monotonic_draws]
    summary = FigureThreeSupplement.supplement_tables(refits, seasons;
        planned_draws=length(draws), monotonic_fit_failed, level=INTERVAL_LEVEL)
    write_supplement_rows(files.count_transitions, summary.transitions)
    write_supplement_rows(files.peak_intervals, summary.intervals)
    write_peak_date_pairs(files.peak_date_pairs, calendar, draws)
end

function export_model(directory, calendars, neural_point, monotonic_point, neural_draws,
                      monotonic_draws, cap_point)
    mkdir(directory)
    names = (keys(HEADERS)..., :count_transitions, :peak_intervals)
    files = NamedTuple{names}(map(name -> open(joinpath(directory, "$name.csv"), "w"), names))
    try
        for name in keys(HEADERS)
            println(files[name], HEADERS[name])
        end
        for (i, calendar) in enumerate(calendars)
            point = location_series(files.scenarios, calendar, neural_point, monotonic_point, i, cap_point, 0)
            draws = map(eachindex(neural_draws)) do j
                location_series(files.scenarios, calendar, neural_draws[j], monotonic_draws[j], i, cap_point, j)
            end
            write_location(files, calendar, point, draws)
            write_location_supplement(files, calendar, draws, neural_draws, monotonic_draws)
        end
    finally
        foreach(close, files)
    end
end

function draw_records(directory, draws)
    draws isa Integer && !(draws isa Bool) && draws > 0 ||
        throw(ArgumentError("expected a positive planned draw count"))
    return map(1:draws) do i
        path = joinpath(directory, "draws", "draw-$(lpad(i, 3, '0')).toml")
        isfile(path) || return (; record=missing, digest="")
        record = TOML.parsefile(path)
        record["draw"] == i || throw(ArgumentError("refit draw does not match its file index"))
        return (; record, digest=Refits.digest(path))
    end
end

function run_figure_three(bundle_dir, point_path, refits_dir, directory)
    started = now(UTC)
    ispath(directory) && throw(ArgumentError("choose a fresh Figure 3 output directory"))
    point = TOML.parsefile(point_path)
    run_path = joinpath(refits_dir, "run.toml")
    run = TOML.parsefile(run_path)
    for key in ("schema_version", "data_kind", "training_bounds", "locations", "week_starts")
        point[key] == run[key] || throw(ArgumentError("point fit and paired refits differ in $key"))
    end
    for key in POINT_FIT_SETTINGS
        point["settings"][key] == run["settings"][key] ||
            throw(ArgumentError("point fit and paired refits differ in $key"))
    end
    run["schema_version"] == 1 && run["data_kind"] in ("synthetic", "empirical") &&
        run["training_bounds"] == [Date(2013, 1, 1), Date(2017, 12, 31)] &&
        !run["settings"]["rainfall"] && run["settings"]["immunity_estimated"] ||
        throw(ArgumentError("expected the 2013–2017 temperature and humidity fit records"))
    for name in Refits.BUNDLE_INPUTS
        Refits.digest(joinpath(bundle_dir, name)) == point["inputs_sha256"][name] == run["inputs_sha256"][name] ||
            throw(ArgumentError("input bundle does not match both fit records for $name"))
    end
    bundle = Refits.read_m9_bundle(bundle_dir)
    bundle.data_kind == run["data_kind"] || throw(ArgumentError("different data kind in fitted bundle"))
    locations = Refits.available_locations(bundle)
    panel = Refits.m10_inputs(locations).panel
    getproperty.(panel, :id) == run["locations"] ||
        throw(ArgumentError("the fitted location list differs from the input panel"))
    all(starts == run["week_starts"][row.id] for (row, starts) in zip(panel, Refits.refit_week_starts(panel))) ||
        throw(ArgumentError("original fitting weeks are required"))
    calendars = model_calendar.(locations, panel)
    cap_point = (0, 0)
    coverage = _climate_coverage(getproperty.(panel, :climate), cap_point, 0.25, 14, 2)
    cap_point = coverage.supported ? cap_point : missing

    draws = draw_records(refits_dir, run["settings"]["draws"])
    monotonic_point = recover_endpoint(panel, point, point, :monotonic)
    monotonic_draws = [recover_endpoint(panel, run, draw.record, :monotonic) for draw in draws]
    mkpath(dirname(abspath(directory)))
    mkdir(directory)
    output_record = Dict{String,Any}("schema_version" => 1, "data_kind" => bundle.data_kind,
        "commit" => readchomp(`git -C $(Refits.ROOT) rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $(Refits.ROOT) status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "environment_sha256" => Refits.digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
        "command" => "julia --startup-file=no --project=environments/pilot-profile " *
            raw"scripts/m13_figure_three_scenarios.jl $M9_BUNDLE $MAIN_FITS $PAIRED_REFITS $SCENARIOS",
        "inputs_sha256" => Dict(name => run["inputs_sha256"][name] for name in Refits.BUNDLE_INPUTS),
        "point_fit_sha256" => Refits.digest(point_path), "refit_run_sha256" => Refits.digest(run_path),
        "refit_draw_sha256" => Dict(string(i) => draw.digest for (i, draw) in enumerate(draws) if !ismissing(draw.record)),
        "missing_draw_records" => findall(draw -> ismissing(draw.record), draws),
        "training_bounds" => run["training_bounds"], "locations" => run["locations"],
        "settings" => run["settings"], "interval_level" => float(INTERVAL_LEVEL),
        "cap_reference_supported" => coverage.supported, "cap_reference_weighted_days" => coverage.days,
        "cap_reference_temperature_c" => panel[1].scale[1].centre,
        "cap_reference_humidity_g_kg" => panel[1].scale[2].centre,
        "fixed_susceptibility_calibration_years" => CALIBRATION_YEARS, "started_at_utc" => started)
    output_path = joinpath(directory, "run.toml")
    Refits.write_refit_record(output_path, output_record)
    for model in MODELS
        neural_point = recover_endpoint(panel, point, point, model)
        neural_draws = [recover_endpoint(panel, run, draw.record, model) for draw in draws]
        export_model(joinpath(directory, string(model)), calendars, neural_point, monotonic_point,
                     neural_draws, monotonic_draws, cap_point)
    end
    output_record["finished_at_utc"] = now(UTC)
    Refits.write_refit_record(output_path, output_record)
    return nothing
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 ||
        error("Usage: m13_figure_three_scenarios.jl M9_BUNDLE MAIN_FITS.toml PAIRED_REFITS NEW_OUTPUT")
    M13FigureThreeScenarios.run_figure_three(ARGS...)
end
