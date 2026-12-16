using Test

include("../scripts/pilot_recovery_scenarios.jl")

struct ScenarioFixtureWeather
    series::Dict{String,Dict{Date,NTuple{2,Float64}}}
end

Geo.read_weather(weather::ScenarioFixtureWeather) = weather.series

@testset "Generate recovery scenarios from retained files" begin
    id = "JP-01"
    opening = Geo.opening(id)
    days = opening:Day(1):last(TUNING_PERIOD)
    weather = ScenarioFixtureWeather(Dict(id => Dict(day => (sin(i / 30), cos(i / 37)) for (i, day) in enumerate(days))))

    function write_fixture_weeks(path, starts, role)
        open(path, "w") do io
            csv(io, "location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end",
                "first_model_day", "last_model_day", "strict_period", "denominator_kind", "denominator", "count")
            for (i, start) in enumerate(starts)
                first_day = Dates.value(start - opening) + 1
                csv(io, id, "NESID", "fixture", "fixture", start, start + Day(6), first_day,
                    first_day + 6, role, "paediatric_sentinel_sites", 30, i + 2)
            end
        end
    end

    mktempdir() do directory
        demo = joinpath(directory, "$id.csv")
        open(demo, "w") do io
            csv(io, "date", "population", "births")
            for day in opening:Day(1):(last(days) + Day(1))
                csv(io, day, 100_000, 0)
            end
        end
        sidecar = Dict("output_sha256" => digest(demo))
        for kind in ("population", "births")
            sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "jp-$kind.csv"))
        end
        open(io -> TOML.print(io, sidecar), demo * ".toml", "w")
        training, tuning = joinpath.(directory, ("training.csv", "tuning.csv"))
        write_fixture_weeks(training, Date(2013, 1, 7):Week(1):Date(2013, 2, 25), "train")
        write_fixture_weeks(tuning, (Date(2017, 1, 2), Date(2017, 1, 9)), "tune")
        fit = joinpath(directory, "harmonic")
        run_training_fit(RetainedObservationFiles(directory, training, nothing), weather, fit;
                         variant="no_climate", japan_law="nb2_offset", pcr_law="beta_binomial",
                         lag=0, locations=[id], starts=1, iterations=5)
        observations = RetainedObservationFiles(directory, training, tuning)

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
        @test length(readlines(joinpath(configured, "weeks.csv"))) == 21

        for invalid in (merge(config, Dict("seed" => true)), merge(config, Dict("replicates" => 0)),
                        merge(config, Dict("scenario" => "unknown")), merge(config, Dict("unexpected" => 7)),
                        merge(config, Dict("source_variant" => "linear")))
            open(io -> TOML.print(io, invalid), config_path, "w")
            @test_throws ArgumentError run_configured_recovery_scenario(observations, weather, fit,
                                                                         configured * "-invalid", config_path)
            @test !ispath(configured * "-invalid")
        end

        configs = joinpath(ROOT, "configs", "m4")
        teacher = joinpath(directory, "teacher")
        run_training_fit(RetainedObservationFiles(directory, training, nothing), weather, teacher;
                         variant="shared_neural", japan_law="nb2_offset", pcr_law="beta_binomial",
                         lag=0, locations=[id], starts=1, iterations=5, hidden_units=4, l2_penalty=0.1)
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
