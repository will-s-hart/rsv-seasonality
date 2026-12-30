using Dates

include("../scripts/m12_humidity_contrast_support.jl")
using .M12HumidityContrastSupport: location_humidity_contrasts, write_humidity_coverage

@testset "Repeated weather support for humidity contrasts at fixed temperature" begin
    dates = [Date(y, 1, d) for y in 2013:2017 for d in 1:14]
    year_indices = [findall(date -> year(date) == y, dates) for y in 2013:2017]
    n = length(dates)
    temperatures = fill(14.0, n, 2)
    temperatures[year_indices[4], 1] .= 16.0
    temperatures[year_indices[5], :] .= 16.0
    humidities = hcat(fill(4.5, n), fill(5.5, n))
    first_share = repeat(vcat(fill(0.75, 7), fill(0.25, 7)), 5)
    shares = hcat(first_share, 1 .- first_share)
    region = (; id="region", country="US", temperatures, humidities, shares)

    prefecture_humidity = vcat(fill(5.0, 28), fill(6.0, 28), fill(5.0, 7), fill(6.0, 7))
    prefecture = (; id="prefecture", country="JP", temperatures=fill(15.0, n, 1),
                  humidities=reshape(prefecture_humidity, n, 1), shares=ones(n, 1))

    contrast(loc, q) = only(row for row in location_humidity_contrasts(loc, year_indices)
                            if row.temperature_c == 15 && row.lower_humidity_g_kg == q)
    region_pair = contrast(region, 5)
    @test [row.lower_days for row in region_pair.annual] == [7, 7, 7, 0, 0]
    @test [row.upper_days for row in region_pair.annual] == [7, 7, 7, 7, 0]
    @test region_pair.paired_years == 3
    @test region_pair.supported
    @test all(iszero(row.lower_days) for row in contrast(region, 4).annual)
    @test all(iszero(row.upper_days) for row in contrast(region, 6).annual)

    prefecture_pair = contrast(prefecture, 5)
    @test count(row -> row.lower_days >= 7, prefecture_pair.annual) == 3
    @test count(row -> row.upper_days >= 7, prefecture_pair.annual) == 3
    @test prefecture_pair.paired_years == 1
    @test !prefecture_pair.supported

    mktempdir() do path
        write_humidity_coverage(path, [region, prefecture], dates)
        @test "region,US,15,5,6,2016,0.0,7.0,false" in readlines(joinpath(path, "location_year.csv"))
        @test "prefecture,JP,15,5,6,1,false" in readlines(joinpath(path, "location_support.csv"))
        country = readlines(joinpath(path, "country_support.csv"))
        @test "US,15,5,6,1,1" in country
        @test "JP,15,5,6,0,1" in country
    end
end
