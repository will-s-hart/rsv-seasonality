using Test
include("../scripts/pilot_temporal_predictions.jl")
include("pilot_prediction_fixture.jl")

@testset "Preregistered temporal shared neural" begin
    mktempdir() do directory
        fixture = write_prediction_fixture(directory)
        base = prediction_fixture_fit(directory, "linear", fixture)
        config_path = joinpath(ROOT, "configs", "m5", "shared-neural-temporal.toml")
        config = TOML.parsefile(config_path)
        record = merge(base.record, config, Dict("run_configuration_sha256" => digest(config_path)))
        record["selected_fit"]["gradient_maximum"] = 1e-4
        weights = [0.22 -0.31 0.19 0.5; -0.06 0.45 -0.17 0.3;
                   0.38 0.11 0.41 -0.6; 0.16 -0.09 0.32 0.7]
        parameters = base.parameters
        parameters["weights"] = vec(weights)
        for local_fit in values(parameters["locations"])
            local_fit["weights"] = vec(weights)
        end
        open(io -> TOML.print(io, parameters), base.parameters_path, "w")
        parameter_pin = digest(base.parameters_path)
        @test_throws ArgumentError blind_fit_role(record, IDS)

        exposure_path = joinpath(directory, "exposure.csv")
        open(exposure_path, "w") do io
            println(io, PREDICTION_EXPOSURE_HEADER)
            for id in IDS
                japan = Geo.is_japan(id)
                source, kind = japan ? ("NESID", "paediatric_sentinel_sites") :
                                       ("NREVSS:52kb-ccu2", "reported_tests")
                week = Date(2018, 1, japan ? 1 : 7)
                first_day = Dates.value(week - Geo.opening(id)) + 1
                csv(io, id, source, "synthetic", "synthetic", week, week + Day(6), first_day,
                    first_day + 6, "holdout", kind, japan ? 26 : 230)
            end
        end
        inventory = Dict(
            "unresolved" => Dict("climate" => Dict("weekly_panel_sha256" => "a"^64)),
            "pilot_prediction_exposure" => Dict("sha256" => Dict("none" => digest(exposure_path))),
            "pilot_demography" => Dict("sha256" => fixture.demography_pins),
        )
        function predict(configuration, run, output)
            open(io -> TOML.print(io, run), base.run_path, "w")
            return run_temporal_predictions(configuration, base.fit, digest(base.run_path), parameter_pin,
                directory, fixture.weather_path, exposure_path, output; inventory, synthetic=true)
        end

        rejected = joinpath(directory, "rejected")
        for (converged, gradient) in ((true, nextfloat(1e-4)), (true, NaN), (false, 1e-6))
            invalid = merge(record, Dict("selected_fit" => Dict(
                "converged" => converged, "gradient_maximum" => gradient)))
            @test_throws "must meet the gradient criterion" predict(config_path, invalid, rejected)
            @test !ispath(rejected)
        end
        alternate_path = joinpath(directory, "alternate.toml")
        alternate = merge(config, Dict("l2_penalty" => 1.0))
        open(io -> TOML.print(io, alternate), alternate_path, "w")
        alternate_record = merge(record, alternate, Dict("run_configuration_sha256" => digest(alternate_path)))
        @test_throws "expected the preregistered" predict(alternate_path, alternate_record, rejected)
        @test !ispath(rejected)

        output = predict(config_path, record, joinpath(directory, "prediction"))
        produced = TOML.parsefile(joinpath(output, "run.toml"))
        distribution_path = joinpath(output, "distributions.csv")
        @test produced["role"] == "shared-neural"
        @test produced["run_configuration"] == config
        @test produced["run_configuration_sha256"] == digest(config_path)
        @test produced["training_run_sha256"] == digest(base.run_path)
        @test produced["training_parameters_sha256"] == parameter_pin
        @test produced["prediction_sha256"] == digest(distribution_path)
        distributions = plain_csv(read(distribution_path, String))
        @test [row["location_id"] for row in distributions] == collect(IDS)

        # Calculate the centred four-unit response independently of the production reshape.
        raw_response(x, q) = sum(a * tanh(wt * x + wq * q + bias)
                                 for (wt, wq, bias, a) in eachrow(weights))
        (; centre, scale, standardised) = base.reference
        mean_response = sum(raw_response(x, q) for (x, q) in eachcol(standardised)) / size(standardised, 2)
        for (j, row) in enumerate(distributions)
            id = row["location_id"]
            japan = Geo.is_japan(id)
            days = Geo.opening(id):Day(1):Date(row["week_end"])
            weather = (Geo.weather_matrix(fixture.weather[id], days) .- centre) ./ scale
            features = reshape([raw_response(x, q) - mean_response for (x, q) in eachcol(weather)], 1, :)
            demography = constant_demography(100_000.0 + 10_000j, length(days); births_per_day=5)
            delay = japan ? DELAYS.japan : DELAYS.us
            daily = training_reports([1.0], features, demography, MODEL, delay;
                intercept=log(1.5), susceptible_fraction=0.7, prehistory_daily_fraction=1e-4,
                log_reporting=log(0.004), waning=WANING, importation_fraction=IMPORTATION_FRACTION,
                prehistory_days=HISTORY_DAYS).daily
            forecast = sum(daily[end-6:end])
            if japan
                @test row["family"] == "nb2"
                @test parse(Float64, row["expected_reports"]) ≈ 26 * forecast
                @test parse(Float64, row["nb2_shape"]) == 12
            else
                @test row["family"] == "beta_binomial"
                @test parse(Float64, row["probability"]) ≈ forecast / (forecast + 230)
                @test parse(Float64, row["concentration"]) == 75
            end
        end
    end
end
