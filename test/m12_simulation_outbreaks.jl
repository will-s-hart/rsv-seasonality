using Dates, Test

include("../scripts/m12_simulation_outbreaks.jl")
const SimulationOutbreaks = M12SimulationOutbreaks
const OutbreakInput = SimulationOutbreaks.M9FittingInputs

@testset "Expected outbreaks use sampled reports' native calendars and exposures" begin
    for (id, country) in (("JP-47", "JP"), ("hhs4", "US"))
        dates = OutbreakInput.M9BundleFormat.native_week_starts(country)
        years = year.(dates .+ Day(3))
        first_week = Dict(year => findfirst(==(year), years) for year in unique(years))
        weeks = map(eachindex(dates)) do i
            year = years[i]
            week = i - first_week[year] + 1
            exposure = country == "US" && (year, week) == (2016, 31) ? 0 : 10 + 40 * isodd(i)
            count = (year, week) == (2014, 31) ? missing :
                    exposure * (week in 25:27 ? 1 : 8) ÷ 10
            OutbreakInput.NativeWeek(dates[i], dates[i] + Day(6), (7i - 6):7i,
                                     year, string(week), count, exposure, missing, "", :train)
        end
        mktemp() do path, io
            SimulationOutbreaks.csv_row(io, SimulationOutbreaks.TRUTH_COLUMNS...)
            for week in reverse(weeks) # Match by week date even when truth rows are reordered.
                number = parse(Int, week.source_week_code)
                (week.source_week_year, number) == (2015, 31) && continue
                SimulationOutbreaks.csv_row(io, "another", id, week.start_date, week.end_date, 0, 0, 0)
                rate = number in (20:22) || number in (42:44) ? 0.8 : 0.01
                SimulationOutbreaks.csv_row(io, "selected", id, week.start_date, week.end_date,
                                             0, 0, rate * week.denominator)
            end
            flush(io)
            truth = SimulationOutbreaks.read_expected_counts(path, "selected", Dict(id => weeks))
            rows = SimulationOutbreaks.outbreak_counts(id, country, weeks, truth)
            day_number = SimulationOutbreaks.day_number
            @test first.(rows.years) == 2013:2016
            @test first.(last.(rows.years)) == [day_number(dates[first_week[y] + 25]) for y in 2013:2016]
            @test ismissing(rows.reported[2].count)
            @test rows.expected[2].count == 2
            @test ismissing(rows.expected[3].count)
            @test isequal(rows.expected[4].count, country == "US" ? missing : 2)
            @test getproperty.(rows.expected[1].peaks, :midpoint) ==
                  day_number.([dates[first_week[2013] + 42] + Day(3), dates[first_week[2014] + 20] + Day(3)])
            @test getproperty.(rows.expected[1].peaks, :height) ≈ [0.8, 0.8]
        end
    end
    @test ismissing(SimulationOutbreaks.expected_activity(0.0, missing))
end
