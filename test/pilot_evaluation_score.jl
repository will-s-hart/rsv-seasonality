using Test

include(joinpath(@__DIR__, "..", "scripts", "pilot_evaluation_score.jl"))

@testset "Primary pilot evaluation score on synthetic observations" begin
    mktempdir() do folder
        observations = joinpath(folder, "observations.csv")
        distributions = joinpath(folder, "distributions.csv")
        producer_path = joinpath(folder, "producer.toml")
        output = joinpath(folder, "score")
        prediction_pin = repeat("1", 64)
        inventory = TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml"))
        weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
        exposure_pin = inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"]
        prediction_exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]
        producer = Dict("synthetic" => true, "target" => "none", "weekly_sha256" => weekly_pin,
                        "prediction_exposure_sha256" => prediction_exposure_pin, "prediction_sha256" => prediction_pin)
        observations_text = """
            location_id,source_id,source_version,source_week_code,week_start,week_end,first_model_day,last_model_day,strict_period,denominator_kind,denominator,count
            JP-47,NESID,synthetic,201801,2018-01-01,2018-01-07,1828,1834,holdout,paediatric_sentinel_sites,20,1
            JP-01,NESID,synthetic,201801,2018-01-01,2018-01-07,1828,1834,holdout,paediatric_sentinel_sites,3,2
            hhs5,NREVSS:52kb-ccu2,synthetic,201802,2018-01-07,2018-01-13,1835,1841,holdout,reported_tests,4,2
            hhs5,NREVSS:52kb-ccu2,synthetic,201803,2018-01-14,2018-01-20,1842,1848,holdout,reported_tests,4,0
            hhs1,NREVSS:52kb-ccu2,synthetic,201802,2018-01-07,2018-01-13,1835,1841,holdout,reported_tests,4,2
            """
        distributions_text = """
            target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration
            none,hhs5,2018-01-14,2018-01-20,beta_binomial,,,0,2
            none,hhs1,2018-01-07,2018-01-13,beta_binomial,,,0.5,2
            none,JP-01,2018-01-01,2018-01-07,nb2,4,2,,
            none,JP-47,2018-01-01,2018-01-07,nb2,0,2,,
            none,hhs5,2018-01-07,2018-01-13,binomial,,,0.5,
            """
        write(observations, observations_text)
        write(distributions, distributions_text)
        observations_pin = score_digest(read(observations))
        distributions_pin = score_digest(read(distributions))
        function write_producer(record)
            open(io -> TOML.print(io, record; sorted=true), producer_path, "w")
            return score_digest(read(producer_path))
        end
        producer["evaluation_score_inputs_sha256"] = distributions_pin
        producer_pin = write_producer(producer)
        cli = `$(Base.julia_cmd()) --startup-file=no --project=$SCORE_ROOT $(joinpath(SCORE_ROOT, "scripts", "pilot_evaluation_score.jl"))`
        run(`$cli none baseline baseline $producer_path $producer_pin $distributions $distributions_pin $observations $observations_pin $output`)

        keys_path = joinpath(output, "keys.csv")
        score_path = joinpath(output, "weekly-scores.csv")
        keys_lines, score_lines = readlines(keys_path), readlines(score_path)
        @test keys_lines == [
            "target,location_id,week_start,week_end",
            "none,JP-01,2018-01-01,2018-01-07", "none,JP-47,2018-01-01,2018-01-07",
            "none,hhs1,2018-01-07,2018-01-13", "none,hhs5,2018-01-07,2018-01-13",
            "none,hhs5,2018-01-14,2018-01-20",
        ]
        @test first(score_lines) == "target,location_id,week_start,week_end,log_mass"
        @test [first(rsplit(line, ','; limit=2)) for line in score_lines[2:end]] == keys_lines[2:end]
        masses = [parse(Float64, last(rsplit(line, ','; limit=2))) for line in score_lines[2:end]]
        @test masses[1] ≈ log(4 / 27)
        @test masses[2] == -Inf
        @test masses[3] ≈ log(1 / 5)
        @test masses[4] ≈ log(3 / 8)
        @test masses[5] == 0
        record = TOML.parsefile(joinpath(output, "run.toml"))
        expected = Dict(
            "target" => "none", "screen" => "baseline", "role" => "baseline", "synthetic" => true,
            "weekly_sha256" => weekly_pin, "evaluation_exposure_sha256" => exposure_pin,
            "prediction_exposure_sha256" => prediction_exposure_pin, "prediction_sha256" => prediction_pin,
            "prediction_run_sha256" => producer_pin, "evaluation_observations_sha256" => observations_pin,
            "evaluation_score_inputs_sha256" => distributions_pin,
            "evaluation_keys_sha256" => score_digest(read(keys_path)),
            "evaluation_scores_sha256" => score_digest(read(score_path)),
        )
        @test all(record[key] == value for (key, value) in expected)
        @test occursin(r"^[a-f0-9]{40}$", record["commit"])
        @test record["started_at_utc"] <= record["observations_accessed_at_utc"] <= record["finished_at_utc"]

        invalid = joinpath(folder, "invalid")
        score(output, distribution_pin, observation_pin; run_pin=producer_pin, observation_path=observations) = run_evaluation_score(
            "none", "baseline", "comparison", producer_path, run_pin, distributions, distribution_pin,
            observation_path, observation_pin, output; inventory,
        )
        @test_throws ArgumentError score(output, distributions_pin, observations_pin)
        @test_throws ArgumentError score(invalid, repeat("0", 64), observations_pin)
        @test_throws ArgumentError score(invalid, distributions_pin, repeat("0", 64))
        @test !ispath(invalid)

        # The producer may identify the exact weekly distribution CSV as its prediction artifact.
        direct_producer = copy(producer)
        delete!(direct_producer, "evaluation_score_inputs_sha256")
        direct_producer["prediction_sha256"] = distributions_pin
        direct_pin = write_producer(direct_producer)
        direct_output = score(joinpath(folder, "direct"), distributions_pin, observations_pin; run_pin=direct_pin)
        @test read(joinpath(direct_output, "weekly-scores.csv")) == read(score_path)

        original = "none,hhs5,2018-01-07,2018-01-13,binomial,,,0.5,"
        write(distributions, replace(distributions_text, original => replace(original, "0.5" => "0.25")))
        replacement_pin = score_digest(read(distributions))
        unreleased = joinpath(folder, "unreleased.csv")
        @test_throws "blind distributions differ from the producer evaluation distribution SHA-256" score(
            invalid, replacement_pin, observations_pin; run_pin=direct_pin, observation_path=unreleased,
        )
        write_producer(producer)
        @test_throws "blind distributions differ from the producer evaluation distribution SHA-256" score(
            invalid, replacement_pin, observations_pin; observation_path=unreleased,
        )
        @test_throws "distributions.csv: SHA-256 mismatch" score(
            invalid, distributions_pin, observations_pin; observation_path=unreleased,
        )
        explicit_producer = merge(producer, Dict("prediction_sha256" => replacement_pin))
        @test_throws "blind distributions differ from the producer evaluation distribution SHA-256" score(
            invalid, replacement_pin, observations_pin; run_pin=write_producer(explicit_producer), observation_path=unreleased,
        )
        invalid_producer = merge(explicit_producer, Dict("evaluation_score_inputs_sha256" => "invalid"))
        @test_throws "invalid producer evaluation distribution SHA-256" score(
            invalid, replacement_pin, observations_pin; run_pin=write_producer(invalid_producer), observation_path=unreleased,
        )
        @test !ispath(invalid)

        for (old, new) in (
            "none,hhs5,2018-01-07,2018-01-13,binomial,,,0.5,\n" => "",
            "2018-01-14,2018-01-20" => "2018-01-21,2018-01-27",
            "2018-01-14,2018-01-20" => "2018-01-07,2018-01-13",
            "2018-01-14,2018-01-20" => "2018-01-15,2018-01-21",
            "none,JP-01" => "JP-01,JP-01",
            "nb2,4,2,," => "nb2,4,2,0.5,",
            "binomial,,,0.5," => "binomial,,,0.99999999999999999,",
        )
            write(distributions, replace(distributions_text, old => new))
            amended_pin = score_digest(read(distributions))
            run_pin = write_producer(merge(producer, Dict("evaluation_score_inputs_sha256" => amended_pin)))
            @test_throws ArgumentError score(invalid, amended_pin, observations_pin; run_pin)
            @test !ispath(invalid)
        end
        for dates in ("2017-01-01,2017-01-07", "2019-12-29,2020-01-04")
            write(distributions, replace(distributions_text, "2018-01-07,2018-01-13" => dates))
            write(observations, replace(observations_text, "2018-01-07,2018-01-13" => dates))
            amended_pin = score_digest(read(distributions))
            run_pin = write_producer(merge(producer, Dict("evaluation_score_inputs_sha256" => amended_pin)))
            @test_throws ArgumentError score(invalid, amended_pin, score_digest(read(observations)); run_pin)
            @test !ispath(invalid)
        end
        write(distributions, distributions_text)
        write_producer(producer)
        write(observations, observations_text * last(readlines(IOBuffer(observations_text))) * "\n")
        @test_throws ArgumentError score(invalid, distributions_pin, score_digest(read(observations)))
        @test !ispath(invalid)
    end
