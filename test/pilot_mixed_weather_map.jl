module MixedWeatherMapTests
using Test
include("../scripts/pilot_mixed_weather_map.jl")

function fixture(directory)
    weather_path = joinpath(directory, "weather.csv")
    open(weather_path, "w") do io
        csv(io, "location_id", "date", "temperature_c", "specific_humidity_g_kg")
        for id in IDS
            csv(io, id, Geo.opening(id), -40, 0)
            for (i, date) in enumerate(Geo.REFERENCE)
                t, q = if id in ("JP-01", "hhs1")
                    (-1.0, 2.1)
                elseif id == "JP-47"
                    i <= 200 ? (5.5, 4.3) : (10.0, 7.0)
                else
                    i <= 100 ? (4.5, 4.1) : (12.0, 9.0)
                end
                csv(io, id, date, t, q)
            end
        end
    end
    pin = digest(weather_path)
    weather = Geo.read_weather(weather_path; expected_sha256=pin)
    ref = Geo.weather_reference(weather, IDS)
    record = Dict{String,Any}(
        "variant" => "country_mixed_neural", "hidden_units" => 2,
        "l2_penalty" => 0.1, "deviation_l2_penalty" => 0.4,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "training_only" => true, "synthetic" => true, "screen" => "baseline",
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "locations" => reverse(collect(IDS)), "lag_days" => 0, "weather_sha256" => pin,
        "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "selected_fit" => Dict("converged" => true, "gradient_maximum" => 1e-5))
    weights = [0.3, -0.4, 0.2, 0.5, -0.1, 0.2, 0.7, -0.2, 0.12, -0.08]
    parameters = Dict("weights" => weights, "japan_nb2_shape" => 15.0, "pcr_concentration" => 350.0,
                      "locations" => Dict(id => Dict("weights" => weights) for id in IDS))
    open(io -> TOML.print(io, parameters), joinpath(directory, "parameters.toml"), "w")
    open(io -> TOML.print(io, record), joinpath(directory, "run.toml"), "w")
    return (; weather_path, weather, weights, ref, record)
end

@testset "Country-mixed map on observed training weather" begin
    @test weather_cell(-0.1, 3.9999) == (-2, 3)
    @test weather_cell(-2.0, 4.0) == (-2, 4)
    @test weather_cell(2.0, 0.0) == (2, 0)
    mktempdir() do directory
        (; weather_path, weather, weights, ref, record) = fixture(directory)
        grid = mixed_weather_cells(weather)
        @test grid.reference == (-1.0, 2.1)
        rows = mixed_weather_map(grid, weights)
        @test getproperty.(rows, :key) == [(-2, 2), (4, 4), (10, 7), (12, 9)]
        @test getproperty.(rows, :support) == [1461, 100, 0, 0]
        @test all(i -> sum(r -> r.counts[i], rows) == 1461, 1:4)
        @test all(iszero, values(rows[1].contrast))
        @test all(r -> isnothing(r.contrast), rows[3:4])
        # Evaluate the two readouts directly, subtracting the common anchor
        # before averaging. A count-weighted average would use 2:1 here.
        function fitted(t, q, sign)
            x, y = ([t, q] .- vec(ref.centre)) ./ vec(ref.scale)
            return (0.7 + sign * 0.12) * tanh(0.3x + 0.2y - 0.1) +
                   (-0.2 - sign * 0.08) * tanh(-0.4x + 0.5y + 0.2)
        end
        balanced(s) = (fitted(5.5, 4.3, s) + fitted(4.5, 4.1, s)) / 2 - fitted(-1, 2.1, s)
        c = rows[2].contrast
        @test c.japan ≈ balanced(1)
        @test c.us ≈ balanced(-1)
        @test c.paired ≈ balanced(1) - balanced(-1)
        @test c.own ≈ fitted(5.5, 4.3, 1) - fitted(-1, 2.1, 1) -
                      fitted(4.5, 4.1, -1) + fitted(-1, 2.1, -1)
        shared = mixed_weather_map(grid, vcat(weights[1:8], zeros(2)))[2].contrast
        @test shared.paired == 0
        @test abs(shared.composition) > 0.001
        contrast(w) = mixed_weather_map(grid, w)[2].contrast.paired
        fd = map(eachindex(weights)) do k
            step = zeros(length(weights))
            step[k] = 1e-5
            (contrast(weights + step) - contrast(weights - step)) / 2e-5
        end
        @test ForwardDiff.gradient(contrast, weights) ≈ fd atol=1e-7

        output = joinpath(directory, "map")
        run() = run_mixed_weather_map(directory, weather_path, output; synthetic=true)
        @test_throws ArgumentError run_mixed_weather_map(directory, weather_path, output)
        @test run() == (occupied=4, shared=2)
        @test_throws ArgumentError run()
        saved = TOML.parsefile(joinpath(output, "run.toml"))
        @test saved["synthetic"] === true
        @test saved["source_fit_parameters_sha256"] == digest(joinpath(directory, "parameters.toml"))
        @test saved["reference_temperature_c"] == -1
        lines = readlines(joinpath(output, "cells.csv"))
        @test length(lines) == 5
        @test all(line -> length(split(line, ',')) == 14, lines)
        @test parse(Float64, split(lines[3], ',')[10]) ≈ c.paired
        @test all(isempty, split(lines[4], ',')[8:end])
        svg = read(joinpath(output, "map.svg"), String)
        @test occursin("SYNTHETIC CHECK", svg)
        @test count("class=\"cell\"", svg) == 3 * 2 + 4

        for change in (Dict("lag_days" => 7), Dict("weather_mean" => [0, 0]),
                       Dict("selected_fit" => Dict("converged" => true, "gradient_maximum" => 0.001)))
            open(io -> TOML.print(io, merge(record, change)), joinpath(directory, "run.toml"), "w")
            dest = joinpath(directory, "rejected")
            @test_throws ArgumentError run_mixed_weather_map(directory, weather_path, dest; synthetic=true)
            @test !ispath(dest)
        end
        # No shared cell, then a missing leap day.
        for id in ("hhs1", "hhs5"), day in Geo.REFERENCE
            weather[id][day] = (20.0, 10.0)
        end
        @test_throws ArgumentError mixed_weather_cells(weather)
        delete!(weather["hhs1"], Date(2016, 2, 29))
        @test_throws KeyError mixed_weather_cells(weather)
    end
end
end
