using Dates
using Random
using RSVSeasonality
using Test

include("../scripts/m12_climate_fit_agreement.jl")
using .M12ClimateFitAgreement: compare_climate_fits

@testset "D16 selection and paired coverage" begin
    jp, us = "prefecture", "region"
    date = Date(2017, 1, 2)
    weeks = [(jp, date), (us, date - Day(1))]
    days = [(jp, date), (jp, date + Day(1)), (us, date)]
    function candidate(id, ll, effects=[0.1, -0.2, 0.4]; qualified=true)
        return (; id, qualified, weekly_loglikelihood=Dict(zip(weeks, ll)),
                centred_log_effect=Dict(zip(days, effects)))
    end

    best = candidate("best", [-5.0, -5.0])
    boundary = candidate("boundary", [-5.0, -6.92], [0.6, NaN, -0.3])
    outside = candidate("outside", [-5.0, -6.921])
    failed = candidate("failed", [-1.0, -1.0]; qualified=false)
    smoothed = candidate("regular", [-3.0, -4.0], [-0.5, 0.1, 0.3])
    result = compare_climate_fits(weeks, days, [outside, failed, boundary, best]; smoothed)
    @test result.best_loglikelihood == -10.0
    @test result.expected_weeks == 2
    @test result.expected_weather_days == 3
    @test result.attempted_starts == 4
    @test result.ranked_starts == 3
    @test result.near_best_starts == 2
    @test result.qualified_scores_complete
    @test result.unqualified_higher_likelihood
    @test [row.id for row in result.fits if row.near_best] == ["boundary", "best"]
    @test only(row for row in result.fits if row.id == "failed").loglikelihood == -2.0
    @test only(row for row in result.fits if row.id == "boundary").available_days == 2
    @test only(row for row in result.fits if row.role == :smoothed).loglikelihood == -7.0
    plotted = collect(result.trajectories)
    @test length(plotted) == 9
    @test [(row.location, row.date) for row in plotted if row.fit_id == "boundary"] == days
    @test isequal([row.centred_log_effect for row in plotted if row.fit_id == "boundary"],
                  [0.6, missing, -0.3])
    daily = collect(result.daily_spreads)
    @test daily[1].spread ≈ 0.5
    @test daily[2].available_starts == 1
    @test ismissing(daily[2].spread)
    @test daily[3].spread ≈ 0.7

    missing_week = candidate("missing week", [-1.0])
    nonfinite = candidate("nonfinite", [-1.0, -Inf])
    wrong_week = candidate("wrong week", [-1.0])
    wrong_week.weekly_loglikelihood[(us, date)] = -1.0
    result = compare_climate_fits(weeks, days, [best, boundary, missing_week, nonfinite, wrong_week])
    @test result.near_best_starts == 2
    @test !result.qualified_scores_complete
    @test all(row -> ismissing(row.loglikelihood), result.fits[3:end])
    @test getproperty.(result.fits[3:end], :scored_weeks) == [1, 1, 1]
    @test getproperty.(result.fits[3:end], :extra_weeks) == [0, 0, 1]
    @test all(row -> ismissing(row.spread), result.daily_spreads)

    one = compare_climate_fits(weeks, days, [best, outside]; smoothed)
    @test one.near_best_starts == 1
    @test !one.unqualified_higher_likelihood
    @test all(row -> ismissing(row.spread), one.daily_spreads)
    none = compare_climate_fits(weeks, days, [failed])
    @test ismissing(none.best_loglikelihood)
    @test isempty(collect(none.trajectories))
    @test all(row -> row.available_starts == 0 && ismissing(row.spread), none.daily_spreads)
    @test compare_climate_fits(weeks, days, []).attempted_starts == 0
    @test_throws ArgumentError compare_climate_fits([weeks; weeks], days, [best])
    @test_throws ArgumentError compare_climate_fits(weeks, days, [best, best])

    exact_best = candidate("exact best", [-5 // 1, -5 // 1])
    exact_boundary = candidate("exact boundary", [-5 // 1, -692 // 100])
    @test compare_climate_fits(weeks, days, [exact_best, exact_boundary]).near_best_starts == 2
end

@testset "Synthetic surveillance with supplied climate responses" begin
    location = "synthetic prefecture"
    dates = Date(2017, 1, 2):Day(1):Date(2017, 1, 29)
    days = [(location, date) for date in dates]
    weeks = [(location, dates[w]) for w in 1:7:length(dates)]
    week_ranges = [w:(w + 6) for w in 1:7:length(dates)]
    temperature = [12 + 8 * sinpi(d / 7) for d in eachindex(dates)]
    weather = (; id=location, temperature_c=temperature,
               specific_humidity_g_kg=2 .+ 0.4 .* temperature, population_share=ones(length(dates)))
    panel = prepare_climate_panel((loc, date) -> true, [(; id=location, dates, members=[weather])])
    delay = DiscreteDelay([1]; first_lag=2)
    model = RenewalModel(DiscreteDelay([1]; first_lag=3), DiscreteDelay([1]; first_lag=7))
    demography = constant_demography(100_000, length(dates))
    initial = InitialState(80_000, fill(4, 7))
    sites, shape = SentinelSites(4, ReportingUnknown), 12
    function expected_counts(effects)
        trajectory = simulate_renewal(model, log(1.25) .+ effects, demography, initial;
                                      waning=1 / 300, importation=0.2)
        return expected_weekly_reports(trajectory, delay, week_ranges; ascertainment=0.12 * 4)
    end
    rng = Xoshiro(12)
    neutral = expected_counts(zeros(length(dates)))
    observed = [JapanObservation(sample_reports(rng, NB2(mu, shape)), sites) for mu in neutral]
    function exported_candidate(id, surface)
        effects = regional_climate_effects(surface, panel).effects[location]
        predicted = expected_counts(effects)
        terms = [observation_loglikelihood(obs, NB2(mu, shape)) for (obs, mu) in zip(observed, predicted)]
        return (; fit=(; id, qualified=true, weekly_loglikelihood=Dict(zip(weeks, terms)),
                       centred_log_effect=Dict(zip(days, effects))), predicted)
    end

    rising = exported_candidate("rising", (id, x) -> 0.22 * tanh(x[1]))
    trough = exported_candidate("trough", (id, x) -> 0.22 * (tanh(x[1] - 0.7) - tanh(x[1] + 0.7)))
    smooth = exported_candidate("smooth", (id, x) -> 0.03 * tanh(x[1]))
    result = compare_climate_fits(weeks, days, [rising.fit, trough.fit]; smoothed=smooth.fit)
    @test result.near_best_starts == 2
    widest = argmax(row -> row.spread, result.daily_spreads)
    @test widest.spread > 0.25
    @test abs(sum(values(rising.fit.centred_log_effect))) < 1e-12
    @test abs(sum(values(trough.fit.centred_log_effect))) < 1e-12
    rounded_counts(prediction) = Tuple(round.(prediction.predicted; digits=1))
    widest_effects = Tuple(row.centred_log_effect for row in result.trajectories
                           if row.date == widest.date)
    @info "Synthetic weekly sentinel surveillance" observed=Tuple(getproperty.(observed, :cases)) rising=rounded_counts(rising) trough=rounded_counts(trough) smooth=rounded_counts(smooth)
    @info "Synthetic candidate comparison" fits=result.fits widest widest_effects
end
