module TestPilotRecurrentWeatherSupport

using Test, Dates
include("../scripts/pilot_recurrent_weather_support.jl")

@testset "Training-weather support across calendar years" begin
    dates = Date(2015, 12, 30):Day(1):Date(2016, 1, 2)
    negative = (-0.1, 1.0)
    recurrent = (0.0, 1.9)
    one_year = (2.0, 2.0)
    japan_only = (4.0, 3.0)
    pairs = ((negative, recurrent, recurrent, one_year),
             (negative, recurrent, one_year, japan_only),
             (recurrent, one_year, negative, recurrent),
             (one_year, recurrent, negative, recurrent))
    header = "variant,location_id,model_date,weather_date,temperature_c,specific_humidity_g_kg,log_reproduction_weather_contribution"
    lines = [join(("linear", id, day, day, t, q, "unused"), ',')
             for (id, local_pairs) in zip(LOCATIONS, pairs) for (day, (t, q)) in zip(dates, local_pairs)]
    weather_input(lines) = IOBuffer(join((header, lines...), '\n'))
    weather = read_recurrent_weather(weather_input(lines), dates)
    cells = recurrent_weather_cells(weather)
    # Several location-days in the same country and year count as one year.
    # The negative-temperature cell is occupied in different years in Japan and the US.
    @test [(row.cell, row.japan_years, row.us_years, row.min_country_years) for row in cells] ==
        [((-2, 1), 1, 1, 1), ((0, 1), 2, 2, 2), ((2, 2), 1, 1, 1), ((4, 3), 1, 0, 0)]
    location_summary = recurrent_location_summary(weather, cells, dates)
    @test [(row.location_id, row.min_country_years_at_least, row.days, row.training_days) for row in location_summary] ==
        [("JP-01", 1, 4, 4), ("JP-01", 2, 2, 4), ("JP-47", 1, 3, 4), ("JP-47", 2, 1, 4),
         ("hhs1", 1, 4, 4), ("hhs1", 2, 2, 4), ("hhs5", 1, 4, 4), ("hhs5", 2, 2, 4)]
    @test_throws "Duplicate weather" read_recurrent_weather(weather_input([lines; lines[1]]), dates)
    @test_throws "Expected a complete training weather calendar" read_recurrent_weather(weather_input(lines[2:end]), dates)
    late = replace(lines[1], "2015-12-30" => "2018-01-01")
    @test_throws "Expected zero-lag training weather" read_recurrent_weather(weather_input([late; lines[2:end]]), dates)
end

end
