using Test
include("../scripts/pilot_temporal_predictions.jl")

module TemporalEvaluationScorer
include("../scripts/pilot_evaluation_score.jl")
end

include("pilot_prediction_fixture.jl")

function write_temporal_fixture(directory)
    (; weather, weather_path, demography_pins) = write_prediction_fixture(directory)
    exposure_path, observations_path = joinpath.(directory, ("exposure.csv", "observations.csv"))
    open(exposure_path, "w") do exposure_io
        open(observations_path, "w") do observations_io
            println(exposure_io, PREDICTION_EXPOSURE_HEADER)
            println(observations_io, PREDICTION_EXPOSURE_HEADER * ",count")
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

@testset "Pinned temporal predictions from outcome-free exposure" begin
    mktempdir() do directory
        fixture = write_temporal_fixture(directory)
        exposure = read(fixture.exposure_path, String)
        @test_throws ArgumentError blind_prediction_weeks(read(fixture.observations_path, String), IDS)
        @test_throws ArgumentError blind_prediction_weeks(
            exposure * split(chomp(exposure), '\n')[2] * "\n", IDS)
        @test length(blind_prediction_weeks(exposure, IDS)) == 8
        observations = plain_csv(read(fixture.observations_path, String))
        for (variant, role) in (("no_climate", "baseline"), ("linear", "comparison"))
            fit = prediction_fixture_fit(directory, variant, fixture)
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
            @test_throws ArgumentError blind_fit_role(invalid, IDS)
            invalid = merge(fit.record, Dict("pcr_background" => "other_tests"))
            @test_throws ArgumentError blind_fit_role(invalid, IDS)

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

@testset "Saved prediction kernels tolerate roundoff" begin
    mktempdir() do directory
        fixture = write_temporal_fixture(directory)
        fit = prediction_fixture_fit(directory, "no_climate", fixture)
        input_files = (directory, fixture.weather_path, fixture.exposure_path)
        run_pin, parameters_pin = digest(fit.run_path), digest(fit.parameters_path)
        baseline = joinpath(directory, "baseline-output")
        run_temporal_predictions(fit.config_path, fit.fit, run_pin, parameters_pin,
                                 input_files..., baseline; fixture.inventory, synthetic=true)

        record = deepcopy(fit.record)
        for key in ("recovery_mass", "japan_delay_mass")
            mass = record[key]
            lag = argmax(mass)
            mass[lag] = nextfloat(mass[lag])
        end
        open(io -> TOML.print(io, record; sorted=true), fit.run_path, "w")
        rounded = joinpath(directory, "roundoff-output")
        @test_throws "SHA-256 mismatch" run_temporal_predictions(fit.config_path, fit.fit, run_pin, parameters_pin,
            input_files..., rounded; fixture.inventory, synthetic=true)
        run_temporal_predictions(fit.config_path, fit.fit, digest(fit.run_path), parameters_pin,
                                 input_files..., rounded; fixture.inventory, synthetic=true)
        @test digest(joinpath(rounded, "distributions.csv")) ==
              digest(joinpath(baseline, "distributions.csv"))

        mass = copy(fit.record["japan_delay_mass"])
        lag = argmax(mass)
        mass[lag] += 1e-9
        mass[lag + 1] -= 1e-9
        negative_mass = copy(fit.record["japan_delay_mass"])
        negative_mass[1] = -negative_mass[1]
        rejected = joinpath(directory, "rejected-output")
        for invalid_mass in (mass, mass[1:end-1], fill("invalid", length(mass)), fill(NaN, length(mass)), negative_mass)
            record["japan_delay_mass"] = invalid_mass
            open(io -> TOML.print(io, record; sorted=true), fit.run_path, "w")
            @test_throws "saved fit and predictor kernel disagree: japan_delay_mass" run_temporal_predictions(
                fit.config_path, fit.fit, digest(fit.run_path), parameters_pin, input_files..., rejected;
                fixture.inventory, synthetic=true)
            @test !ispath(rejected)
        end
    end
end
