using Test
include("../scripts/pilot_temporal_predictions.jl")

module TemporalEvaluationScorer
include("../scripts/pilot_evaluation_score.jl")
end

function write_temporal_fixture(directory)
    weather = Dict{String,Dict{Date,NTuple{2,Float64}}}()
    weather_path = joinpath(directory, "weather.csv")
    demography_pins = Dict()
    open(weather_path, "w") do weather_io
        println(weather_io, "location_id,date,temperature_c,specific_humidity_g_kg")
        for (j, id) in enumerate(IDS)
            days = Geo.opening(id):Day(1):last(TEMPORAL_PERIOD)
            weather[id] = Dict(day => (8 + j + sin(i / 50), 6 + cos(i / 60)) for (i, day) in enumerate(days))
            for day in days
                csv(weather_io, id, day, weather[id][day]...)
            end
            demo_path = joinpath(directory, "$id.csv")
            open(demo_path, "w") do io
                println(io, "date,population,births")
                for day in Geo.opening(id):Day(1):(last(TEMPORAL_PERIOD) + Day(1))
                    csv(io, day, 100_000 + 10_000j, 5)
                end
            end
            demography_pins[id] = digest(demo_path)
            country = Geo.is_japan(id) ? "jp" : "us"
            sidecar = Dict("output_sha256" => demography_pins[id])
            for kind in ("population", "births")
                sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "$country-$kind.csv"))
            end
            open(io -> TOML.print(io, sidecar), demo_path * ".toml", "w")
        end
    end
    exposure_path, observations_path = joinpath.(directory, ("exposure.csv", "observations.csv"))
    open(exposure_path, "w") do exposure_io
        open(observations_path, "w") do observations_io
            println(exposure_io, TEMPORAL_EXPOSURE_HEADER)
            println(observations_io, TEMPORAL_EXPOSURE_HEADER * ",count")
            for id in IDS
                japan = Geo.is_japan(id)
                source, kind = japan ? ("NESID", "paediatric_sentinel_sites") :
                                      ("NREVSS:52kb-ccu2", "reported_tests")
                first_week = Date(2018, 1, japan ? 1 : 7)
                for (i, week) in enumerate((first_week - Week(1)):Week(1):(first_week + Week(2)))
                    first_day = Dates.value(week - Geo.opening(id)) + 1
                    period = i == 1 ? (japan ? "tune" : "") : "holdout"
                    denominator = i == 3 ? 0 : japan ? 20 + i : 100 + 10i
                    fields = (id, source, "synthetic", "synthetic", week, week + Day(6), first_day,
                              first_day + 6, period, kind, denominator)
                    csv(exposure_io, fields...)
                    i in (2, 4) && csv(observations_io, fields..., i + 1)
                end
            end
        end
    end
    inventory = Dict(
        "unresolved" => Dict("climate" => Dict("weekly_panel_sha256" => "a"^64)),
        "pilot_release_receipts" => Dict("sha256" => Dict("evaluation_exposure" => "b"^64)),
        "pilot_prediction_exposure" => Dict("sha256" => Dict("none" => digest(exposure_path))),
        "pilot_demography" => Dict("sha256" => demography_pins),
    )
    return (; weather, weather_path, exposure_path, observations_path, inventory, demography_pins)
end

function temporal_fixture_fit(directory, variant, fixture)
    model = variant == "no_climate" ? "harmonic" : "linear"
    config_path = joinpath(ROOT, "configs", "m4", "$model-temporal.toml")
    config = TOML.parsefile(config_path)
    fit = mkdir(joinpath(directory, model))
    run_path, parameters_path = joinpath.(fit, ("run.toml", "parameters.toml"))
    reference = Geo.weather_reference(fixture.weather, IDS)
    weights = variant == "no_climate" ? [0.2, -0.1, 0.04, -0.07] : [0.2, -0.1]
    locals = Dict(id => Dict("weights" => weights, "log_intercept" => log(1.5),
                            "opening_susceptible_fraction" => 0.7,
                            "daily_prehistory_fraction" => 1e-4, "reporting_scale" => 0.004)
                  for id in IDS)
    parameters = Dict("locations" => locals, "japan_nb2_shape" => 12.0, "pcr_concentration" => 75.0)
    record = merge(config, Dict(
        "training_only" => true, "synthetic" => true,
        "run_configuration_sha256" => digest(config_path),
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "weather_sha256" => digest(fixture.weather_path), "demography_sha256" => fixture.demography_pins,
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "selected_fit" => Dict("converged" => true, "gradient_maximum" => 1e-6),
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "pcr_background" => "reported_tests",
    ))
    open(io -> TOML.print(io, record; sorted=true), run_path, "w")
    open(io -> TOML.print(io, parameters; sorted=true), parameters_path, "w")
    return (; config_path, fit, run_path, parameters_path, reference, record, parameters, weights)
end

