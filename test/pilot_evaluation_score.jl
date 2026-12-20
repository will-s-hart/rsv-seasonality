using Test

include(joinpath(@__DIR__, "..", "scripts", "pilot_evaluation_score.jl"))

const SCORE_CONFIGS = joinpath(SCORE_ROOT, "configs", "m4")
const FROZEN_SCORE_CONFIGS = joinpath(SCORE_ROOT, "configs", "frozen")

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
            none,hhs5,2018-01-07,2018-01-13,beta_binomial,,,0.5,4
            """
        write(observations, observations_text)
        write(distributions, distributions_text)
        observations_pin = score_digest(read(observations))
        distributions_pin = score_digest(read(distributions))
        function write_producer(record, path=producer_path)
            open(io -> TOML.print(io, record; sorted=true), path, "w")
            return score_digest(read(path))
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
        @test masses[4] ≈ log(9 / 35)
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
        @test !haskey(record, "run_configuration_sha256")

        temporal_producer_paths = Dict{String,String}()
        temporal_producer_pins = Dict{String,String}()
        for role in ("baseline", "comparison")
            config_path = joinpath(SCORE_CONFIGS, "score-temporal-$role.toml")
            role_path = joinpath(folder, "producer-$role.toml")
            role_producer = merge(producer, Dict("role" => role, "screen" => "baseline"))
            role_pin = write_producer(role_producer, role_path)
            temporal_producer_paths[role] = role_path
            temporal_producer_pins[role] = role_pin
            configured = joinpath(folder, "configured-$role")
            run(`$cli --config $config_path $role_path $role_pin $distributions $distributions_pin $observations $observations_pin $configured`)
            @test read(joinpath(configured, "keys.csv")) == read(keys_path)
            @test read(joinpath(configured, "weekly-scores.csv")) == read(score_path)
            configured_record = TOML.parsefile(joinpath(configured, "run.toml"))
            role_expected = merge(expected, Dict("role" => role, "prediction_run_sha256" => role_pin))
            @test all(configured_record[key] == value for (key, value) in role_expected)
            @test configured_record["run_configuration"] == TOML.parsefile(config_path) ==
                  Dict("target" => "none", "screen" => "baseline", "role" => role, "mode" => "blind")
            @test configured_record["run_configuration_sha256"] == score_digest(read(config_path))
        end
        @test temporal_producer_pins["baseline"] != temporal_producer_pins["comparison"]

        invalid = joinpath(folder, "invalid")
        unreleased = joinpath(folder, "unreleased.csv")
        for role in TEMPORAL_SECONDARY_SCORE_ROLES
            role_config = joinpath(SCORE_ROOT, "configs", "m5", "score-temporal-$role.toml")
            secondary_path = joinpath(folder, "producer-$role.toml")
            secondary_producer = merge(producer, Dict("role" => role, "screen" => "baseline"))
            secondary_pin = write_producer(secondary_producer, secondary_path)
            inputs = (secondary_path, secondary_pin, distributions, distributions_pin)
            secondary_output = run_configured_evaluation_score(
                role_config, inputs..., observations, observations_pin, joinpath(folder, role),
            )
            @test read(joinpath(secondary_output, "weekly-scores.csv")) == read(score_path)
            @test TOML.parsefile(joinpath(secondary_output, "run.toml"))["role"] == role
            @test_throws "secondary scoring requires the configured baseline-screened temporal fold" run_evaluation_score(
                "none", "baseline", role, inputs..., unreleased, observations_pin, invalid,
            )
            configuration = read_pilot_run_config(role_config, (target=String, screen=String, role=String, mode=String))
            @test_throws "secondary scoring requires the configured baseline-screened temporal fold" run_evaluation_score(
                "JP-01", "baseline", role, inputs..., unreleased, observations_pin, invalid; configuration,
            )
            secondary_producer["calibration_run_sha256"] = repeat("2", 64)
            calibrated_pin = write_producer(secondary_producer, secondary_path)
            @test_throws "secondary scoring requires a blind producer" run_configured_evaluation_score(
                role_config, secondary_path, calibrated_pin, distributions, distributions_pin,
                unreleased, observations_pin, invalid,
            )
        end
        @test !ispath(invalid)
        diagnostic = joinpath(folder, "diagnostic.csv")
        write(diagnostic, replace(distributions_text, "beta_binomial,,,0.5,4" => "binomial,,,0.5,"))
        diagnostic_pin = score_digest(read(diagnostic))
        diagnostic_producer_path = joinpath(folder, "producer-diagnostic.toml")
        diagnostic_producer = merge(producer, Dict("role" => "baseline", "screen" => "baseline",
                                                    "evaluation_score_inputs_sha256" => diagnostic_pin))
        diagnostic_producer_pin = write_producer(diagnostic_producer, diagnostic_producer_path)
        diagnostic_inputs = (diagnostic_producer_path, diagnostic_producer_pin, diagnostic, diagnostic_pin)
        diagnostic_output = run_evaluation_score("none", "baseline", "baseline", diagnostic_inputs...,
            observations, observations_pin, joinpath(folder, "diagnostic-score"))
        diagnostic_scores = readlines(joinpath(diagnostic_output, "weekly-scores.csv"))
        @test parse(Float64, last(rsplit(diagnostic_scores[5], ','; limit=2))) ≈ log(3 / 8)
        frozen_config = joinpath(FROZEN_SCORE_CONFIGS, "score-temporal-baseline.toml")
        @test_throws "hhs5: configured evaluation requires beta_binomial" run_configured_evaluation_score(
            frozen_config, diagnostic_inputs..., unreleased, observations_pin, invalid,
        )
        @test !ispath(invalid)

        comparison_config = joinpath(SCORE_CONFIGS, "score-temporal-comparison.toml")
        @test_throws "blind producer uses a different role or screen" run_configured_evaluation_score(
            comparison_config, temporal_producer_paths["baseline"], temporal_producer_pins["baseline"],
            distributions, distributions_pin, unreleased, observations_pin, invalid,
        )
        incomplete_path = joinpath(folder, "producer-incomplete.toml")
        for field in ("role", "screen")
            incomplete = TOML.parsefile(temporal_producer_paths["comparison"])
            delete!(incomplete, field)
            incomplete_pin = write_producer(incomplete, incomplete_path)
            @test_throws "configured blind scoring requires producer role and screen" run_configured_evaluation_score(
                comparison_config, incomplete_path, incomplete_pin, distributions, distributions_pin,
                unreleased, observations_pin, invalid,
            )
        end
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
        configured_direct_path = joinpath(folder, "producer-direct-baseline.toml")
        configured_direct_record = merge(direct_producer, Dict("role" => "baseline", "screen" => "baseline"))
        configured_direct_pin = write_producer(configured_direct_record, configured_direct_path)
        configured_direct = run_configured_evaluation_score(joinpath(SCORE_CONFIGS, "score-temporal-baseline.toml"),
            configured_direct_path, configured_direct_pin, distributions, distributions_pin, observations, observations_pin,
            joinpath(folder, "configured-direct"))
        @test read(joinpath(configured_direct, "weekly-scores.csv")) == read(score_path)

        original = "none,hhs5,2018-01-07,2018-01-13,beta_binomial,,,0.5,4"
        write(distributions, replace(distributions_text, original => replace(original, "0.5" => "0.25")))
        replacement_pin = score_digest(read(distributions))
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
            "$original\n" => "",
            "2018-01-14,2018-01-20" => "2018-01-21,2018-01-27",
            "2018-01-14,2018-01-20" => "2018-01-07,2018-01-13",
            "2018-01-14,2018-01-20" => "2018-01-15,2018-01-21",
            "none,JP-01" => "JP-01,JP-01",
            "nb2,4,2,," => "nb2,4,2,0.5,",
            "beta_binomial,,,0.5,4" => "beta_binomial,,,0.99999999999999999,4",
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

@testset "Configured same-country evaluation matrix" begin
    inventory = TOML.parsefile(joinpath(SCORE_ROOT, "data", "analysis-inputs.toml"))
    for (target, fold) in (("JP-01", "hokkaido"), ("JP-47", "okinawa"), ("hhs1", "hhs1"), ("hhs5", "hhs5"))
        mktempdir() do folder
            japan = is_japan_score(target)
            dates = japan ? "2018-01-01,2018-01-07" : "2018-01-07,2018-01-13"
            observation = japan ? "NESID,synthetic,201801,$dates,1828,1834,holdout,paediatric_sentinel_sites,3,0" :
                "NREVSS:52kb-ccu2,synthetic,201802,$dates,1835,1841,holdout,reported_tests,1,1"
            observations = joinpath(folder, "observations.csv")
            distributions = joinpath(folder, "distributions.csv")
            producer_path = joinpath(folder, "producer.toml")
            write(observations, "$SCORE_OBSERVATION_HEADER\n$target,$observation\n")
            observation_pin = score_digest(read(observations))

            for (role, blind_mean, blind_probability) in (("baseline", 4.0, 0.25), ("comparison", 8.0, 0.5))
                for (mode, scale) in (("blind", 1.0), ("calibrated", 0.5))
                    mean, probability = scale * blind_mean, scale * blind_probability
                    family = japan ? "nb2,$mean,2,," : "beta_binomial,,,$probability,2"
                    write(distributions, "$SCORE_DISTRIBUTION_HEADER\n$target,$target,$dates,$family\n")
                    distribution_pin = score_digest(read(distributions))
                    producer = Dict(
                        "target" => target, "screen" => "baseline", "role" => role, "synthetic" => true,
                        "weekly_sha256" => inventory["unresolved"]["climate"]["weekly_panel_sha256"],
                        "prediction_exposure_sha256" => inventory["pilot_prediction_exposure"]["sha256"][target],
                        "prediction_sha256" => distribution_pin,
                    )
                    if mode == "blind"
                        producer["prediction_sha256"] = repeat("a", 64)
                        producer["evaluation_score_inputs_sha256"] = distribution_pin
                    else
                        producer["calibration_run_sha256"] = repeat("b", 64)
                    end
                    open(io -> TOML.print(io, producer; sorted=true), producer_path, "w")
                    artifacts = (producer_path, score_digest(read(producer_path)), distributions,
                                 distribution_pin, observations, observation_pin)
                    config = joinpath(SCORE_CONFIGS, "score-hold-$fold-$mode-$role.toml")
                    configured = run_configured_evaluation_score(config, artifacts..., joinpath(folder, "$mode-$role"))
                    positional = run_evaluation_score(target, "baseline", role, artifacts...,
                        joinpath(folder, "$mode-$role-positional"))
                    run = TOML.parsefile(joinpath(configured, "run.toml"))
                    @test run["run_configuration"] == TOML.parsefile(config) ==
                          Dict("target" => target, "screen" => "baseline", "role" => role, "mode" => mode)
                    @test run["run_configuration_sha256"] == score_digest(read(config))
                    @test run["prediction_sha256"] == producer["prediction_sha256"]
                    @test run["evaluation_score_inputs_sha256"] == distribution_pin
                    @test get(run, "calibration_run_sha256", nothing) == get(producer, "calibration_run_sha256", nothing)
                    @test read(joinpath(configured, "keys.csv")) == read(joinpath(positional, "keys.csv"))
                    scores = joinpath(configured, "weekly-scores.csv")
                    @test read(scores) == read(joinpath(positional, "weekly-scores.csv"))
                    expected_mass = japan ? 2 * log(2 / (2 + mean)) : log(probability)
                    @test parse(Float64, last(rsplit(last(readlines(scores)), ','; limit=2))) ≈ expected_mass
                end
            end
        end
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

        function configured(record, mode; fold="hhs5", pin=distributions_pin)
            open(io -> TOML.print(io, record; sorted=true), producer_path, "w")
            config = joinpath(SCORE_CONFIGS, "score-hold-$fold-$mode-baseline.toml")
            return run_configured_evaluation_score(config, producer_path, score_digest(read(producer_path)),
                distributions, pin, unreleased, observations_pin, invalid)
        end
        @test_throws "configured scoring settings do not match the run" configured(producer, "blind")
        @test_throws "different target" configured(producer, "calibrated"; fold="hhs1")
        @test_throws "different role or screen" configured(merge(producer, Dict("role" => "comparison")), "calibrated")

        blind_producer = copy(producer)
        delete!(blind_producer, "calibration_run_sha256")
        legacy_blind = copy(blind_producer)
        delete!(legacy_blind, "role")
        delete!(legacy_blind, "screen")
        @test read(joinpath(score(legacy_blind, observations, joinpath(folder, "legacy-blind")), "weekly-scores.csv")) ==
              read(joinpath(output, "weekly-scores.csv"))
        @test_throws "configured scoring settings do not match the run" configured(blind_producer, "calibrated")
        @test_throws "requires the producer evaluation distribution SHA-256" configured(blind_producer, "blind")
        blind_producer["evaluation_score_inputs_sha256"] = distributions_pin
        for mismatch in ("role" => "comparison", "screen" => "unflagged")
            @test_throws "blind producer uses a different role or screen" score(
                merge(legacy_blind, Dict(mismatch)), unreleased, invalid,
            )
        end
        @test_throws "different role or screen" configured(merge(blind_producer, Dict("role" => "comparison")), "blind")
        @test_throws "different role or screen" configured(merge(blind_producer, Dict("screen" => "unflagged")), "blind")
        for field in ("role", "screen")
            incomplete = copy(blind_producer)
            delete!(incomplete, field)
            @test_throws "configured blind scoring requires producer role and screen" configured(incomplete, "blind")
        end
        write(distributions, replace(read(distributions, String), ",0.5,2" => ",0.25,2"))
        @test_throws "blind distributions differ from the producer evaluation distribution SHA-256" configured(
            blind_producer, "blind"; pin=score_digest(read(distributions)),
        )
        write(distributions, replace(read(distributions, String), "beta_binomial,,,0.25,2" => "binomial,,,0.25,"))
        binomial_pin = score_digest(read(distributions))
        binomial_producer = merge(producer, Dict("prediction_sha256" => binomial_pin))
        open(io -> TOML.print(io, binomial_producer; sorted=true), producer_path, "w")
        frozen_config = joinpath(FROZEN_SCORE_CONFIGS, "score-hold-hhs5-calibrated-baseline.toml")
        @test_throws "hhs5: configured evaluation requires beta_binomial" run_configured_evaluation_score(
            frozen_config, producer_path, score_digest(read(producer_path)), distributions,
            binomial_pin, unreleased, observations_pin, invalid,
        )
        @test !ispath(invalid)
    end
end
