using Dates
using Test
using TOML

include(joinpath(@__DIR__, "..", "scripts", "stage_m9_bundle.jl"))
include(joinpath(@__DIR__, "..", "scripts", "read_m9_bundle.jl"))
using .M9FittingInputs

@testset "Stage version 1 analysis bundle from partial demography" begin
    mktempdir() do tmp
        write(joinpath(tmp, "locations.csv"), """
            location_id,country_code,location_name,source_region_id,source_calendar
            JP-01,JP,Prefecture,01,japan_diagnosis
            hhs1,US,Region 1,1,cdc_mmwr
            hhs2,US,Region 2,2,cdc_mmwr
            """)
        write(joinpath(tmp, "hhs_members.csv"), """
            location_id,state_id,state_name
            hhs1,US-09,State A
            hhs1,US-23,State B
            hhs2,US-34,State C
            hhs2,US-36,State D
            """)
        inputs = Dict(key => joinpath(tmp, key * ".csv") for key in
                      ("jp-population", "jp-births", "us-population", "us-births",
                       "opening-2012", "weekly", "weather"))
        write(inputs["opening-2012"], """
            location_id,reference_date,population_total,december_births
            US-09,2012-07-01,100,0
            """)
        open(inputs["jp-population"], "w") do io
            println(io, "location_id,reference_date,population_total")
            for year in (2013, 2014, 2016, 2017, 2018)
                println(io, "JP-01,$(year)-10-01,1000")
            end
        end
        open(inputs["us-population"], "w") do io
            println(io, "location_id,reference_date,population_total")
            for year in 2013:2017
                println(io, "US-09,$(year)-07-01,200")
                println(io, "US-23,$(year)-07-01,300")
                println(io, "US-34,$(year)-07-01,400")
            end
        end
        open(inputs["jp-births"], "w") do io
            println(io, "year,month,location_id,births,male,female")
            for day in Date(2013, 1, 1):Month(1):Date(2017, 12, 1)
                day == Date(2015, 3, 1) && continue
                births = day == Date(2017, 11, 1) ? 0 : 2 * daysinmonth(day)
                println(io, year(day), ",", month(day), ",01,", births, ",0,0")
            end
        end
        open(inputs["us-births"], "w") do io
            println(io, "year,month,location_id,births")
            for day in Date(2013, 1, 1):Month(1):Date(2017, 12, 1), code in ("09", "23", "34", "36")
                code == "36" && day == Date(2014, 2, 1) && continue
                println(io, year(day), ",", month(day), ",", code, ",", daysinmonth(day))
            end
        end
        open(inputs["weather"], "w") do io
            println(io, join(M9Bundle.WEATHER_COLUMNS, ','))
            for id in ("JP-01", "US-09", "US-23", "US-34", "US-36")
                country = startswith(id, "JP") ? "JP" : "US"
                for day in M9Bundle.FIRST_DAY[country]:M9Bundle.LAST_DAY
                    temperature = id in ("US-34", "US-36") && day == Date(2014, 2, 1) ? "" : "1"
                    id == "US-09" && (temperature = "-1.5")
                    rainfall = id == "US-23" && day == Date(2014, 2, 1) ? "" : "0"
                    println(io, join((id, day, temperature, 2, rainfall), ','))
                end
            end
        end
        open(inputs["weekly"], "w") do io
            println(io, join(M9Bundle.WEEKLY_COLUMNS, ','))
            for (id, country) in (("JP-01", "JP"), ("hhs1", "US"), ("hhs2", "US"))
                for i in 1:261
                    start = M9Bundle.FIRST_DAY[country] + Week(i - 1)
                    finish = start + Day(6)
                    split = M9Bundle.week_split(start, finish)
                    source_year = year(start + Day(3))
                    observations = id == "hhs2" ? ",,10,,suppressed" : "01,0,10,,present"
                    if id == "hhs1" && i == 2
                        observations = "1302,0,0,0,present"
                    elseif id == "hhs1" && i == 3
                        observations = "1303,0,10,1,present"
                    elseif id == "hhs2" && i == 2
                        observations = "1302,5,,,incomplete"
                    end
                    println(io, id, ",", start, ",", finish, ",", source_year, ",", observations, ",", split)
                end
            end
        end
        inputs["sources"] = joinpath(tmp, "sources.toml")
        open(inputs["sources"], "w") do io
            TOML.print(io, Dict("sources" => [Dict("input" => key, "version" => "fixture",
                       "url" => "synthetic", "download_date" => "none", "attribution" => "synthetic",
                       "coverage" => "fixture keys", "transformation" => "synthetic data")
                       for key in keys(inputs) if key != "sources"]))
        end
        output = joinpath(tmp, "bundle")
        M9Bundle.stage_bundle(tmp, inputs, output; data_kind="synthetic", command="fixture")
        read_output(name) = last(M9Bundle.read_csv(joinpath(output, name)))
        daily = Dict((row["location_id"], Date(row["date"])) => row
                     for row in read_output("demography_daily.csv"))
        state = Dict((row["state_id"], Date(row["date"])) => row["population"]
                     for row in read_output("state_population_daily.csv"))
        day(id, date, value) = daily[(id, Date(date))][value]
        @test length(daily) == 1828 + 2 * 1829
        @test length(state) == 4 * 1829
        @test M9Bundle.csv_value(3610238.0) == "3610238"
        @test parse(Float64, M9Bundle.csv_value(5.332561643835616e6)) == 5.332561643835616e6
        @test M9Bundle.csv_value(1e-8) == "0.00000001"
        @test day("JP-01", "2012-12-31", "population") == "1000.0"
        @test day("JP-01", "2014-10-01", "population") == "1000.0"
        @test day("JP-01", "2014-10-02", "population") == ""
        @test day("JP-01", "2015-03-31", "births") == ""
        @test day("JP-01", "2016-02-29", "births") == "2.0"
        @test day("JP-01", "2017-11-01", "births") == "0"
        @test day("hhs1", "2012-12-30", "population") ==
              string(parse(Float64, state[("US-09", Date(2012, 12, 30))]) + 300)
        @test 100 < parse(Float64, state[("US-09", Date(2012, 12, 30))]) < 200
        @test day("hhs1", "2012-12-30", "births") == "1.0"
        @test day("hhs1", "2017-12-31", "births") == "2.0"
        @test day("hhs1", "2018-01-01", "births") == ""
        @test day("hhs1", "2018-01-01", "population") == "500.0"
        @test state[("US-23", Date(2018, 1, 1))] == "300.0"
        @test day("hhs2", "2017-01-01", "population") == ""
        @test day("hhs2", "2014-02-28", "births") == ""
        @test day("hhs2", "2014-03-01", "births") == "2.0"

        coverage = Dict(row["location_id"] => row for row in read_output("coverage.csv"))
        @test coverage["JP-01"]["births_missing_days"] == "31"
        @test coverage["JP-01"]["population_missing_days"] == "730"
        @test coverage["hhs1"]["status"] == "available"
        @test coverage["hhs1"]["weeks_present"] == "261"
        @test coverage["hhs1"]["rainfall_missing_days"] == "1"
        @test coverage["hhs2"]["status"] == "unavailable"
        @test coverage["hhs2"]["temperature_missing_days"] == "1"
        @test coverage["hhs2"]["births_missing_days"] == "28"
        @test coverage["hhs2"]["population_2017_07_01"] == ""
        @test coverage["hhs2"]["population_missing_days"] == "1829"
        @test coverage["hhs2"]["weeks_with_exposure"] == "260"
        @test coverage["hhs2"]["weeks_present"] == "0"
        @test occursin("no eligible surveillance weeks", coverage["hhs2"]["reason"])
        manifest = TOML.parsefile(joinpath(output, "manifest.toml"))
        @test manifest["schema_version"] == 1
        @test manifest["data_kind"] == "synthetic"
        @test manifest["files"]["weekly.csv"] == M9Bundle.file_sha256(inputs["weekly"])
        @test length(manifest["files"]) == 7
        @test_throws ErrorException M9Bundle.stage_bundle(tmp, inputs, output)

        @testset "Read the staged bundle for fitting" begin
            bundle = read_m9_bundle(output)
            @test bundle.data_kind == "synthetic"
            @test [loc.id for loc in bundle.locations] == ["JP-01", "hhs1", "hhs2"]
            @test [loc.id for loc in available_locations(bundle)] == ["hhs1"]
            @test isempty(available_locations(bundle; rainfall=true))
            @test_throws KeyError bundle["absent"]

            japan, region, incomplete = bundle.locations
            @test japan.source_region_id == "01"
            @test japan.source_calendar == "japan_diagnosis"
            @test region.source_calendar == "cdc_mmwr"
            @test length(japan.weeks) == length(region.weeks) == 261
            @test first(japan.dates) == Date(2012, 12, 31)
            @test first(region.dates) == Date(2012, 12, 30)
            @test last(japan.dates) == last(region.dates) == Date(2017, 12, 31)
            @test last(japan.weeks).end_date == last(japan.dates)
            @test last(region.weeks).end_date == Date(2017, 12, 30)
            for loc in bundle.locations, week in loc.weeks
                @test loc.dates[week.days] == week.start_date:week.end_date
            end
            @test length(japan.dates) == last(last(japan.weeks).days)
            @test length(region.dates) == last(last(region.weeks).days) + 1
            @test count(w -> ismissing(w.split), japan.weeks) == 2
            @test count(w -> ismissing(w.split), region.weeks) == 1
            @test first(japan.weeks).source_week_year == 2013
            @test first(japan.weeks).source_week_code == "01"
            @test first(japan.weeks).count == 0
            @test first(japan.weeks).denominator == 10
            @test ismissing(first(japan.weeks).split)
            @test japan.weeks[2].split == :train
            @test last(japan.weeks).split == :tune
            @test weekly_observation(japan, japan.weeks[2]).cases == 0

            @test region.weeks[2].source_outlier === false
            @test region.weeks[2].denominator == 0
            @test ismissing(weekly_observation(region, region.weeks[2]))
            @test region.weeks[3].source_week_code == "1303"
            flagged = weekly_observation(region, region.weeks[3])
            @test flagged.positives == 0
            @test flagged.denominator.tests == 10
            @test flagged.source_outlier === true
            @test incomplete.weeks[1].coverage == "suppressed"
            @test ismissing(incomplete.weeks[1].count)
            @test incomplete.weeks[1].denominator == 10
            @test incomplete.weeks[2].count == 5
            @test ismissing(incomplete.weeks[2].denominator)
            @test ismissing(weekly_observation(incomplete, incomplete.weeks[1]))

            without_outcomes = read_m9_bundle(output; outcomes=false)
            for (original, metadata) in zip(bundle.locations, without_outcomes.locations)
                @test all(w -> ismissing(w.count) && ismissing(w.source_outlier), metadata.weeks)
                for field in (:start_date, :denominator, :coverage)
                    @test isequal(getproperty.(original.weeks, field), getproperty.(metadata.weeks, field))
                end
            end

            @test only(japan.members).id == japan.id
            @test only(japan.members).population_share[1] == 1
            @test [m.id for m in region.members] == ["US-09", "US-23"]
            first_state, second_state = region.members
            @test first_state.temperature_c[1] == -1.5
            @test second_state.temperature_c[1] == 1
            @test first_state.precipitation_mm[1] == 0
            gap_date = Date(2014, 2, 1)
            gap = findfirst(date -> date == gap_date, region.dates)
            @test ismissing(second_state.precipitation_mm[gap])
            @test all(m -> !ismissing(m.population_share[gap]), region.members)
            @test all(m -> ismissing(m.population_share[gap]), incomplete.members)
            @test incomplete.members[1].population[gap] == 400
            @test ismissing(incomplete.members[2].population[gap])
            @test ismissing(incomplete.members[1].temperature_c[gap])
            @test first_state.population_share[1] ≈ first_state.population[1] / region.population[1]
            @test first_state.population_share[1] < first_state.population_share[end] ≈ 0.4
            @test first_state.population_share[end] + second_state.population_share[end] ≈ 1
            @test length(first_state.population) == length(first_state.population_share) + 1
            @test last(first_state.temperature_c) == -1.5

            demographic = renewal_demography(region)
            @test length(demographic.births) == length(region.dates)
            @test length(demographic.population) == length(region.dates) + 1
            @test last(demographic.births) == 2
            @test last(demographic.population) == 500
            @test ismissing(last(incomplete.population))
            @test_throws ArgumentError renewal_demography(incomplete)
        end
    end
end
