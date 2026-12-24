# Paired 2017 modeled infection trajectories for the weather comparison in #477.
include("pilot_temporal_seasonal_profile.jl")
include("pilot_mixed_weather_cells.jl")

function timing_window_summary(days, infections)
    length(days) == length(infections) >= 7 ||
        throw(ArgumentError("timing summaries need at least seven matched days"))
    accumulated = cumsum(infections)
    total = last(accumulated)
    isfinite(total) && total > 0 || throw(ArgumentError("expected a positive finite infection total"))
    median_date = days[searchsortedfirst(accumulated, total / 2)]

    # Use only full windows inside the calendar year. The date is the centre day.
    centres = days[4:end-3]
    weekly_mean = [sum(view(infections, i-3:i+3)) / 7 for i in 4:length(days)-3]
    peak, peak_index = findmax(weekly_mean)
    near_peak = centres[weekly_mean .>= peak - peak / 100]
    return (; median_date, peak_date=centres[peak_index],
            near_peak_first=first(near_peak), near_peak_last=last(near_peak),
            near_peak_days=length(near_peak))
end

function timing_switch_state(trajectory, switch)
    history = view(trajectory.infection_history, 1:trajectory.prehistory_days+switch-1)
    return (history, trajectory.susceptible[switch], trajectory.infected[switch],
            trajectory.recovered[switch])
end

"""
    pilot_timing_scenario(id, series, demography, local_fit, centre, scale)

Compare historical and mean-profile forcing in calendar 2017, at one location,
using a fixed zero-lag shared linear fit. Supply raw daily weather from the
native opening through 2017, aligned daily demography, the saved location
parameters and the pooled training weather mean and scale. Both arms use the
same actual weather and fitted state through 2016. The result gives 2017
modeled infections, daily local weather support flags, and timing summaries.
"""
function pilot_timing_scenario(id, series, demography, local_fit, centre, scale)
    id in IDS || throw(ArgumentError("unknown pilot location: $id"))
    length(centre) == length(scale) == length(local_fit["weights"]) == 2 && all(>(0), scale) ||
        throw(ArgumentError("expected two linear weights and a two-coordinate weather reference"))
    days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
    switch = length(days) - length(TUNING_PERIOD) + 1
    at_timing = switch:length(days)
    actual = Geo.weather_matrix(series, days)
    # Compute the mean in physical units for cell membership. Applying the
    # saved affine scaling afterwards gives the same means as in #477.
    profile = seasonal_weather_profile(series, [0, 0], [1, 1])
    profile_columns = [profile[(month(date), day(date))] for date in TUNING_PERIOD]
    seasonal = hcat(view(actual, :, 1:switch-1), profile_columns...)
    occupied = Set(weather_cell(point...) for point in eachcol(Geo.weather_matrix(series, Geo.REFERENCE)))
    centre = reshape(centre, 2, 1)
    scale = reshape(scale, 2, 1)

    function propagate(weather)
        features = (weather .- centre) ./ scale
        delay = Geo.is_japan(id) ? DELAYS.japan : DELAYS.us
        result = training_reports(local_fit["weights"], features, demography, MODEL, delay;
                                  intercept=local_fit["log_intercept"],
                                  susceptible_fraction=local_fit["opening_susceptible_fraction"],
                                  prehistory_daily_fraction=local_fit["daily_prehistory_fraction"],
                                  log_reporting=log(local_fit["reporting_scale"]), waning=WANING,
                                  importation_fraction=IMPORTATION_FRACTION, prehistory_days=HISTORY_DAYS)
        trajectory = result.trajectory
        population_balance_error(trajectory, demography) < 1e-10 || error("Population balance failed for $id")
        infections = daily_infections(trajectory)[at_timing]
        supported = [weather_cell(weather[:, i]...) in occupied for i in at_timing]
        return (; infections, supported, summary=timing_window_summary(TUNING_PERIOD, infections),
                opening_state=timing_switch_state(trajectory, switch))
    end

    measured = propagate(actual)
    profile_arm = propagate(seasonal)
    measured.opening_state == profile_arm.opening_state || error("Unmatched state entering 2017 for $id")
    a, b = measured.summary, profile_arm.summary
    return (; days=TUNING_PERIOD, measured, profile=profile_arm,
            actual_minus_profile_days=(; median=Dates.value(a.median_date - b.median_date),
                                        peak=Dates.value(a.peak_date - b.peak_date)))