@testset "Pinned temporal predictions from outcome-free exposure" begin
    mktempdir() do directory
        fixture = write_temporal_fixture(directory)
        exposure = read(fixture.exposure_path, String)
        @test_throws ArgumentError temporal_prediction_weeks(read(fixture.observations_path, String))
        @test_throws ArgumentError temporal_prediction_weeks(
            exposure * split(chomp(exposure), '\n')[2] * "\n")
        @test length(temporal_prediction_weeks(exposure)) == 8
        observations = plain_csv(read(fixture.observations_path, String))
        for (variant, role) in (("no_climate", "baseline"), ("linear", "comparison"))
            fit = temporal_fixture_fit(directory, variant, fixture)
            output = joinpath(directory, "$role-output")
            pins = (digest(fit.run_path), digest(fit.parameters_path))
            input_files = (directory, fixture.weather_path, fixture.exposure_path)
            @test_throws ArgumentError run_temporal_predictions(fit.config_path, fit.fit, pins[1], "c"^64,
                input_files..., output; fixture.inventory, synthetic=true)
            @test !ispath(output)
            @test_throws ArgumentError run_temporal_predictions(fit.config_path, fit.fit, pins...,
                directory, fixture.weather_path, fixture.observations_path, output; fixture.inventory, synthetic=true)
            @test !ispath(output)
            altered_config = joinpath(directory, "$role-training.toml")
            write(altered_config, read(fit.config_path, String) * "\n# Equal settings, different recipe bytes.\n")
            @test_throws ArgumentError run_temporal_predictions(altered_config, fit.fit, pins...,
                input_files..., output; fixture.inventory, synthetic=true)
            @test !ispath(output)
            invalid = deepcopy(fit.record)
            invalid["selected_fit"]["gradient_maximum"] = 1e-3
            @test_throws ArgumentError temporal_fit_role(invalid)
            invalid = merge(fit.record, Dict("pcr_background" => "other_tests"))
            @test_throws ArgumentError temporal_fit_role(invalid)

            run_temporal_predictions(fit.config_path, fit.fit, pins..., input_files..., output;
                                     fixture.inventory, synthetic=true)
            distribution_file, record_file = joinpath.(output, ("distributions.csv", "run.toml"))
            record = TOML.parsefile(record_file)
            distributions = plain_csv(read(distribution_file, String))
            @test record["synthetic"]
            @test record["role"] == role
            @test record["target"] == "none"
            @test record["screen"] == "baseline"
            @test record["prediction_sha256"] == record["evaluation_score_inputs_sha256"] == digest(distribution_file)
            @test record["training_run_sha256"] == pins[1]
            @test record["training_parameters_sha256"] == pins[2]
            @test record["run_configuration_sha256"] == digest(fit.config_path)
            @test length(distributions) == length(observations)
            expected_masses = Float64[]
            for id in IDS
                observed = filter(row -> row["location_id"] == id, observations)
                emitted = filter(row -> row["location_id"] == id, distributions)
                days = Geo.opening(id):Day(1):Date(last(observed)["week_end"])
                days_by_week = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in observed]
                demography = constant_demography(100_000.0 + 10_000 * findfirst(==(id), IDS), length(days);
                                                  births_per_day=5)
                features = if variant == "no_climate"
                    phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / 365.25 for day in days]
                    permutedims(hcat(sin.(phase), cos.(phase), sin.(2phase), cos.(2phase)))
                else
                    (Geo.weather_matrix(fixture.weather[id], days) .- fit.reference.centre) ./ fit.reference.scale
                end
                japan = Geo.is_japan(id)
                delay = japan ? DELAYS.japan : DELAYS.us
                daily = training_reports(fit.weights, features, demography, MODEL, delay;
                    intercept=log(1.5), susceptible_fraction=0.7, prehistory_daily_fraction=1e-4,
                    log_reporting=log(0.004), waning=WANING, importation_fraction=IMPORTATION_FRACTION,
                    prehistory_days=HISTORY_DAYS).daily
                for (row, expected, week) in zip(emitted, observed, days_by_week)
                    @test row["week_start"] == expected["week_start"]
                    @test row["week_end"] == expected["week_end"]
                    n, y = parse.(Int, (expected["denominator"], expected["count"]))
                    forecast = sum(daily[week])
                    if japan
                        @test row["family"] == "nb2"
                        @test parse(Float64, row["expected_reports"]) ≈ forecast * n
                        @test parse(Float64, row["nb2_shape"]) == 12
                        obs = JapanObservation(y, SentinelSites(n, ReportingUnknown))
                        push!(expected_masses, observation_loglikelihood(obs, NB2(forecast * n, 12)))
                    else
                        @test row["family"] == "beta_binomial"
                        p = forecast / (forecast + n)
                        @test parse(Float64, row["probability"]) ≈ p
                        @test parse(Float64, row["concentration"]) == 75
                        obs = USObservation(PCR, y, ReportedTests(PCR, n))
                        push!(expected_masses, observation_loglikelihood(obs, BetaBinomialPositivity(p, 75)))
                    end
                end
            end
            scoring_path = joinpath(ROOT, "configs", "m4", "score-temporal-$role.toml")
            scorer_config = (; config=TOML.parsefile(scoring_path), sha256=digest(scoring_path))
            score = joinpath(directory, "$role-score")
            TemporalEvaluationScorer.run_evaluation_score("none", "baseline", role,
                record_file, digest(record_file), distribution_file, digest(distribution_file),
                fixture.observations_path, digest(fixture.observations_path), score;
                inventory=fixture.inventory, configuration=scorer_config)
            scored = plain_csv(read(joinpath(score, "weekly-scores.csv"), String))
            masses = [parse(Float64, row["log_mass"]) for row in scored]
            @test length(masses) == length(expected_masses)
            @test maximum(abs.(masses .- expected_masses)) < 1e-10
            @test TOML.parsefile(joinpath(score, "run.toml"))["synthetic"]
        end
    end
end
