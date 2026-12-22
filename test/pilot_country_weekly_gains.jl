module PilotCountryWeeklyGainTests

using Test
include("../scripts/pilot_country_weekly_gains.jl")

@testset "Pair native weeks and group deltas by midpoint" begin
    days = Date(2013, 2, 25):Day(1):Date(2013, 9, 8)
    starts = Date.(["2013-02-25", "2013-05-27", "2013-06-03", "2013-09-02"])
    indices = Dates.value.(starts .- first(days)) .+ 1
    weeks = [i:i+6 for i in indices]
    id = "JP-01"
    demography = constant_demography(100_000.0, length(days); births_per_day=5)
    features = [sin(i / (9 + j)) for j in 1:2, i in eachindex(days)]
    observations = [JapanObservation(2 + 3i, SentinelSites(10 + i, ReportingUnknown)) for i in 1:4]
    row = (; id, days, weeks, features, observations, demo=demography, weights=1:2)

    nuisance = [log(1.5), 0.55, log(1e-4), -6.0]
    weights = [0.3, -0.4]
    local_fit = Dict("weights" => weights, "log_intercept" => nuisance[1],
                     "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                     "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]))
    unrestricted = Dict("locations" => Dict(id => local_fit), "japan_nb2_shape" => 4.0, "pcr_concentration" => 80.0)
    equality = merge(unrestricted, Dict("japan_nb2_shape" => 3.0))
    record = Dict("japan_law" => "nb2_offset")

    paired = country_weekly_gains(row, unrestricted, equality, record)
    @test getproperty.(paired, :week_start) == starts
    @test getproperty.(paired, :week_end) == starts .+ Day(6)
    @test getproperty.(paired, :midpoint) == starts .+ Day(3)
    @test Tuple(getproperty.(paired, :season)) == COUNTRY_GAIN_SEASONS

    means, _ = fit_expected_reports(row, weights, nuisance, true)
    for (week, observation, mean) in zip(paired, observations, means)
        @test week.unrestricted ≈ observation_loglikelihood(observation, NB2(mean, 4.0))
        @test week.equality ≈ observation_loglikelihood(observation, NB2(mean, 3.0))
        @test week.gain ≈ week.unrestricted - week.equality
    end
    summary = country_gain_summary(paired, id, "all")
    @test summary.weeks == 4
    @test summary.gain ≈ summary.unrestricted - summary.equality
    @test summary.gain_per_week ≈ summary.gain / 4
    @test summary.improved_weeks == count(week -> week.unrestricted > week.equality, paired)
end

end
