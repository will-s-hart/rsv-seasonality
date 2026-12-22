module PilotCountryWeeklyGainFigureTests

using Test
include("../scripts/pilot_country_weekly_gain_figure.jl")

@testset "Weekly gain figure preserves the complete native calendar" begin
    header = "location_id,week_start,week_end,midpoint,season,unrestricted,equality,gain"
    lines = [join((id, start, start + Day(6), start + Day(3), "DJF", -4.0 + gain, -4.0, gain), ',')
             for id in LOCATIONS for start in training_starts(id)
             for gain in (start == Date(2015, 12, 28) ? 2.0 : start == Date(2016, 1, 4) ? -3.0 : 0.0,)]
    read_rows(lines) = read_weekly_gain_rows(IOBuffer(join([header; lines], '\n')))
    series = read_rows(reverse(lines))
    @test length.(series) == (207, 207, 208, 208)
    @test_throws ErrorException read_rows(lines[2:end])
    @test_throws ErrorException read_rows([lines; first(lines)])
    @test_throws ErrorException read_rows([replace(first(lines), "2013-01-10" => "2013-01-11"); lines[2:end]])
    @test_throws ErrorException read_rows([replace(first(lines), r",0\.0$" => ",1.0"); lines[2:end]])

    annual = map(weekly_gain_years, series, LOCATIONS)
    @test getproperty.(annual[1], :weeks) == [51, 52, 53, 51]
    @test getproperty.(annual[3], :weeks) == [51, 53, 52, 52]
    @test getproperty.(annual[1], :net_gain) == [0, 0, 2, -3]
    @test annual[1][3].positive_gain == 2
    @test annual[1][4].negative_gain == -3
    @test weekly_gain_rollup(series[1], first(LOCATIONS), "all").net_gain == -1

    svg = sprint(io -> write_weekly_gain_svg(io, series, annual))
    @test count("class=\"cumulative\"", svg) == 4
    @test count("class=\"annual\"", svg) == 16
    @test occursin("Hokkaido, 207 weeks, -1.00 log units", svg)
    @test occursin("Hokkaido, 2015, 53 weeks, +2.00 log units", svg)
end

end
