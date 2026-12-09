module PilotWeatherDirectionTests
using Test
include("../scripts/pilot_weather_directions.jl")

@testset "Retained weather dates, scaling and singular directions" begin
    @test length(training_starts("JP-01")) == 207
    @test length(training_starts("hhs5")) == 208
    @test last(training_starts("JP-47")) == Date(2016, 12, 19)
    @test last(training_starts("hhs1")) == Date(2016, 12, 25)
    @test length.(retained_locations.(("none", "JP-01", "hhs5", "us", "japan"))) ==
          (4, 3, 3, 2, 2)

    # A diagonal temperature–humidity trajectory gives identical hidden features.
    # Held locations are absent from the fixture, so any access to them fails.
    ids = retained_locations("us")
    days = Date(2012, 12, 24):Day(1):last(REFERENCE)
    weather = Dict(id => Dict(d => (sin(i), sin(i)) for (i, d) in enumerate(days)) for id in ids)
    weeks, support, directions = IOBuffer(), IOBuffer(), IOBuffer()
    write_fold(weeks, support, directions, weather, "us", 7)
    week_rows = split.(split(chomp(String(take!(weeks))), '\n'), ',')
    @test length(week_rows) == 414
    @test first(week_rows) == ["us", "JP-01", "2013-01-07", "2013-01-13"]
    support_rows = split.(split(chomp(String(take!(support))), '\n'), ',')
    for row in support_rows
        @test row[11:13] == ["2012-12-24", "2016-12-18", "1456"]
        @test parse(Float64, row[6]) ≈ 1/2922
        @test parse(Float64, row[7]) ≈ mean(weather[row[2]][d][1] for d in REFERENCE)
    end
    rows = split.(split(chomp(String(take!(directions))), '\n'), ',')
    @test all(row -> row[4] == "1", rows)
    shared_null = filter(row -> row[3] == "shared" && row[6] == "2", rows)
    @test length(shared_null) == 2
    @test abs(sum(parse(Float64, row[9]) for row in shared_null)) < 1e-10

    # Independent within-location contrasts in both countries give ranks 2, 3, 4.
    block = [1 0; 0 1; -1 -1]
    for (design, labels) in pairs(COEFFICIENTS)
        jp = design_block(block, true, design)
        us = design_block(block, false, design)
        @test rank(vcat(jp, us)) == length(labels)
        @test rank(jp) == rank(us) == 2
    end
end
end
