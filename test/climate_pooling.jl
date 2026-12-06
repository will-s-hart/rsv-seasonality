module ClimatePoolingTests
using Test
include("../scripts/synthetic_climate_pooling.jl")
include("dual_number.jl")

@testset "Centred neural response and its likelihood gradient" begin
    weather = [sin(i / 4) + row * cos(i / 7) for row in 1:2, i in 1:28]
    reference = weather[:, 1:14]
    weights = [0.4 -0.2 0.1 0.3; -0.7 0.8 0.4 -0.25]
    response = climate_response(weights, weather, reference)
    @test abs(sum(response[1:14])) < 1e-12
    @test response[15:end] ≈ climate_response(weights, weather[:, 15:end], reference)
    @test_throws ArgumentError climate_response(weights, weather, zeros(2, 0))
    @test_throws ArgumentError climate_response(weights[:, 1:3], weather, reference)
    @test_throws ArgumentError climate_response(weights, weather[1:1, :], reference)

    location = first(LOCATIONS)
    demo = constant_demography(location.population, size(weather, 2))
    weeks = [1:7, 8:14, 15:21, 22:28]
    obs = [JapanObservation(n, SentinelSites(100, ReportingUnknown)) for n in (5, 9, 4, 12)]
    function likelihood(p)
        response = climate_response(reshape(p, size(weights)), weather, reference)
        trajectory = simulate_renewal(MODEL, location.intercept .+ response, demo,
                                      initial_state(location); importation=importation(location))
        means = expected_weekly_reports(trajectory, REPORTING_DELAY[:japan], weeks;
                                       ascertainment=location.ascertainment)
        return total_loglikelihood(obs, NB2.(means, JAPAN_DISPERSION))
    end
    p = vec(weights)
    @test dual_gradient(likelihood, p) ≈ central_difference_gradient(likelihood, p) rtol=1e-5 atol=1e-7
end

@testset "Climate support and parameter sharing" begin
    # When q = T over the reference and evaluation days, a + b is identifiable
    # at most. Changing the two weights in opposite directions leaves f fixed.
    diagonal = [-1.0 0.0 1.0; -1.0 0.0 1.0]
    p = [1.0 0.0 0.0 -0.125; 0.5 0.5 0.0 0.25]
    shifted = copy(p)
    shifted[:, 4] .+= [0.125, -0.125]
    @test climate_response(p, diagonal, diagonal) ≈ climate_response(shifted, diagonal, diagonal)
    off = reshape([1.0, -1.0], 2, 1)
    @test !isapprox(climate_response(p, off, diagonal), climate_response(shifted, off, diagonal))

    japan = [4 1; 0 3]
    us = [0 2; 5 0]
    fits = pooling_maxima(japan, us)
    score((j, u)) = japan[j] + us[u]
    indices = CartesianIndices(japan)
    @test score(fits.shared) == maximum(japan[i] + us[i] for i in indices)
    @test score(fits.mixed) == maximum(japan[i] + us[j] for i in indices for j in indices if i[1] == j[1])
    @test score(fits.separate) == maximum(japan) + maximum(us)
    @test score(fits.separate) > score(fits.mixed) > score(fits.shared)
    @test fits.mixed[1][1] == fits.mixed[2][1]
    @test first(complete_weeks(:japan, TRAIN_START, TRAIN_END)) == 2
    @test first(complete_weeks(:us, TRAIN_START, TRAIN_END)) == 2
end

@testset "Seeded fit on complete synthetic observation weeks" begin
    mktempdir() do dir
        output = fit_synthetic_pooling(20261202; results_root=dir)
        rows = [split(line, ',') for line in readlines(joinpath(output, "fits.csv"))[2:end]]
        @test length(rows) == 6
        @test all(row -> parse(Int, row[9]) == 104, rows) # two locations × 52 weeks
        @test all(row -> all(isfinite, parse.(Float64, row[3:10])), rows)
        totals = [sum(parse(Float64, row[7]) for row in rows if row[1] == fit)
                  for fit in ("shared", "mixed", "separate")]
        @test issorted(totals)
        @test length(readlines(joinpath(output, "training_grid.csv"))) == 1 + 2 * length(READOUT_GRID)^2
        @test isfile(joinpath(output, "run.toml"))
    end
end
end
