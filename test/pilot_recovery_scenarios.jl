using Test

include("../scripts/pilot_recovery_scenarios.jl")

module ScenarioRefit
include("../scripts/pilot_recovery_null_refit.jl")
end

struct ScenarioFixtureWeather
    series::Dict{String,Dict{Date,NTuple{2,Float64}}}
end

Geo.read_weather(weather::ScenarioFixtureWeather) = weather.series
ScenarioRefit.Geo.read_weather(weather::ScenarioFixtureWeather) = weather.series

function write_scenario_fixture_fit(observations, weather, output, variant; hidden_units=nothing, l2_penalty=nothing)
    # These fits supply the saved generating parameters that the scenario test reads.
    inputs = fit_observations(observations, "baseline", IDS)
    raw, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
    panel = training_fit_panel(raw, variant; hidden_units, reference=reference.standardised)
    weights = hidden_units === nothing ? repeat([0.12, -0.02, 0.01, -0.02], length(IDS)) :
              0.1 .* sin.(1:4hidden_units)
    locals = [[log(1.65), 0.7, log(1e-4), log(Geo.is_japan(id) ? 0.002 : 0.06)] for id in IDS]
    parameters = (; weights, locals, shape=15.0, concentration=75.0)
    score = -training_objective(panel, parameters, true; l2_penalty=something(l2_penalty, 0))
    # The teacher tests set the recorded gradient and convergence flag explicitly.
    fit = (; parameters..., score, gradient_maximum=2e-4, iterations=0)
    record = Dict{String,Any}(
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "variant" => variant, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "locations" => collect(IDS), "lag_days" => 0, "screen" => "baseline",
        "synthetic" => false, "training_only" => true,
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "commit" => "fixture", "tracked_changes" => false, "seed" => SEED, "starts" => 1,
    )
    if hidden_units !== nothing
        record["hidden_units"] = hidden_units
        record["l2_penalty"] = l2_penalty
    end
    return write_training_fit(mkdir(output), panel, fit, [fit], record)
end

