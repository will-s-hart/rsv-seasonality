# End-to-end synthetic fixture for scripts/build_daily_demography.jl.

module DailyDemographyScript
include(joinpath(@__DIR__, "..", "scripts", "build_daily_demography.jl"))
end

using Dates
using TOML

@testset "Daily demography builder on synthetic panels" begin
    mktempdir() do directory
        population_path = joinpath(directory, "population.csv")
        births_path = joinpath(directory, "births \"source\".csv")
        output_path = joinpath(directory, "out", "region.csv")

        open(population_path, "w") do io
            println(io, "location_id,location_name,reference_date,population_total,universe")
            for year in 2013:2019
                a = year == 2013 ? 1000.0 : 1365.0
                println(io, "US-09,Alpha,$(year)-07-01,$(a),\"residents, all ages\"")
                println(io, "US-25,Beta,$(year)-07-01,2000,\"residents, all ages\"")
                println(io, "US-99,Other,$(year)-07-01,5,\"residents\"")
            end
        end
        open(births_path, "w") do io
            println(io, "year,month,location_id,births")
            for year in 2013:2019, month in 1:12
                println(io, "$(year),$(lpad(month, 2, '0')),09,$(31 * month)")
                println(io, "$(year),$(lpad(month, 2, '0')),25,$(year - 2000)")
                println(io, "$(year),$(lpad(month, 2, '0')),national,100000")
            end
            println(io, "2013,annual,09,0")
        end

        DailyDemographyScript.main(["--population", population_path, "--births", births_path,
            "--locations", "US-09,US-25", "--start", "2012-12-15", "--end", "2014-12-20",
            "--output", output_path])
        header, rows = DailyDemographyScript.read_csv(output_path)
        @test header == ["date", "population", "births"]
        start = Date(2012, 12, 15)
        days = Dates.value(Date(2014, 12, 20) - start) + 1
        @test length(rows) == days + 1
        @test isempty(rows[end]["births"])
        population = Dict(Date(r["date"]) => parse(Float64, r["population"]) for r in rows)
        births = Dict(Date(r["date"]) => parse(Float64, r["births"]) for r in rows[1:end-1])

        # Population sums the components and interpolates between July 1 values.
        @test population[Date(2013, 7, 1)] == 3000
        @test population[Date(2014, 7, 1)] == 3365
        @test population[Date(2013, 7, 1) + Day(100)] ≈ 3100
        @test population[start] == 3000          # flat before the first estimate
        @test population[Date(2014, 12, 21)] == 3365

        # Births: full months keep their totals; the December 2012 burn-in month
        # reuses December 2013; the cut December 2014 keeps the daily rate.
        month_total(y, m) = sum(births[d] for d in Date(y, m, 1):Day(1):lastdayofmonth(Date(y, m, 1)))
        @test month_total(2013, 3) ≈ 31 * 3 + 13
        @test month_total(2014, 2) ≈ 31 * 2 + 14
        @test births[Date(2012, 12, 20)] ≈ (31 * 12 + 13) / 31
        @test births[Date(2014, 12, 20)] ≈ (31 * 12 + 14) / 31

        sidecar = TOML.parsefile(output_path * ".toml")
        @test sidecar["locations"] == ["US-09", "US-25"]
        @test sidecar["births_source_years"] == [2013, 2019]
        @test sidecar["births_input"] == basename(births_path)
        checksum(path) = bytes2hex(open(DailyDemographyScript.sha256, path))
        @test sidecar["births_sha256"] == checksum(births_path)
        @test sidecar["output_sha256"] == checksum(output_path)

        linear_path = joinpath(directory, "linear.csv")
        DailyDemographyScript.main(["--population", population_path, "--births", births_path,
            "--locations", "US-09,US-25", "--start", "2013-06-01", "--end", "2013-07-31",
            "--output", linear_path, "--burn-in", "linear"])
        _, linear_rows = DailyDemographyScript.read_csv(linear_path)
        @test parse(Float64, first(linear_rows)["population"]) ≈ 3000 - 30

        opening_path = joinpath(directory, "opening.csv")
        opening_output = joinpath(directory, "opening-run.csv")
        opening_header = "location_id,reference_date,population_total,december_births\n"
        component_a = "US-09,2012-07-01,900,310\n"
        component_b = "US-25,2012-07-01,1735,310\n"
        write(opening_path, opening_header * component_a * component_b)
        opening_start, opening_end = Date(2012, 12, 30), Date(2013, 1, 1)
        DailyDemographyScript.main(["--population", population_path, "--births", births_path,
            "--locations", "US-09,US-25", "--start", string(opening_start), "--end", string(opening_end),
            "--opening-2012", opening_path, "--output", opening_output])
        _, opening_rows = DailyDemographyScript.read_csv(opening_output)
        @test parse.(Float64, [row["births"] for row in opening_rows[1:3]]) ≈ [20, 20, 44 / 31]
        @test parse(Float64, opening_rows[1]["population"]) ≈
              2635 + Dates.value(opening_start - Date(2012, 7, 1))
        opening_metadata = TOML.parsefile(opening_output * ".toml")
        @test opening_metadata["population_reference_dates"][1] == "2012-07-01"
        @test opening_metadata["opening_births_month"] == "2012-12"
        @test opening_metadata["opening_2012_sha256"] == checksum(opening_path)

        for invalid_rows in (component_a, component_a * component_b * component_b,
                             component_a * replace(component_b, "07-01" => "10-01"))
            write(opening_path, opening_header * invalid_rows)
            @test_throws ErrorException DailyDemographyScript.daily_demography(population_path,
                births_path, ["US-09", "US-25"], opening_start, opening_end; opening_2012=opening_path)
        end

        @test DailyDemographyScript.PRESETS["hhs2-states"] == ["US-34", "US-36"]
        # A location missing from the panel or from the births is an error.
        @test_throws ErrorException DailyDemographyScript.daily_demography(population_path,
            births_path, ["US-09", "US-36"], start, Date(2013, 12, 31))
        open(joinpath(directory, "gap.csv"), "w") do io
            println(io, "year,month,location_id,births")
            for month in 1:11
                println(io, "2013,$(lpad(month, 2, '0')),09,1")
            end
        end
        @test_throws ErrorException DailyDemographyScript.daily_demography(population_path,
            joinpath(directory, "gap.csv"), ["US-09"], start, Date(2013, 12, 31))
        finish = Date(2013, 12, 31)
        @test_throws ErrorException DailyDemographyScript.daily_demography(population_path,
            births_path, ["JP-09", "US-09"], start, finish)

        population_text = read(population_path, String)
        births_text = read(births_path, String)
        missing_population = joinpath(directory, "missing_population.csv")
        write(missing_population, replace(population_text, r"(?m)^.*2016-07-01.*\n" => ""))
        @test_throws ErrorException DailyDemographyScript.daily_demography(missing_population,
            births_path, ["US-09"], start, finish)
        missing_births = joinpath(directory, "missing_births.csv")
        for missing_year in (2013, 2016, 2019)
            write(missing_births, replace(births_text, Regex("(?m)^$(missing_year),.*\\n") => ""))
            @test_throws ErrorException DailyDemographyScript.daily_demography(population_path,
                missing_births, ["US-09"], start, finish)
        end

        japan_population = joinpath(directory, "japan_population.csv")
        write(japan_population, replace(population_text, "US-09" => "JP-09", "-07-01" => "-10-01"))
        @test_throws ErrorException DailyDemographyScript.daily_demography(japan_population,
            births_path, ["JP-09"], start, finish)

        alias = joinpath(directory, "linked_output.csv")
        symlink(births_path, alias)
        for destination in (population_path, alias)
            @test_throws ErrorException DailyDemographyScript.main([
                "--population", population_path, "--births", births_path, "--locations", "US-09",
                "--start", string(start), "--end", string(finish), "--output", destination])
        end
        @test read(population_path, String) == population_text
        @test read(births_path, String) == births_text
        @test_throws ErrorException DailyDemographyScript.parse_arguments(["--population", "x"])
    end
end
