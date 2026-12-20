@testset "Saved shared response on retained training weather" begin
    mktempdir() do directory
        locations = ["JP-01", "hhs5"]
        days = (first(Geo.REFERENCE) - Day(7)):Day(1):(last(Geo.REFERENCE) + Day(1))
        weather = Dict(id => Dict(day => (2j + sin(i / 50), j + cos(i / 70))
                                   for (i, day) in enumerate(days))
                       for (j, id) in enumerate(locations))
        weather_path = joinpath(directory, "weather.csv")
        open(weather_path, "w") do io
            csv(io, "location_id", "date", "temperature_c", "specific_humidity_g_kg")
            for id in locations, day in days
                csv(io, id, day, weather[id][day]...)
            end
        end
        reference = Geo.weather_reference(weather, locations)
        for (variant, lag, weights) in (("linear", 7, [0.3, -0.2]),
                ("shared_neural", 0, [0.2, -0.3, 0.15, 0.9, 0.4, -0.1, 0.7, -0.2]))
            fit = mkdir(joinpath(directory, variant))
            run_path, parameters_path = joinpath.(fit, ("run.toml", "parameters.toml"))
            record = Dict(
                "variant" => variant, "locations" => locations, "lag_days" => lag, "screen" => "baseline",
                "synthetic" => true, "training_only" => true, "japan_law" => "nb2_offset",
                "pcr_law" => "beta_binomial",
                "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
                "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
                "weather_sha256" => digest(weather_path),
            )
            if variant == "shared_neural"
                record["hidden_units"], record["l2_penalty"] = 2, 0.1
            end
            parameters = Dict("weights" => weights, "japan_nb2_shape" => 10.0, "pcr_concentration" => 50.0,
                              "locations" => Dict(id => Dict("weights" => copy(weights)) for id in locations))
            open(io -> TOML.print(io, record), run_path, "w")
            open(io -> TOML.print(io, parameters), parameters_path, "w")

            output = joinpath(directory, "$variant-response")
            altered_weather = joinpath(directory, "altered-weather.csv")
            write(altered_weather, read(weather_path, String) * "\n")
            @test_throws "Regional CSV digest mismatch" run_fitted_weather_response(
                fit, altered_weather, output; synthetic=true)
            @test !ispath(output)

            n = length(Geo.REFERENCE)
            @test run_fitted_weather_response(fit, weather_path, output; synthetic=true) == length(locations) * n
            rows = plain_csv(read(joinpath(output, "weather-response.csv"), String))
            @test length(rows) == length(locations) * n
            run = TOML.parsefile(joinpath(output, "run.toml"))
            @test run["synthetic"]
            @test run["source_fit_run_sha256"] == digest(run_path)
            @test run["source_fit_parameters_sha256"] == digest(parameters_path)
            @test run["weather_sha256"] == digest(weather_path)
            @test run["source_fit"] == record

            for (i, id) in enumerate(locations)
                block = rows[(i - 1)n + 1:i*n]
                predictor_days = Geo.REFERENCE .- Day(lag)
                @test all(row -> row["location_id"] == id && row["variant"] == variant, block)
                @test Date.([row["model_date"] for row in block]) == Geo.REFERENCE
                @test Date.([row["weather_date"] for row in block]) == predictor_days
                temperature = [parse(Float64, row["temperature_c"]) for row in block]
                humidity = [parse(Float64, row["specific_humidity_g_kg"]) for row in block]
                @test collect(zip(temperature, humidity)) == [weather[id][day] for day in predictor_days]
                z = (permutedims(hcat(temperature, humidity)) .- reference.centre) ./ reference.scale
                expected = variant == "linear" ? z' * weights :
                           climate_response(reshape(weights, :, 4), z, reference.standardised)
                @test [parse(Float64, row["log_reproduction_weather_contribution"]) for row in block] ≈ expected
            end
            if variant == "shared_neural"
                response = [parse(Float64, row["log_reproduction_weather_contribution"]) for row in rows]
                @test isapprox(mean(response), 0; atol=1e-14)
                @test abs(mean(response[1:n])) > 0.01  # Pooled centring retains location offsets.
            end

            parameters["locations"][last(locations)]["weights"][1] += 0.1
            open(io -> TOML.print(io, parameters), parameters_path, "w")
            mismatched = joinpath(directory, "$variant-mismatched")
            @test_throws ArgumentError run_fitted_weather_response(fit, weather_path, mismatched; synthetic=true)
            @test !ispath(mismatched)
        end
    end
end
