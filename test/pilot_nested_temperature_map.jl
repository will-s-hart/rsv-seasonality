module NestedTemperatureMapTests
using Test
include("../scripts/pilot_nested_temperature_map.jl")

@testset "Nested temperature contrast at matched observed weather" begin
    mktempdir() do directory
        weather_path = joinpath(directory, "weather.csv")
        open(weather_path, "w") do io
            csv(io, "location_id", "date", "temperature_c", "specific_humidity_g_kg")
            for id in IDS, (i, day) in enumerate(Geo.REFERENCE)
                t, q = if id in ("JP-01", "hhs1")
                    (-1.0, 2.1)
                elseif id == "JP-47"
                    i <= 200 ? (5.5, 4.3) : (10.0, 7.0)
                elseif i <= 100
                    (4.5, 4.1)
                else
                    i <= 105 ? (10.5, 7.1) : (12.0, 9.0)
                end
                csv(io, id, day, t, q)
            end
        end
        pin = digest(weather_path)
        grid = mixed_weather_cells(Geo.read_weather(weather_path; expected_sha256=pin))
        @test grid.reference == (-1.0, 2.1)
        equality = [0.4 0.2; 0.4 0.8]
        unrestricted = [1.2 0.2; 0.0 0.8]
        rows = nested_temperature_rows(grid, equality, unrestricted)
        @test getproperty.(rows, :support) == [1461, 100, 5, 0]
        @test all(iszero, values(first(rows).contrast))
        @test isnothing(last(rows).contrast)

        # Unequal counts in the second cell still give the two countries
        # equal weight. Its two pairs differ inside the cell.
        function fitted(w, t, q)
            x, y = ([t, q] .- vec(grid.ref.centre)) ./ vec(grid.ref.scale)
            return w * [tanh(x), tanh((x + y) / 2)]
        end
        function expected(w)
            balanced = (fitted(w, 5.5, 4.3) + fitted(w, 4.5, 4.1)) / 2 -
                       fitted(w, grid.reference...)
            return balanced[1] - balanced[2]
        end
        actual = rows[2].contrast
        @test actual.shared ≈ expected(equality)
        @test actual.separate ≈ expected(unrestricted)
        @test actual.change ≈ expected(unrestricted) - expected(equality)
        @test all(r -> r.support == 0 || iszero(r.contrast.change),
                  nested_temperature_rows(grid, equality, equality))
        contrast(w) = nested_temperature_rows(grid, equality, reshape(w, 2, 2))[2].contrast.change
        weights = vec(unrestricted)
        finite_difference = map(eachindex(weights)) do i
            step = zeros(length(weights))
            step[i] = 1e-5
            (contrast(weights + step) - contrast(weights - step)) / 2e-5
        end
        @test ForwardDiff.gradient(contrast, weights) ≈ finite_difference atol=1e-8

        summaries = map(n -> nested_temperature_summary(rows, n), (1, 10))
        @test summaries[1].cells == 3
        @test summaries[1].negative_to_positive == 2
        @test summaries[1].positive_to_negative == 0
        @test summaries[2].cells == 2
        @test summaries[2].negative_to_positive == 1
        @test summaries[2].japan_days == 1661
        @test summaries[2].us_days == 1561
        @test summaries[2].change_rms ≈ abs(actual.change) / sqrt(2)

        settings = Dict(
            "training_only" => true, "synthetic" => true, "locations" => collect(IDS),
            "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
            "lag_days" => 0, "screen" => "baseline",
            "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        )
        source = Dict(
            "commit" => "synthetic", "run_configuration" => settings, "weather_sha256" => pin,
            "weather_mean" => vec(grid.ref.centre), "weather_sd" => vec(grid.ref.scale),
            "fits" => [Dict("fit" => label, "selected_fit" => Dict("converged" => true,
                           "gradient_maximum" => 1e-6)) for label in ("equality", "unrestricted")],
        )
        for (label, w, flat) in (("equality", equality, [0.4, 0.2, 0.8]),
                                 ("unrestricted", unrestricted, [1.2, 0.2, 0.0, 0.8]))
            path = joinpath(mkdir(joinpath(directory, label)), "parameters.toml")
            by_location = Dict(id => Dict("weights" => w[Geo.is_japan(id) ? 1 : 2, :]) for id in IDS)
            open(io -> TOML.print(io, Dict("weights" => flat, "locations" => by_location)), path, "w")
        end
        record_path = joinpath(directory, "run.toml")
        open(io -> TOML.print(io, source), record_path, "w")
        output = joinpath(directory, "figure")
        @test_throws ArgumentError run_nested_temperature_map(directory, weather_path, output)
        @test !ispath(output)
        @test run_nested_temperature_map(directory, weather_path, output; synthetic=true) == collect(summaries)
        @test_throws ArgumentError run_nested_temperature_map(directory, weather_path, output; synthetic=true)
        lines = readlines(joinpath(output, "cells.csv"))
        @test length(lines) == 5
        @test parse(Float64, split(lines[3], ',')[10]) ≈ actual.change
        @test all(isempty, split(lines[5], ',')[8:end])
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["reference_temperature_c"] == -1
        @test record["shared_cells"] == 3
        @test record["unrestricted"]["us_weights"] == [0.0, 0.8]
        @test record["source_fit_run_sha256"] == digest(record_path)
        @test length(readlines(joinpath(output, "summary.csv"))) == 3
        svg = read(joinpath(output, "figure.svg"), String)
        @test occursin("SYNTHETIC CHECK", svg)
        @test count("class=\"cell\"", svg) == 3 * 3 + 4

        settings["lag_days"] = 7
        open(io -> TOML.print(io, source), record_path, "w")
        rejected = joinpath(directory, "rejected")
        @test_throws ArgumentError run_nested_temperature_map(directory, weather_path, rejected; synthetic=true)
        @test !ispath(rejected)
    end
end
end
