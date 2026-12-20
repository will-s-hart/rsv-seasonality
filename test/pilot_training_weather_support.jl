module PilotTrainingWeatherSupportTests
using Test
include("../scripts/pilot_training_weather_support.jl")

@testset "M6 training weather occupancy" begin
    weather = Dict(id => Dict(day => values for day in REFERENCE) for (id, values) in
                   zip(LOCATIONS, ((-0.01, 0.99), (2.0, 2.0), (0.0, 1.0), (3.99, 0.0))))
    weather["JP-01"][first(REFERENCE)] = (0.0, 1.0)
    weather["hhs1"][last(REFERENCE)] = (2.0, 2.0)
    weather["JP-47"][first(REFERENCE) - Day(1)] = (-50.0, 50.0)
    weather["hhs5"][last(REFERENCE) + Day(1)] = (50.0, 50.0)

    io = IOBuffer()
    write_training_weather_support(io, weather, 2, 1)
    lines = split(chomp(String(take!(io))), '\n')
    @test split(first(lines), ',') == [
        "temperature_lower_c", "temperature_upper_c", "specific_humidity_lower_g_kg",
        "specific_humidity_upper_g_kg", "jp_01_days", "jp_47_days", "hhs1_days",
        "hhs5_days", "japan_location_days", "us_location_days", "occupied_in_both_countries",
    ]
    rows = split.(lines[2:end], ',')
    cells = Dict((parse(Int, row[1]), parse(Int, row[3])) => row[5:end] for row in rows)
    @test length(rows) == length(cells) == 9
    @test all(row -> parse(Int, row[2]) - parse(Int, row[1]) == 2 &&
                     parse(Int, row[4]) - parse(Int, row[3]) == 1, rows)
    @test cells[(-2, 0)] == ["1460", "0", "0", "0", "1460", "0", "false"]
    @test cells[(0, 1)] == ["1", "0", "1460", "0", "1", "1460", "true"]
    @test cells[(2, 2)] == ["0", "1461", "1", "0", "1461", "1", "true"]
    @test cells[(2, 0)] == ["0", "0", "0", "1461", "0", "1461", "false"]
    @test cells[(-2, 2)] == ["0", "0", "0", "0", "0", "0", "false"]
    @test all(i -> sum(parse(Int, row[i]) for row in rows) == 1461, 5:8)

    write_training_weather_support(io, weather, 3, 2)
    @test startswith(split(String(take!(io)), '\n')[2], "-3,0,0,2,")
    @test_throws ArgumentError write_training_weather_support(io, weather, 2, 0)
    delete!(weather["hhs5"], Date(2016, 2, 29))
    @test_throws "Missing training weather for hhs5 on 2016-02-29" write_training_weather_support(io, weather, 2, 1)
end
end
