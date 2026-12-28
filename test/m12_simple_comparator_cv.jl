using Test
include("../scripts/m12_simple_comparator_cv.jl")

@testset "Comparator folds keep native weeks and mask omitted observations" begin
    days = Date(2013, 12, 23):Day(1):Date(2014, 1, 12)
    weeks = [1:7, 8:14, 15:21]
    observations = [JapanObservation(y, SentinelSites(n, ReportingUnknown))
                    for (y, n) in ((3, 10), (700, 26), (7, 12))]
    rows = [Dict("week_start" => string(days[first(week)]), "strict_period" => "train") for week in weeks]
    row = (; id="JP-01", days, weeks, observations, rows, constants=[0.1, 0.2, 0.3])

    # The week opening on 30 December belongs to its midpoint year, 2014.
    first_fold = comparator_fold(row, 2013)
    second_fold = comparator_fold(row, 2014)
    @test first_fold.held == [1]
    @test second_fold.held == [2, 3]
    @test first_fold.kept == second_fold.held
    training = comparator_training_row(row, second_fold.kept)
    @test training.days === row.days
    @test training.weeks == [1:7]
    @test training.observations == observations[1:1]
    @test training.rows == rows[1:1]
    @test training.constants == [0.1]
    calendar = calendar_training_row(row, second_fold.kept)
    @test calendar.observations == training.observations
    @test calendar.constants == training.constants
    @test calendar_intercept(calendar.observations) ≈ log(3 / 10)
end

@testset "Reported counts use the fitted observation mean" begin
    japan = JapanObservation(3, SentinelSites(10, ReportingUnknown))
    us = USObservation(PCR, 12, ReportedTests(PCR, 30))
    @test comparator_calendar_expectation(japan, log(2.0)) ≈ 20.0
    @test comparator_calendar_expectation(us, 0.0) ≈ 15.0
    @test comparator_renewal_expectation(japan, 20.0) == 20.0
    @test comparator_renewal_expectation(us, 10.0) ≈ 7.5
end

@testset "Only inward-pointing bounds are reset for a retry" begin
    fit = (z=[0.6, -85.0, 2.0, 65.0], weights=[0.6])
    diagnostics = Dict("bound_diagnostics" => [
        Dict("status" => "saturated_transform"),
        Dict("status" => "interior"),
        Dict("status" => "active_bound"),
    ])
    @test comparator_unsaturate(fit, diagnostics, 3.0) == [0.6, -3.0, 2.0, 65.0]
    @test fit.z == [0.6, -85.0, 2.0, 65.0]
end
