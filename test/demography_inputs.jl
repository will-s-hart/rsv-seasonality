# Synthetic checks of daily demographic inputs.

@testset "Population interpolation between annual estimates" begin
    reference_days = [11, 376, 741]
    values = [1000.0, 1365.0, 1000.0]
    population = interpolate_population(reference_days, values, 800)
    @test length(population) == 801
    @test population[reference_days] == values
    @test population[11 + 100] ≈ 1100
    @test population[376 + 65] ≈ 1300
    @test all(==(1000.0), population[1:11])
    @test all(==(1000.0), population[741:end])

    linear = interpolate_population(reference_days, values, 800; before=:linear, after=:linear)
    @test linear[1] ≈ 990
    @test linear[801] ≈ 1000 - 60
    @test linear[reference_days] == values

    # Reference dates outside the simulated span still interpolate.
    @test interpolate_population([-9, 11], [100.0, 120.0], 5) ≈ fill(110.0, 6) .+ (0:5)
    @test interpolate_population([3], [50], 4) == fill(50.0, 5)

    @test_throws ArgumentError interpolate_population([1, 1], [1.0, 2.0], 5)
    @test_throws ArgumentError interpolate_population([2, 1], [1.0, 2.0], 5)
    @test_throws ArgumentError interpolate_population([1, 2], [1.0], 5)
    @test_throws ArgumentError interpolate_population(Int[], Float64[], 5)
    @test_throws ArgumentError interpolate_population([1, 3], [1.0, -2.0], 5)
    @test_throws ArgumentError interpolate_population([1, 3], [1.0, 2.0], 0)
    @test_throws ArgumentError interpolate_population([1], [1.0], 5; after=:linear)
    @test_throws ArgumentError interpolate_population([1, 3], [1.0, 2.0], 5; after=:cubic)
    @test_throws ArgumentError interpolate_population([10, 20], [100.0, 10.0], 40; after=:linear)
end

@testset "Births spread over calendar periods" begin
    periods = [1:31, 32:59, 60:90]
    totals = [310.0, 140.0, 0.0]
    births = spread_period_births(periods, totals, 90)
    @test all(==(10.0), births[1:31])
    @test all(==(5.0), births[32:59])
    @test all(iszero, births[60:90])
    @test [sum(births[p]) for p in periods] ≈ totals

    @test_throws ArgumentError spread_period_births([1:31, 32:59], [1.0], 59)
    @test_throws ArgumentError spread_period_births([1:31, 31:59], [1.0, 1.0], 59)
    @test_throws ArgumentError spread_period_births([1:30, 32:59], [1.0, 1.0], 59)
    @test_throws ArgumentError spread_period_births([1:31, 32:60], [1.0, 1.0], 59)
    @test_throws ArgumentError spread_period_births([1:31, 32:59], [1.0, -1.0], 59)
    @test_throws ArgumentError spread_period_births([1:31, 32:59], [1.0, NaN], 59)
end

@testset "Combined geographies and renewal inputs" begin
    days = 60
    first_part = Demography(interpolate_population([1, 61], [1e5, 1.1e5], days),
                            spread_period_births([1:30, 31:60], [30.0, 60.0], days))
    second_part = Demography(fill(2e5, days + 1), fill(3.0, days))
    region = combine_demography([first_part, second_part])
    @test region.population ≈ first_part.population .+ 2e5
    @test region.births ≈ first_part.births .+ 3
    @test_throws ArgumentError combine_demography(Demography{Float64}[])
    @test_throws ArgumentError combine_demography([first_part, constant_demography(1.0, 5)])

    model = RenewalModel(DiscreteDelay([0.5, 0.5]; first_lag=1), DiscreteDelay([1.0]; first_lag=3))
    trajectory = simulate_renewal(model, fill(log(1.2), days), region,
                                  InitialState(1e5, fill(5.0, 3)); waning=0.01, importation=1)
    @test population_balance_error(trajectory, region) < 1e-12
end
