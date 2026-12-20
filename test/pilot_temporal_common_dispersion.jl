module TestTemporalCommonDispersion

using Test
include("../scripts/pilot_temporal_common_dispersion.jl")

@testset "Temporal common dispersion on synthetic data" begin
    mktempdir() do directory
        roles = ("baseline", "comparison")
        settings = Dict(
            "baseline" => Dict("training_run_sha256" => "a"^64, "training_parameters_sha256" => "b"^64),
            "comparison" => Dict("training_run_sha256" => "c"^64, "training_parameters_sha256" => "d"^64),
        )
        config = joinpath(directory, "config.toml")
        open(io -> TOML.print(io, settings), config, "w")
        inventory = TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml"))
        weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
        exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]
        keys = ("JP-01,2018-01-01,2018-01-07", "JP-47,2018-01-01,2018-01-07",
                "hhs1,2018-01-07,2018-01-13", "hhs5,2018-01-07,2018-01-13",
                "hhs5,2018-01-14,2018-01-20")
        point_fields = (("1.2000", "0.4", "2.500e-1", "7.000e-1", "0.000"),
                        ("2.5000", "0.05", "0.3", "0.6000", "0.10"))
        shapes = ("2.0", "7.0")
        concentrations = ("3.0", "8.0")

        function distributions(forecast, dispersion)
            return map(enumerate(keys)) do (i, key)
                point = point_fields[forecast][i]
                law = i <= 2 ? "nb2,$point,$(shapes[dispersion]),," :
                      "beta_binomial,,,$point,$(concentrations[dispersion])"
                return "none,$key,$law"
            end
        end

        function write_primary(role, rows; property_overrides=Dict(), name=role)
            file = joinpath(directory, "$name.csv")
            write(file, join((SCORE_DISTRIBUTION_HEADER, rows...), '\n') * "\n")
            pin = score_digest(read(file))
            producer = merge(settings[role], Dict(
                "role" => role, "target" => "none", "screen" => "baseline", "synthetic" => true,
                "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => exposure_pin,
                "prediction_sha256" => pin, "evaluation_score_inputs_sha256" => pin,
            ), property_overrides)
            path = joinpath(directory, "$name.toml")
            open(io -> TOML.print(io, producer), path, "w")
            return (path, score_digest(read(path)), file, pin)
        end

        baseline = write_primary("baseline", distributions(1, 1))
        comparison = write_primary("comparison", reverse(distributions(2, 2)))
        output = joinpath(directory, "pairs")
        script = joinpath(SCORE_ROOT, "scripts", "pilot_temporal_common_dispersion.jl")
        julia = Base.julia_cmd()
        run(`$julia --startup-file=no --project=$SCORE_ROOT $script --config $config $baseline $comparison $output`)

        observations = joinpath(directory, "synthetic-observations.csv")
        open(observations, "w") do io
            println(io, SCORE_OBSERVATION_HEADER)
            for (i, key) in enumerate(keys)
                location, start, stop = split(key, ',')
                japan = i <= 2
                source = japan ? "NESID" : "NREVSS:52kb-ccu2"
                kind = japan ? "paediatric_sentinel_sites" : "reported_tests"
                n, count = i == 5 ? (10, 0) : (10, 1)
                println(io, "$location,$source,synthetic,week,$start,$stop,1,7,holdout,$kind,$n,$count")
            end
        end
        observation_pin = score_digest(read(observations))
        for (dispersion, source_role) in enumerate(roles), (forecast, role) in enumerate(roles)
            destination = joinpath(output, "$source_role-dispersion", role)
            producer_path, csv = joinpath.(destination, ("run.toml", "distributions.csv"))
            @test readlines(csv) == [SCORE_DISTRIBUTION_HEADER; distributions(forecast, dispersion)]
            pin = score_digest(read(csv))
            producer = TOML.parsefile(producer_path)
            @test producer["role"] == role
            @test producer["dispersion_source_role"] == source_role
            @test producer["synthetic"] === true
            @test producer["primary_predictions"] == Dict(
                primary_role => Dict("run_sha256" => files[2], "distributions_sha256" => files[4])
                for (primary_role, files) in zip(roles, (baseline, comparison))
            )
            @test producer["run_configuration"] == settings
            @test producer["run_configuration_sha256"] == score_digest(read(config))
            @test producer["prediction_sha256"] == producer["evaluation_score_inputs_sha256"] == pin
            score_config = joinpath(SCORE_ROOT, "configs", "frozen", "score-temporal-$role.toml")
            scored = run_configured_evaluation_score(score_config, producer_path, score_digest(read(producer_path)),
                csv, pin, observations, observation_pin, joinpath(directory, "$source_role-$role-score"))
            @test readlines(joinpath(scored, "keys.csv")) == [SCORE_KEY_HEADER; ["none,$key" for key in keys]]
            @test all(isfinite ∘ (line -> parse(Float64, last(split(line, ',')))),
                      readlines(joinpath(scored, "weekly-scores.csv"))[2:end])
        end

        rejected = joinpath(directory, "rejected")
        produce(comparison_input; dest=rejected) = run_temporal_common_dispersion(
            config, baseline..., comparison_input..., dest)
        @test_throws "choose a new common-dispersion output directory" produce(comparison; dest=output)
        @test_throws "SHA-256 mismatch" produce((comparison[1], "0"^64, comparison[3:4]...))
        @test_throws "match the temporal role, screen and release" produce(write_primary("comparison", distributions(2, 2);
            property_overrides=Dict("screen" => "unflagged"), name="wrong-screen"))
        @test_throws "configured temporal fit" produce(write_primary("comparison", distributions(2, 2);
            property_overrides=Dict("training_run_sha256" => "0"^64), name="wrong-fit"))
        @test_throws "identical native weeks" produce(write_primary("comparison", distributions(2, 2)[1:4];
            name="different-weeks"))
        inconsistent = collect(distributions(2, 2))
        inconsistent[end] = replace(inconsistent[end], ",8.0" => ",9.0")
        @test_throws "one fitted dispersion per country" produce(
            write_primary("comparison", inconsistent; name="inconsistent-dispersion"))
        @test !ispath(rejected)
    end
end

end
