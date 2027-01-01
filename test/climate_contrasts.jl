using RSVSeasonality, Test

@testset "Support for both climate rises" begin
    weather = repeat([(-1.0, -1.0) (0.0, 0.0) (1.0, 1.0)], 1, 14)
    site = (; weather, shares=ones(1, 42), reference_days=1:42)
    bowl(x) = log(1.2) * (x[1]^2 + x[2]^2) / 2
    full = climate_rises(bowl, [site, site])
    @test full.supported_interior_minimum
    @test full.cold_rise ≈ 0.2
    @test full.hot_rise ≈ 0.2
    @test !climate_rises(x -> -sum(x), [site, site]).supported_interior_minimum
    @test !climate_rises(x -> 0, [site, site]).supported_interior_minimum
    @test ismissing(climate_rises(bowl, [site]).supported_interior_minimum)
    @test ismissing(climate_rises(x -> NaN, [site, site]).supported_interior_minimum)

    # Same marginal extremes, opposite pairing. A tiny second state alone
    # cannot supply the missing hot, humid support.
    reverse_humidity = map(x -> (x[1], -x[2]), weather)
    region = (; weather=vcat(reverse_humidity, weather), shares=repeat([0.9, 0.1], 1, 42),
              reference_days=1:42)
    partial = climate_rises(bowl, [site, region])
    @test ismissing(partial.supported_interior_minimum)
    @test partial.coverage[3].days[2] ≈ 1.4
    @test partial.coverage[2].supported
    short = (; site..., reference_days=1:41)
    @test ismissing(climate_rises(bowl, [site, short]).hot_rise)
    rain = (; site..., weather=map(x -> (x..., 1.0), weather))
    @test ismissing(climate_rises(bowl, [rain, rain]).supported_interior_minimum)
    @test_throws ArgumentError climate_rises(bowl, [site, rain])
    @test_throws ArgumentError climate_rises(bowl, [site]; radius=0.5)
    println("Synthetic proportional rises ", (full.cold_rise, full.hot_rise),
            " with sparse coverage ", partial.supported_interior_minimum)
end