end

@testset "Calibrated producer binds the score to the adjusted distributions" begin
    mktempdir() do folder
        producer_path = joinpath(folder, "producer.toml")
        distributions = joinpath(folder, "calibrated.csv")
        observations = joinpath(folder, "observations.csv")
        calibration_pin = repeat("c", 64)
        inventory = TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml"))
        write(distributions, """
            target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration
            hhs5,hhs5,2018-01-07,2018-01-13,beta_binomial,,,0.5,2
            """)
        write(observations, """
            location_id,source_id,source_version,source_week_code,week_start,week_end,first_model_day,last_model_day,strict_period,denominator_kind,denominator,count
            hhs5,NREVSS:52kb-ccu2,synthetic,201802,2018-01-07,2018-01-13,1835,1841,holdout,reported_tests,4,2
            """)
        distributions_pin = score_digest(read(distributions))
        observations_pin = score_digest(read(observations))
        producer = Dict(
            "synthetic" => true, "target" => "hhs5", "screen" => "baseline", "role" => "baseline",
            "weekly_sha256" => inventory["unresolved"]["climate"]["weekly_panel_sha256"],
            "prediction_exposure_sha256" => inventory["pilot_prediction_exposure"]["sha256"]["hhs5"],
            "prediction_sha256" => distributions_pin, "calibration_run_sha256" => calibration_pin,
        )

        function score(record, observation_path, output)
            open(io -> TOML.print(io, record; sorted=true), producer_path, "w")
            producer_pin = score_digest(read(producer_path))
            return run_evaluation_score(
                "hhs5", "baseline", "baseline", producer_path, producer_pin, distributions,
                distributions_pin, observation_path, observations_pin, output; inventory,
            )
        end

        output = score(producer, observations, joinpath(folder, "score"))
        scores = readlines(joinpath(output, "weekly-scores.csv"))
        @test parse(Float64, last(rsplit(last(scores), ','; limit=2))) ≈ log(1 / 5)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["calibration_run_sha256"] == calibration_pin
        @test record["prediction_sha256"] == record["evaluation_score_inputs_sha256"] == distributions_pin

        invalid = joinpath(folder, "invalid")
        unreleased = joinpath(folder, "unreleased.csv")
        for mismatch in ("role" => "comparison", "screen" => "unflagged",
                         "prediction_sha256" => repeat("0", 64), "calibration_run_sha256" => "invalid")
            @test_throws ArgumentError score(merge(producer, Dict(mismatch)), unreleased, invalid)
            @test !ispath(invalid)
        end
    end
end
