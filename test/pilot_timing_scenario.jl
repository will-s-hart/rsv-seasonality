using Test
include("../scripts/pilot_timing_scenario.jl")

@testset "Calendar timing summaries" begin
    days = Date(2017, 1, 1):Day(1):Date(2017, 1, 15)
    infections = zeros(length(days))
    infections[[1, 15]] .= 10
    ties = timing_window_summary(days, infections)
    @test ties == (median_date=days[1], peak_date=days[4], near_peak_first=days[4],
                   near_peak_last=days[12], near_peak_days=2)
    infections[15] = 9.91
    @test timing_window_summary(days, infections).near_peak_days == 2
    infections[15] = 9.89
    @test timing_window_summary(days, infections).near_peak_days == 1
    @test_throws ArgumentError timing_window_summary(days, zeros(length(days)))
end

@testset "Synthetic fixed-weather timing scenario" begin
    id = "JP-01"
    days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
    function fixture_weather(date)
        phase = (dayofyear(Date(2000, month(date), day(date))) - 120) / 366
        return (12 + 7cospi(2phase), 6 + 2cospi(2phase))
    end
    weather = Dict(date => fixture_weather(date) for date in days)
    for year in 2013:2016
        # Two occupied cells whose joint midpoint is in an empty local cell.
        weather[Date(year, 7, 1)] = isodd(year) ? (10, 8) : (20, 10)
    end
    weather[Date(2017, 7, 1)] = (10, 8)
    weather[Date(2017, 7, 2)] = (24, 11)
    for date in Date(2017, 8, 15):Day(1):Date(2017, 10, 15)
        weather[date] = fixture_weather(date + Day(21))
    end
    demo = constant_demography(100_000.0, length(days); births_per_day=4)
    fit = Dict("weights" => [-0.12, -0.09], "log_intercept" => log(1.25),
               "opening_susceptible_fraction" => 0.65, "daily_prehistory_fraction" => 1e-5,
               "reporting_scale" => 0.01)
    centre, scale = [12, 6], [5, 2]
    comparison = pilot_timing_scenario(id, weather, demo, fit, centre, scale)
    @test comparison.days == TUNING_PERIOD
    actual, profile = comparison.measured, comparison.profile
    @test actual.opening_state == profile.opening_state
    @test actual.infections != profile.infections
    july = findfirst(date -> date == Date(2017, 7, 1), comparison.days)
    @test actual.supported[july] && !profile.supported[july]
    @test !actual.supported[july+1] && profile.supported[july+1]

    # Match #477's independent construction of the profile in fitted coordinates.
    standardized = seasonal_weather_profile(weather, centre, scale)
    at_timing = findall(in(TUNING_PERIOD), days)
    features = (Geo.weather_matrix(weather, days) .- centre) ./ scale
    for i in at_timing
        features[:, i] = standardized[(month(days[i]), day(days[i]))]
    end
    expected = training_reports(fit["weights"], features, demo, MODEL, DELAYS.japan;
        intercept=fit["log_intercept"], susceptible_fraction=fit["opening_susceptible_fraction"],
        prehistory_daily_fraction=fit["daily_prehistory_fraction"], log_reporting=log(fit["reporting_scale"]),
        waning=WANING, importation_fraction=IMPORTATION_FRACTION, prehistory_days=HISTORY_DAYS)
    @test profile.infections ≈ daily_infections(expected.trajectory)[at_timing]
    @test comparison.actual_minus_profile_days == (median=45, peak=-1)

    raw_profile = seasonal_weather_profile(weather, [0, 0], [1, 1])
    for date in TUNING_PERIOD
        weather[date] = Tuple(raw_profile[(month(date), day(date))])
    end
    repeated = pilot_timing_scenario(id, weather, demo, fit, centre, scale)
    @test repeated.measured == repeated.profile
    @test repeated.actual_minus_profile_days == (median=0, peak=0)

    mktempdir() do output
        write_pilot_timing_results(output, [(; id, comparison)])
        summary = readlines(joinpath(output, "timing.csv"))
        @test length(summary) == 3
        @test summary[2] == "JP-01,historical," * join((values(actual.summary)..., 1, 45, -1), ',')
        @test summary[3] == "JP-01,profile," * join((values(profile.summary)..., 1, 45, -1), ',')
        daily = readlines(joinpath(output, "daily.csv"))
        @test length(daily) == length(TUNING_PERIOD) + 1
        @test daily[july+1] == join((id, TUNING_PERIOD[july], actual.infections[july],
                                    profile.infections[july], true, false), ',')
        @test daily[end] == join((id, last(TUNING_PERIOD), actual.infections[end],
                                 profile.infections[end], actual.supported[end], profile.supported[end]), ',')
    end

    if abspath(PROGRAM_FILE) == @__FILE__
        println("Synthetic fixture")
        csv(stdout, "arm", keys(actual.summary)..., "days_outside_local_cells")
        for (label, arm) in pairs((; measured=actual, profile))
            csv(stdout, label, values(arm.summary)..., count(!, arm.supported))
        end
        println("Actual minus profile (days) ", comparison.actual_minus_profile_days)
    end
end