@testset "Generate recovery scenarios from retained files" begin
    weather = ScenarioFixtureWeather(Dict(id => Dict(day => (sin(i / 30), cos(i / 37))
                                         for (i, day) in enumerate(Geo.opening(id):Day(1):last(TUNING_PERIOD))) for id in IDS))

    function write_fixture_weeks(path, role)
        open(path, "w") do io
            csv(io, "location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end",
                "first_model_day", "last_model_day", "strict_period", "denominator_kind", "denominator", "count")
            for id in IDS
                opening = Geo.opening(id)
                tuning_start = Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
                starts = role == "train" ? (opening + Week(1):Week(1):opening + Week(8)) :
                    (tuning_start:Week(1):tuning_start + Week(1))
                source, kind, denominator = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites", 30) :
                    ("NREVSS:52kb-ccu2", "reported_tests", 100)
                for (i, start) in enumerate(starts)
                    first_day = Dates.value(start - opening) + 1
                    csv(io, id, source, "fixture", "fixture", start, start + Day(6), first_day,
                        first_day + 6, role, kind, denominator, i + 2)
                end
            end
        end
    end

    mktempdir() do directory
        for id in IDS
            demo = joinpath(directory, "$id.csv")
            open(demo, "w") do io
                csv(io, "date", "population", "births")
                for day in Geo.opening(id):Day(1):(last(TUNING_PERIOD) + Day(1))
                    csv(io, day, 100_000, 0)
                end
            end
            sidecar = Dict("output_sha256" => digest(demo))
            country = Geo.is_japan(id) ? "jp" : "us"
            for kind in ("population", "births")
                sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "$country-$kind.csv"))
            end
            open(io -> TOML.print(io, sidecar), demo * ".toml", "w")
        end
        training, tuning = joinpath.(directory, ("training.csv", "tuning.csv"))
        write_fixture_weeks(training, "train")
        write_fixture_weeks(tuning, "tune")
        training_inputs = RetainedObservationFiles(directory, training, nothing)
        fit = joinpath(directory, "harmonic")
        write_scenario_fixture_fit(training_inputs, weather, fit, "no_climate")
        observations = RetainedObservationFiles(directory, training, tuning)
        unopened_inputs = RetainedObservationFiles(directory, "unopened-training", "unopened-tuning")

        configured, positional, config_path = joinpath.(directory, ("configured", "positional", "scenario.toml"))
        config = Dict("scenario" => "fitted", "source_variant" => "no_climate", "seed" => 202612141, "replicates" => 2)
        open(io -> TOML.print(io, config), config_path, "w")
        run_configured_recovery_scenario(observations, weather, fit, configured, config_path)
        run_pilot_recovery_scenario(observations, weather, fit, positional, "fitted", 202612141; replicates=2)
        configured_record = TOML.parsefile(joinpath(configured, "run.toml"))
        @test configured_record["run_configuration"] == config
        @test configured_record["run_configuration_sha256"] == digest(config_path)
        @test configured_record["training_observations_sha256"] == digest(training)
        @test configured_record["tuning_observations_sha256"] == digest(tuning)
        @test !haskey(configured_record, "weekly_sha256")
        @test configured_record["weeks_sha256"] == digest(joinpath(positional, "weeks.csv"))
        @test length(readlines(joinpath(configured, "weeks.csv"))) == 81

        configs = joinpath(ROOT, "configs", "m4")
        shifted = joinpath(directory, "us-pcr-odds-shift")
        run_pilot_recovery_scenario(observations, weather, fit, shifted, "us_pcr_odds_shift", 202612173;
                                    replicates=1)
        shifted_record = TOML.parsefile(joinpath(shifted, "run.toml"))
        @test shifted_record["us_pcr_odds_shift"] == Dict("first_week_start" => "2016-07-01",
                                                         "odds_multiplier" => 1 / 1.5)
        @test !haskey(shifted_record, "japan_reporting_shift")
        refit_config = TOML.parsefile(joinpath(configs, "recovery-simple-refits.toml"))
        merge!(refit_config, Dict("starts" => 1, "maximum_iterations" => 5, "last_replicate" => 1))
        refit_path, refits = joinpath.(directory, ("refit.toml", "refits"))
        open(io -> TOML.print(io, refit_config), refit_path, "w")
        refit_inputs = ScenarioRefit.RetainedObservationFiles(directory, training, tuning)
        ScenarioRefit.run_configured_null_refit(refit_inputs, weather, shifted, refits, refit_path)
        refit_record = TOML.parsefile(joinpath(refits, "run.toml"))
        @test refit_record["scenario"] == "us_pcr_odds_shift"
        @test refit_record["tuning_observations_sha256"] == digest(tuning)
        @test Set(fit["variant"] for fit in refit_record["fit_diagnostics"]) == Set(("no_climate", "linear"))
        @test length(readlines(joinpath(refits, "locations.csv"))) == 9

        for invalid in (merge(config, Dict("seed" => true)), merge(config, Dict("replicates" => 0)),
                        merge(config, Dict("scenario" => "unknown")), merge(config, Dict("unexpected" => 7)),
                        merge(config, Dict("source_variant" => "linear")))
            open(io -> TOML.print(io, invalid), config_path, "w")
            @test_throws ArgumentError run_configured_recovery_scenario(observations, weather, fit,
                                                                         configured * "-invalid", config_path)
            @test !ispath(configured * "-invalid")
        end

        harmonic_config = joinpath(configs, "recovery-harmonic-scenario.toml")
        harmonic_record_path, harmonic_parameters_path = joinpath.(fit, ("run.toml", "parameters.toml"))
        harmonic = TOML.parsefile(harmonic_record_path)
        parameters = TOML.parsefile(harmonic_parameters_path)
        invalid_design_error = ArgumentError("configured recovery requires the four pilot locations and zero weather lag")
        invalid_output = configured * "-invalid"
        open(io -> TOML.print(io, merge(harmonic, Dict("lag_days" => 1))), harmonic_record_path, "w")
        @test_throws invalid_design_error run_configured_recovery_scenario(
            unopened_inputs, weather, fit, invalid_output, harmonic_config)
        @test !ispath(invalid_output)
        open(io -> TOML.print(io, merge(harmonic, Dict("locations" => [first(IDS)]))), harmonic_record_path, "w")
        subset_parameters = merge(parameters, Dict("locations" => Dict(first(IDS) => parameters["locations"][first(IDS)])))
        open(io -> TOML.print(io, subset_parameters), harmonic_parameters_path, "w")
        @test_throws invalid_design_error run_configured_recovery_scenario(
            unopened_inputs, weather, fit, invalid_output, harmonic_config)
        @test !ispath(invalid_output)
        open(io -> TOML.print(io, harmonic), harmonic_record_path, "w")
        open(io -> TOML.print(io, parameters), harmonic_parameters_path, "w")

        teacher = joinpath(directory, "teacher")
        write_scenario_fixture_fit(training_inputs, weather, teacher, "shared_neural"; hidden_units=4, l2_penalty=0.1)
        teacher_record_path = joinpath(teacher, "run.toml")
        teacher_record = TOML.parsefile(teacher_record_path)
        selected = teacher_record["selected_fit"]
        teacher_path = joinpath(configs, "recovery-shared-teacher-scenario.toml")
        convergence_error = ArgumentError(
            "configured recovery requires a converged shared-neural teacher with maximum absolute gradient at most 1e-4")
        for (gradient, flag) in ((2e-4, false), (2e-4, true), (1e-4, false))
            selected["gradient_maximum"], selected["converged"] = gradient, flag
            open(io -> TOML.print(io, teacher_record), teacher_record_path, "w")
            @test_throws convergence_error run_configured_recovery_scenario(
                unopened_inputs, weather, teacher, invalid_output, teacher_path)
            @test !ispath(invalid_output)
        end
        # Exercise the inclusive convergence bound independently of optimizer behavior on the fixture.
        selected["gradient_maximum"], selected["converged"] = 1e-4, true
        open(io -> TOML.print(io, teacher_record), teacher_record_path, "w")
        for (name, generator, label, seed) in (
            ("reporting-shift", fit, "japan_reporting_shift", 202612142),
            ("shared-teacher", teacher, "fitted", 202612144),
        )
            path = joinpath(configs, "recovery-$name-scenario.toml")
            from_config, from_args = joinpath.(directory, (name * "-config", name * "-args"))
            run_configured_recovery_scenario(observations, weather, generator, from_config, path)
            run_pilot_recovery_scenario(observations, weather, generator, from_args, label, seed)
            record = TOML.parsefile(joinpath(from_config, "run.toml"))
            @test record["run_configuration_sha256"] == digest(path)
            @test record["weeks_sha256"] == digest(joinpath(from_args, "weeks.csv"))
            @test record["replicates"] == 10
        end

        teacher_config = TOML.parsefile(joinpath(configs, "recovery-shared-teacher-scenario.toml"))
        for (key, wrong) in (("source_hidden_units", 2), ("source_l2_penalty", 1.0))
            open(io -> TOML.print(io, merge(teacher_config, Dict(key => wrong))), config_path, "w")
            @test_throws ArgumentError("configured $key does not match the generating fit") run_configured_recovery_scenario(
                observations, weather, teacher, configured * "-invalid", config_path)
            @test !ispath(configured * "-invalid")
        end
    end
end
