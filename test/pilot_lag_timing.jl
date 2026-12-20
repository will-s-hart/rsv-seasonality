module PilotLagTimingTests
using Test
include(joinpath(@__DIR__, "..", "scripts", "pilot_lag_timing.jl"))

@testset "Weather lag and reporting delay on the same observations" begin
    data = timing_fixture("report", 1)
    (; panel, weather, ref) = data
    @test sum(length(r.weeks) for r in panel) == 1038
    @test_throws ArgumentError timing_panel(panel, weather, ref, "unknown")
    baseline, lagged, delayed = [timing_panel(panel, weather, ref, t) for t in TIMINGS]
    for (original, base, lag, later) in zip(panel, baseline, lagged, delayed)
        @test base.standardised_weather == later.standardised_weather == original.standardised_weather
        @test lag.standardised_weather[:, 8:end] == base.standardised_weather[:, 1:end-7]
        @test lag.weeks == base.weeks == original.weeks
        @test first(first(later.weeks)) == 1
        @test first.(later.weeks) .+ 7 == first.(original.weeks)
        @test lag.observations === later.observations === original.observations
        @test lag.rows === later.rows === original.rows
        @test length(recovery_training_row(original).weeks) == (Geo.is_japan(base.id) ? 207 : 208)
        delay = Geo.is_japan(base.id) ? DELAYS.japan : DELAYS.us
        direct = DiscreteDelay(delay.mass; first_lag=delay.first_lag + 7)
        nuisance = [log(1.8), 0.45, log(1e-5), -5.0]
        row = only(timing_model([later], "shared_neural", ref.standardised))
        expected, trajectory = fit_expected_reports(row, vec(TIMING_TEACHER), nuisance, true)
        totals = expected_weekly_reports(trajectory, direct, original.weeks; ascertainment=exp(nuisance[4]))
        Geo.is_japan(row.id) && (totals .*= [obs.sites.network_sites for obs in row.observations])
        @test expected ≈ totals rtol=1e-12

        # Control only. Open the weather-lagged trajectory one week later,
        # at the same state as the report-delayed trajectory on day one.
        # Constant demographics then make every observed mean identical.
        aligned = (; lag..., days=lag.days[8:end],
            demo=Demography(lag.demo.population[8:end], lag.demo.births[8:end]),
            standardised_weather=lag.standardised_weather[:, 8:end],
            weeks=[first(w)-7:last(w)-7 for w in lag.weeks])
        aligned_model = only(timing_model([aligned], "shared_neural", ref.standardised))
        shifted, _ = fit_expected_reports(aligned_model, vec(TIMING_TEACHER), nuisance, true)
        @test aligned.days[first.(aligned.weeks)] == original.days[first.(original.weeks)]
        @test shifted == expected
        fixed = only(timing_model([later], "fixed_hidden", ref.standardised))
        readout, _ = fit_expected_reports(fixed, TIMING_TEACHER[:, 4], nuisance, true)
        @test readout ≈ expected rtol=1e-10
    end

    # Two genuinely separate networks with one Japan dispersion. Test the
    # gradient for both weight blocks on a short, delayed native trajectory.
    short = map(delayed[1:2]) do row
        n = last(row.weeks[3])
        (; row..., days=row.days[1:n], weeks=row.weeks[1:3],
           observations=row.observations[1:3], constants=row.constants[1:3],
           standardised_weather=row.standardised_weather[:, 1:n],
           demo=Demography(row.demo.population[1:n+1], row.demo.births[1:n]))
    end
    reference = ref.standardised[:, 1:50:end]
    rows = timing_model(short, "local_neural", reference)
    @test getproperty.(rows, :weights) == [1:16, 17:32]
    nuisance = [log(1.8), 0.45, log(1e-5), -10.0]
    weights = repeat(vec(TIMING_TEACHER), 2)
    loss(w) = training_objective(rows, (; weights=w, locals=[nuisance, nuisance],
        shape=15.0, concentration=nothing), true; l2_penalty=0.1)
    h = 1e-5
    fd = map(eachindex(weights)) do i
        step = zeros(length(weights))
        step[i] = h
        (loss(weights + step) - loss(weights - step)) / (2h)
    end
    @test ForwardDiff.gradient(loss, weights) ≈ fd atol=1e-6 rtol=1e-5
    @test loss(weights) ≈ training_objective(timing_model(short, "shared_neural", reference),
        (; weights=vec(TIMING_TEACHER), locals=[nuisance, nuisance], shape=15.0,
           concentration=nothing), true) + 0.1 * sum(abs2, weights)
end
end
