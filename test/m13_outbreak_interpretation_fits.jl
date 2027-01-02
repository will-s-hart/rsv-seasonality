module TestM13OutbreakInterpretationFits

using Test

include("../scripts/m10_synthetic.jl")
include("../scripts/m13_outbreak_interpretation.jl")
include("../scripts/m13_outbreak_interpretation_fits.jl")
using .M13OutbreakInterpretation
using .M13OutbreakInterpretation.M9FittingInputs: NativeWeek
using .M13OutbreakInterpretation.M9FittingInputs.M9BundleFormat: native_week_starts

@testset "Native weekly activity from separate primary model fits" begin
    rows = monotonic_example(; locations=2, prefectures=1, through=Date(2017, 12, 31))
    jp, us = rows
    native_weeks = Dict(r.id => [NativeWeek(start, start + Day(6), (7i - 6):(7i),
        year(start + Day(3)), missing, i == 1 ? missing : 1, training_is_japan(r) ? 20 : 800,
        missing, "mock", missing) for (i, start) in enumerate(native_week_starts(r.country_code))]
        for r in rows)
    # One US week has no observation but known exposure. The following week
    # lacks both. Keep them out of the fit but in the reference surveillance.
    native_weeks[us.id][2] = NativeWeek(us.days[8], us.days[14], 8:14, 2013, missing,
                                        missing, 800, missing, "mock", missing)
    native_weeks[us.id][3] = NativeWeek(us.days[15], us.days[21], 15:21, 2013, missing,
                                        missing, missing, missing, "mock", missing)
    us = (; us..., weeks=us.weeks[3:end], observations=us.observations[3:end],
           constants=us.constants[3:end])
    rows = [jp, us]
    reference = outbreak_reference(rows, native_weeks)
    expected_keys = Set(key for site in reference.sites for (key, n) in zip(site.keys, site.denominators)
                        if !ismissing(n))
    for (model, direction) in ((:unconstrained, :free), (:monotonic, :decreasing))
        problem = m10_problem(rows, ClimateNetwork(2; direction); immunity_days=300)
        fit = problem.decode(only(m10_starts(problem; starts=1)))
        result = (; fit, problem.settings.waning, diagnostics=Dict("converged" => true))
        series = figure_two_weekly_activity(reference, problem, result; model)
        @test Set(keys(series)) == expected_keys
        @test length(series) == 521
        @test haskey(series, (jp.id, jp.days[1], jp.days[7]))
        @test haskey(series, (us.id, us.days[8], us.days[14]))
        @test !haskey(series, (us.id, us.days[15], us.days[21]))
        for (i, row) in enumerate(problem.panel)
            means, _ = fit_expected_reports(row, fit.weights, fit.locals[i], problem.offset; result.waning)
            expected = [obs isa JapanObservation ? mean / obs.sites.network_sites :
                        conditional_test_positivity(mean, obs.denominator.tests)
                        for (obs, mean) in zip(row.observations, means)]
            actual = [series[(row.id, row.days[first(w)], row.days[last(w)])] for w in row.weeks]
            @test actual ≈ expected
        end
        wrong = model === :monotonic ? :unconstrained : :monotonic
        @test_throws ArgumentError figure_two_weekly_activity(reference, problem, result; model=wrong)
        failed = (; result..., diagnostics=Dict("converged" => false))
        @test ismissing(figure_two_weekly_activity(reference, problem, failed; model))
        @test ismissing(figure_two_weekly_activity(reference, missing, missing; model))
    end
end

end # module
