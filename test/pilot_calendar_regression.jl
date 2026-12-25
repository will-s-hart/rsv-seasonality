using Test
include("../scripts/pilot_calendar_regression.jl")

@testset "Calendar design uses the midpoint year" begin
    @test collect(calendar_basis(Date(2015, 12, 29))) ≈
          [1.0, sinpi(1 / 366), cospi(1 / 366), sinpi(2 / 366), cospi(2 / 366)]
end

@testset "Calendar starts and likelihood" begin
    sites = [JapanObservation(y, SentinelSites(n, ReportingUnknown)) for (y, n) in ((8, 11), (2, 12), (0, 9))]
    tests = [USObservation(PCR, y, ReportedTests(PCR, n)) for (y, n) in ((12, 36), (3, 53), (0, 41))]
    basis = calendar_basis.(Date(2016, 2, 27):Week(1):Date(2016, 3, 12))
    mixed = (id="JP-01", observations=sites, constants=zeros(3),
             rows=[Dict("strict_period" => period, "week_start" => week)
                   for (period, week) in zip(("train", "train", "tune"),
                                             ("2016-02-27", "2016-03-05", "2017-02-27"))])
    training = calendar_training_row(mixed)
    @test training.observations == sites[1:2]
    @test training.basis == basis[1:2]
    for (id, observations, intercept, initial_dispersion) in
            (("JP-01", sites, log(10 / 32), 15.0), ("hhs1", tests, log(15 / 115), 350.0))
        constants = map(observations) do obs
            obs isa JapanObservation && return 0.0
            return observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
        end
        panel = [(; id, observations, basis, constants)]
        starts = calendar_initial_points(panel, initial_dispersion)
        @test length(starts) == CALENDAR_STARTS
        @test starts[1][1:5] ≈ [intercept, 0, 0, 0, 0]
        rng = Xoshiro(SEED)
        @test starts[2][1:5] ≈ starts[1][1:5] + CALENDAR_JITTER * randn(rng, 5)
        @test all(z -> z[end] == starts[1][end], starts)

        start = starts[2]
        objective(z) = calendar_objective(panel, calendar_coefficients(z), exp(z[end]))
        weights = view(start, 1:5)
        exact = sum(calendar_logmass(obs, dot(weights, terms), exp(start[end]))
                    for (obs, terms) in zip(observations, basis))
        @test objective(start) ≈ -exact atol=1e-10
        gradient = ForwardDiff.gradient(objective, start)
        finite_difference = map(eachindex(start)) do i
            plus, minus = copy(start), copy(start)
            plus[i] += 1e-5
            minus[i] -= 1e-5
            (objective(plus) - objective(minus)) / 2e-5
        end
        @test gradient ≈ finite_difference atol=1e-7 rtol=1e-5
    end
end
