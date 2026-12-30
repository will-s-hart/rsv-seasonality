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

@testset "Opening sensitivity starts at the saved physical state" begin
    nuisance = [log(1.8), 0.95, log(0.02), log(0.01)]
    parameters = Dict("baseline_reproduction_number" => exp(nuisance[1]),
                      "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                      "daily_prehistory_fraction" => exp(nuisance[3]),
                      "reporting_scale" => exp(nuisance[4]))
    restored = comparator_saved_local(parameters)
    @test restored ≈ nuisance
    @test restored[2] == LOCAL_UPPER[2]
    grid = comparator_opening_grid(restored[2], (0.0, 0.1, 1.0), LOCAL_LOWER[2], LOCAL_UPPER[2])
    @test grid ≈ [LOCAL_LOWER[2], 0.85, LOCAL_UPPER[2]]
end

@testset "Constant-transmission starts depend only on retained observations" begin
    days = Date(2013, 11, 25):Day(1):Date(2014, 1, 12)
    weeks = [i:i+6 for i in 1:7:length(days)]
    sites = SentinelSites(20, ReportingUnknown)
    counts = [1, 2, 3, 5, 8, 13, 8]
    observations = [JapanObservation(count, sites) for count in counts]
    rows = [Dict("week_start" => string(days[first(week)])) for week in weeks]
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    row = (; id="JP-01", days, weeks, observations, rows, demo, constants=zeros(length(weeks)),
           features=zeros(0, length(days)), weights=1:0)
    split = comparator_fold(row, 2014)
    changed_counts = copy(counts)
    changed_counts[split.held] .= 700
    changed = merge(row, (; observations=[JapanObservation(count, sites) for count in changed_counts]))
    lower = training_local_lower_bounds(COMPARATOR_R_FLOOR)
    original = (; weights=Float64[], shape=15.0, concentration=350.0,
                locals=[[log(1.8), 0.55, log(1e-4), -6.0]])
    retained = [comparator_training_row(row, split.kept)]
    search = comparator_constant_start(retained, original, lower)
    @test search.starts == comparator_constant_start(
        [comparator_training_row(changed, split.kept)], original, lower).starts
    decode = training_decoder(0, 1, true, true; reproduction_number_floor=COMPARATOR_R_FLOOR)
    objective(z) = training_objective(retained, decode(z), true; waning=COMPARATOR_WANING)
    @test objective(last(search.starts)) <= objective(first(search.starts)) + COMPARATOR_SCORE_TOLERANCE
end

@testset "Paired comparator log scores use the same omitted weeks" begin
    sites = SentinelSites(20, ReportingUnknown)
    row = (; id="JP-01", weeks=[1:7, 8:14], observations=[JapanObservation(2, sites), JapanObservation(4, sites)],
           rows=[Dict("week_start" => date) for date in ("2013-12-23", "2013-12-30")])
    prediction(masses) = (; means=[2.0, 2.0], logmasses=masses, converged=true)
    scores, weekly = IOBuffer(), IOBuffer()
    write_constant_refit_rows(scores, weekly, [row], 2014, [(; kept=[1], held=[2])],
                              [prediction([-300.0, -5.0])], [prediction([-200.0, -2.0])],
                              [prediction([-100.0, -6.0])], false)
    @test chomp(String(take!(scores))) == "2014,JP-01,1,-6.0,1.0,4.0,true,false"
    @test occursin("2014,JP-01,2013-12-30,true,", String(take!(weekly)))
end