end

function write_pilot_timing_results(directory, comparisons)
    open(joinpath(directory, "timing.csv"), "w") do io
        csv(io, "location_id", "arm", "median_date", "peak_date", "near_peak_first",
            "near_peak_last", "near_peak_days", "days_outside_local_cells",
            "median_actual_minus_profile_days", "peak_actual_minus_profile_days")
        for (; id, comparison) in comparisons
            shifts = comparison.actual_minus_profile_days
            for (arm, result) in (("historical", comparison.measured), ("profile", comparison.profile))
                csv(io, id, arm, values(result.summary)..., count(!, result.supported),
                    shifts.median, shifts.peak)
            end
        end
    end
    open(joinpath(directory, "daily.csv"), "w") do io
        csv(io, "location_id", "date", "historical_infections", "profile_infections",
            "historical_in_local_cells", "profile_in_local_cells")
        for (; id, comparison) in comparisons
            for i in eachindex(comparison.days)
                csv(io, id, comparison.days[i], comparison.measured.infections[i],
                    comparison.profile.infections[i], comparison.measured.supported[i],
                    comparison.profile.supported[i])
            end
        end
    end
end

function run_pilot_timing_scenario(demography, weather_path, output)
    ispath(output) && throw(ArgumentError("choose a new timing output directory"))
    started_at = now(UTC)
    commit = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))

    # The M5 mean-profile recipe identifies the same committed primary linear fit.
    (; secondary, training) = read_seasonal_profile_config(
        joinpath(ROOT, "configs", "m5", "seasonal-profile-linear-temporal.toml"))
    fit_dir = joinpath(ROOT, "data", "pilots", "m5-blind", "fits", "temporal", "linear")
    run_pin = secondary.config["primary_run_sha256"]
    parameters_pin = secondary.config["primary_parameters_sha256"]
    fit_record = TOML.parse(read_prediction_pinned(joinpath(fit_dir, "run.toml"), run_pin))
    parameters = TOML.parse(read_prediction_pinned(joinpath(fit_dir, "parameters.toml"), parameters_pin))
    check_pilot_tuning_fit(fit_dir, fit_record, parameters; expected_config=training)
    fit_record["run_configuration_sha256"] == training.sha256 &&
        fit_record["weather_sha256"] == Geo.REGIONAL_SHA ||
        throw(ArgumentError("the primary fit must match the pinned linear-temporal recipe and weather"))
    weather = Geo.read_weather(weather_path)
    comparisons = map(IDS) do id
        days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
        daily = pilot_daily_demography(id, days, demography)
        daily.demography_sha256 == fit_record["demography_sha256"][id] ||
            throw(ArgumentError("demography differs from the primary linear fit for $id"))
        comparison = pilot_timing_scenario(id, weather[id], daily.demo, parameters["locations"][id],
                                           fit_record["weather_mean"], fit_record["weather_sd"])
        return (; id, comparison)
    end

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "timing"))
        write_pilot_timing_results(result, comparisons)
        record = Dict(
            "commit" => commit, "tracked_changes" => tracked_changes,
            "julia" => string(VERSION), "synthetic" => false,
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
            "julia_threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
            "fit_run_sha256" => run_pin, "fit_parameters_sha256" => parameters_pin,
            "weather_sha256" => Geo.REGIONAL_SHA, "demography_sha256" => fit_record["demography_sha256"],
            "training_bounds" => fit_record["training_bounds"],
            "run_configuration" => training.config, "run_configuration_sha256" => training.sha256,
            "timing_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "native_opening_dates" => Dict(id => string(Geo.opening(id)) for id in IDS),
            "arms" => ["historical", "calendar_day_mean_2013_2016"],
            "peak_window_days" => 7, "near_peak_fraction" => 0.99,
            "local_weather_cell_widths" => [2, 1],
            "starts" => 0, "seeds" => Int[],
            "timing_sha256" => digest(joinpath(result, "timing.csv")),
            "daily_sha256" => digest(joinpath(result, "daily.csv")),
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("usage: pilot_timing_scenario.jl DEMOGRAPHY_DIR REGIONAL_WEATHER NEW_OUTPUT")
    BLAS.set_num_threads(1)
    println(run_pilot_timing_scenario(ARGS...))
end
