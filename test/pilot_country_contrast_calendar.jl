module CountryContrastCalendarTests
using Test
include("../scripts/pilot_country_contrast_calendar.jl")

@testset "Country contrast training calendar" begin
    days = [Date(2013, 1, 1), Date(2014, 12, 31), Date(2016, 2, 29),
            Date(2015, 3, 1), Date(2016, 6, 1), Date(2016, 6, 2), Date(2016, 9, 1)]
    temperatures = [-0.1, -1.1, 2.0, 4.0, 6.0, 8.0, 10.0]
    weather = Dict(("JP-01", day) => (day, t, 4.0, 0.0) for (day, t) in zip(days, temperatures))
    cells = Dict((-2, 4) => (10, -1.0, -1.0), (2, 4) => (9, -1.0, -1.0),
                 (6, 4) => (10, -1.0, 1.0), (8, 4) => (11, 1.0, 1.0), (10, 4) => (10, 0.0, -1.0))
    winter, spring, summer, autumn = country_contrast_calendar(weather, cells, ("JP-01",), days)
    @test winter.calendar_days == 3
    @test winter.both_negative == 2
    @test winter.low_shared_support == 1
    @test spring.no_shared_support == spring.calendar_days == 1
    @test summer.both_positive == summer.opposite_signs == 1
    @test autumn.either_zero == 1
    @test sum(row.calendar_days for row in (winter, spring, summer, autumn)) == length(days)

    weather[("JP-01", first(days))] = (first(days) - Day(1), -0.1, 4.0, 0.0)
    @test_throws ErrorException country_contrast_calendar(weather, cells, ("JP-01",), days)
end
end
