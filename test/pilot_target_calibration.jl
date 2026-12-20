include(joinpath(@__DIR__, "..", "scripts", "pilot_target_calibration.jl"))
using .PilotTargetCalibration: CALIBRATION_FIELDS, DISTRIBUTION_FIELDS, read_numeric_csv,
    calibrate_fixed_distributions, csv, opening
using Dates, SHA, Test, TOML

target_calibration_pin(path) = bytes2hex(open(sha256, path))
const SAME_COUNTRY_FIXTURES = (("JP-01", "hokkaido"), ("JP-47", "okinawa"), ("hhs1", "hhs1"), ("hhs5", "hhs5"))
const CALIBRATION_CONFIGS = joinpath(@__DIR__, "..", "configs", "m4")

function pin_synthetic_blind_producers(target, inputs)
    inventory = TOML.parsefile(joinpath(@__DIR__, "..", "data", "analysis-inputs.toml"))
    evaluation_dates = string.(inputs.evaluation)
    for (role, path, distributions, evaluation) in zip(("baseline", "comparison"), inputs.producers,
                                                        inputs.blind, inputs.blind_evaluation)
        lines = readlines(distributions)
        week_start(line) = split(line, ',')[3]
        evaluation_lines = filter(line -> week_start(line) in evaluation_dates, lines[2:end])
        sort!(evaluation_lines; by=week_start)
        write(evaluation, join([first(lines); evaluation_lines], '\n') * "\n")
        producer = Dict("synthetic" => true, "target" => target, "role" => role, "screen" => "baseline",
            "weekly_sha256" => inventory["unresolved"]["climate"]["weekly_panel_sha256"],
            "prediction_exposure_sha256" => inventory["pilot_prediction_exposure"]["sha256"][target],
            "prediction_sha256" => target_calibration_pin(distributions),
            "evaluation_score_inputs_sha256" => target_calibration_pin(evaluation))
        open(io -> TOML.print(io, producer; sorted=true), path, "w")
    end
    return map(target_calibration_pin, inputs.producers)
end

function synthetic_target_inputs(directory, target; counts=nothing, endpoint=false)
    japan = startswith(target, "JP-")
    source, kind = japan ? ("NESID", "paediatric_sentinel_sites") : ("NREVSS:52kb-ccu2", "reported_tests")
    train = [opening(target) + Week(i) for i in 1:3]
    first_evaluation = japan ? Date(2018, 1, 1) : Date(2018, 1, 7)
    evaluation = [first_evaluation, first_evaluation + Week(1)]
    means = [4.0, 6.0, 9.0, 7.0, 0.0]
    positives = [0.2, 0.2, 0.2, 0.1, 1.0]
    counts = something(counts, japan ? [8, 12, 18] : endpoint ? [10, 10, 10] : [1, 1, 0])
    exposures = japan ? [3, 7, 11] : fill(endpoint ? 10 : 1, 3)

    calibration = joinpath(directory, "target-training.csv")
    open(calibration, "w") do io
        csv(io, CALIBRATION_FIELDS...)
        for (i, start) in reverse(collect(enumerate(train)))
            day = Dates.value(start - opening(target)) + 1
            csv(io, target, source, "synthetic", "synthetic-$i", start, start + Day(6), day, day + 6,
                "train", kind, exposures[i], counts[i])
        end
    end

    blind = map(("baseline", "comparison"), (1, 4)) do role, factor
        path = joinpath(directory, "$role-blind.csv")
        open(path, "w") do io
            csv(io, DISTRIBUTION_FIELDS...)
            for (i, start) in reverse(collect(enumerate(vcat(train, evaluation))))
                fields = japan ? ("nb2", means[i] * factor, 5.0, "", "") :
                    ("beta_binomial", "", "", positives[i] == 0.2 && factor == 4 ? 0.4 : positives[i], 12.0)
                csv(io, target, target, start, start + Day(6), fields...)
            end
        end
        path
    end
    producers = (joinpath(directory, "baseline-blind.toml"), joinpath(directory, "comparison-blind.toml"))
    blind_evaluation = (joinpath(directory, "baseline-blind-evaluation.csv"),
                        joinpath(directory, "comparison-blind-evaluation.csv"))
    inputs = (; calibration, blind, blind_evaluation, producers, train, evaluation)
    pin_synthetic_blind_producers(target, inputs)
    return inputs
end

blind_pins(inputs) = map(target_calibration_pin, inputs.blind)

function calibration_cli_inputs(inputs, output)
    baseline, comparison = inputs.blind
    baseline_producer, comparison_producer = inputs.producers
    return String[inputs.calibration, baseline, target_calibration_pin(baseline),
        baseline_producer, target_calibration_pin(baseline_producer), comparison, target_calibration_pin(comparison),
        comparison_producer, target_calibration_pin(comparison_producer), output]
end

function calibrate_fixture(target, inputs, output; producer_pins=pin_synthetic_blind_producers(target, inputs))
    calibrate_fixed_distributions(target, inputs.calibration, inputs.blind..., output;
        blind_sha256=blind_pins(inputs), producer_files=inputs.producers, producer_sha256=producer_pins, synthetic=true)
end

@testset "Paired target calibration producer" begin
    @testset "NB2 weekly means and beta-binomial odds" begin
        for target in ("JP-01", "JP-47", "hhs1", "hhs5")
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target)
                out = joinpath(directory, "calibrated")
                record = PilotTargetCalibration.main([target, calibration_cli_inputs(inputs, out)..., "--synthetic"])
                pair_path = joinpath(out, "run.toml")
                @test record == TOML.parsefile(pair_path)
                @test record["synthetic"] && record["calibration_weeks"] == 3 && record["evaluation_weeks"] == 2
                @test record["calibration_observations_sha256"] == bytes2hex(open(sha256, inputs.calibration))
                for (i, role) in enumerate(("baseline", "comparison"))
                    output = read_numeric_csv(joinpath(out, "$role-distributions.csv"), DISTRIBUTION_FIELDS)
                    @test Date.(getproperty.(output.rows, :week_start)) == inputs.evaluation
                    @test record[role]["blind_distributions_sha256"] == bytes2hex(open(sha256, inputs.blind[i]))
                    @test record[role]["blind_evaluation_score_inputs_sha256"] == target_calibration_pin(inputs.blind_evaluation[i])
                    @test record[role]["blind_producer_run_sha256"] == target_calibration_pin(inputs.producers[i])
                    @test record[role]["evaluation_score_inputs_sha256"] == output.sha256
                    producer = TOML.parsefile(joinpath(out, "$role-producer.toml"))
                    @test producer == Dict(
                        "target" => target, "screen" => "baseline", "role" => role, "synthetic" => true,
                        "weekly_sha256" => record["weekly_sha256"],
                        "prediction_exposure_sha256" => record["prediction_exposure_sha256"],
                        "prediction_sha256" => output.sha256,
                        "calibration_run_sha256" => target_calibration_pin(pair_path),
                    )
                    @test !record[role]["at_bound"]
                    if startswith(target, "JP-")
                        @test record[role]["log_multiplier"] ≈ log((2.0, 0.5)[i]) atol=1e-10
                        @test parse.(Float64, getproperty.(output.rows, :expected_reports)) ≈ [14.0, 0.0]
                        @test getproperty.(output.rows, :nb2_shape) == ["5.0", "5.0"]
                    else
                        @test record[role]["log_multiplier"] ≈ log((8.0, 3.0)[i]) atol=0.002
                        @test parse(Float64, first(output.rows).probability) ≈ (8 / 17, 1 / 4)[i] atol=0.0005
                        @test last(output.rows).probability == "1.0"
                        @test getproperty.(output.rows, :concentration) == ["12.0", "12.0"]
                        @test 0 <= record[role]["log_likelihood_upper_bound"] - record[role]["log_likelihood"] <= 1e-6
                    end
                end
                @test_throws ArgumentError calibrate_fixture(target, inputs, out)
            end
        end
    end

    @testset "Pinned evaluation slice before calibration outcomes" begin
        mktempdir() do directory
            target = "JP-01"
            inputs = synthetic_target_inputs(directory, target)
            full_csv = last(inputs.blind)
            write(full_csv, replace(read(full_csv, String), "28.0,5.0" => "2.800e1,05.0", "\n" => "\r\n"))
            pin_synthetic_blind_producers(target, inputs)
            canonical = """
                target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration
                JP-01,JP-01,2018-01-01,2018-01-07,nb2,2.800e1,05.0,,
                JP-01,JP-01,2018-01-08,2018-01-14,nb2,0.0,5.0,,
                """
            @test read(last(inputs.blind_evaluation), String) == canonical
            expected_pin = bytes2hex(sha256(canonical))
            config = joinpath(CALIBRATION_CONFIGS, "calibration-hokkaido.toml")
            out = joinpath(directory, "configured")
            configured = PilotTargetCalibration.main([calibration_cli_inputs(inputs, out)..., "--config", config, "--synthetic"])
            @test configured["comparison"]["blind_evaluation_score_inputs_sha256"] == expected_pin
            @test configured["comparison"]["blind_distributions_sha256"] == target_calibration_pin(full_csv)
            @test expected_pin != target_calibration_pin(full_csv)

            producer_path = last(inputs.producers)
            producer = TOML.parsefile(producer_path)
            invalid = joinpath(directory, "invalid")
            function check_before_observations(args, diagnostic)
                cli = calibration_cli_inputs(inputs, invalid)
                cli[1] = joinpath(directory, "unreleased.csv")
                @test_throws diagnostic PilotTargetCalibration.main(args(cli))
                @test !ispath(invalid)
            end
            configured_args(cli) = [cli..., "--config", config, "--synthetic"]
            positional_args(cli) = [target, cli..., "--synthetic"]
            diagnostic = "blind producer record does not pin its evaluation distribution slice"
            delete!(producer, "evaluation_score_inputs_sha256")
            open(io -> TOML.print(io, producer; sorted=true), producer_path, "w")
            check_before_observations(configured_args, diagnostic)
            positional = PilotTargetCalibration.main(positional_args(calibration_cli_inputs(inputs, joinpath(directory, "positional"))))
            @test positional["comparison"]["blind_evaluation_score_inputs_sha256"] == expected_pin
            @test positional["comparison"]["evaluation_score_inputs_sha256"] == configured["comparison"]["evaluation_score_inputs_sha256"]

            # Keep the original full-file pin. Publish a new digest for a substitute evaluation CSV.
            for substituted in (replace(canonical, "2.800e1,05.0" => "28.0,5.0"),
                                replace(canonical, "\n" => "\r\n"),
                                replace(canonical, "2.800e1" => "29.0"))
                producer["evaluation_score_inputs_sha256"] = bytes2hex(sha256(substituted))
                open(io -> TOML.print(io, producer; sorted=true), producer_path, "w")
                check_before_observations(configured_args, diagnostic)
                check_before_observations(positional_args, diagnostic)
            end
        end
    end

    @testset "Declared blind producer role and screen before calibration outcomes" begin
        mktempdir() do directory
            target = "JP-01"
            inputs = synthetic_target_inputs(directory, target)
            config = joinpath(CALIBRATION_CONFIGS, "calibration-hokkaido.toml")
            output = joinpath(directory, "invalid")
            configured_args(cli) = [cli..., "--config", config, "--synthetic"]
            positional_args(cli) = [target, cli..., "--synthetic"]
            function check_before_observations(candidate, args)
                cli = calibration_cli_inputs(candidate, output)
                cli[1] = joinpath(directory, "unreleased.csv")
                @test_throws "blind producer record must match the expected role and screen" PilotTargetCalibration.main(args(cli))
                @test !ispath(output)
            end

            # Swap each producer together with its pinned distribution file.
            swapped = merge(inputs, (; blind=reverse(inputs.blind), producers=reverse(inputs.producers)))
            check_before_observations(swapped, configured_args)
            check_before_observations(swapped, positional_args)

            path = last(inputs.producers)
            producer = TOML.parsefile(path)
            open(io -> TOML.print(io, merge(producer, Dict("screen" => "unflagged")); sorted=true), path, "w")
            check_before_observations(inputs, configured_args)
            check_before_observations(inputs, positional_args)
            open(io -> TOML.print(io, producer; sorted=true), path, "w")

            configured = PilotTargetCalibration.main(
                configured_args(calibration_cli_inputs(inputs, joinpath(directory, "configured"))))
            for path in inputs.producers
                producer = TOML.parsefile(path)
                for field in ("role", "screen")
                    incomplete = delete!(copy(producer), field)
                    open(io -> TOML.print(io, incomplete; sorted=true), path, "w")
                    check_before_observations(inputs, configured_args)
                end
                open(io -> TOML.print(io, producer; sorted=true), path, "w")
            end

            for path in inputs.producers
                producer = TOML.parsefile(path)
                delete!(producer, "role")
                delete!(producer, "screen")
                open(io -> TOML.print(io, producer; sorted=true), path, "w")
            end
            positional = PilotTargetCalibration.main(
                positional_args(calibration_cli_inputs(inputs, joinpath(directory, "positional"))))
            for role in ("baseline", "comparison")
                @test positional[role]["evaluation_score_inputs_sha256"] ==
                    configured[role]["evaluation_score_inputs_sha256"]
            end
        end
    end

    @testset "Provisional run configuration" begin
        example = joinpath(CALIBRATION_CONFIGS, "calibration-hhs1.toml")
        for (target, fold) in SAME_COUNTRY_FIXTURES
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target)
                legacy_dir, config_dir = joinpath.(directory, ("legacy", "configured"))
                path = joinpath(CALIBRATION_CONFIGS, "calibration-$fold.toml")
                @test TOML.parsefile(path) == Dict(
                    "target" => target, "screen" => "baseline", "log_bounds" => [-4.0, 4.0], "score_atol" => 1e-6,
                )
                legacy = PilotTargetCalibration.main(
                    [target, calibration_cli_inputs(inputs, legacy_dir)..., "--synthetic"])
                configured = PilotTargetCalibration.main(
                    [calibration_cli_inputs(inputs, config_dir)..., "--config", path, "--synthetic"])
                @test legacy["run_configuration"] == configured["run_configuration"] == TOML.parsefile(path)
                @test configured["run_configuration_sha256"] == target_calibration_pin(path)
                @test configured["synthetic"]
                for role in ("baseline", "comparison")
                    @test legacy[role] == configured[role]
                    @test read(joinpath(legacy_dir, "$role-distributions.csv")) ==
                        read(joinpath(config_dir, "$role-distributions.csv"))
                end
            end
        end
        mktempdir() do directory
            inputs = synthetic_target_inputs(directory, "hhs1"; endpoint=true)
            path = joinpath(directory, "different-bounds.toml")
            config = TOML.parsefile(example)
            config["log_bounds"] = [-3.0, 3.0]
            config["score_atol"] = 1e-4
            open(io -> TOML.print(io, config), path, "w")
            out = joinpath(directory, "configured")
            run = PilotTargetCalibration.main(
                [calibration_cli_inputs(inputs, out)..., "--config", path, "--synthetic"])
            @test run["log_bounds"] == config["log_bounds"]
            @test run["score_atol"] == config["score_atol"]
            @test all(role -> run[role]["at_bound"] && run[role]["log_multiplier"] == 3.0,
                      ("baseline", "comparison"))

            invalid = joinpath(directory, "invalid")
            cli_inputs = calibration_cli_inputs(inputs, invalid)
            cli_inputs[1:2] .= joinpath(directory, "never-opened.csv")
            for overrides in ((; target="us"), (; screen="unflagged"), (; log_bounds=[4, -4]),
                              (; log_bounds=[false, true]), (; log_bounds=[-1e308, 1e308]),
                              (; log_bounds=[typemax(Int) - 1, typemax(Int)]),
                              (; target="JP-01", log_bounds=[-900, 4]), (; score_atol=0.0),
                              (; score_atol=Inf), (; score_atol=true), (; unknown=1))
                settings = merge(config, Dict(string(key) => value for (key, value) in pairs(overrides)))
                open(io -> TOML.print(io, settings), path, "w")
                @test_throws ArgumentError PilotTargetCalibration.main(
                    [cli_inputs..., "--config", path, "--synthetic"])
                @test !ispath(invalid)
            end
        end
    end

    @testset "Closed US endpoint" begin
        mktempdir() do directory
            inputs = synthetic_target_inputs(directory, "hhs1"; endpoint=true)
            out = joinpath(directory, "calibrated")
            record = calibrate_fixture("hhs1", inputs, out)
            for role in ("baseline", "comparison")
                @test record[role]["at_bound"] && record[role]["log_multiplier"] == 4.0
                @test 0 <= record[role]["log_likelihood_upper_bound"] - record[role]["log_likelihood"] <= 1e-6
            end
        end
    end

    @testset "Decimal distribution boundaries" begin
        for (target, boundary, approximate, exact) in (
            ("JP-01", "nb2,0.0,5.0,,", "nb2,1e-400,5.0,,", "nb2,0e-400,5.0,,"),
            ("hhs1", "beta_binomial,,,1.0,12.0", "beta_binomial,,,0.99999999999999999999,12.0",
             "beta_binomial,,,1.00000000000000000000,12.0"),
            ("hhs5", "beta_binomial,,,1.0,12.0", "beta_binomial,,,1e-400,12.0",
             "beta_binomial,,,0e-400,12.0"),
        )
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target)
                out = joinpath(directory, "calibrated")
                path = last(inputs.blind)
                blind = read(path, String)
                write(path, replace(blind, boundary => approximate))
                @test_throws ArgumentError calibrate_fixture(target, inputs, out)
                @test !ispath(out)
                write(path, replace(blind, boundary => exact))
                calibrate_fixture(target, inputs, out)
                output = read_numeric_csv(joinpath(out, "comparison-distributions.csv"), DISTRIBUTION_FIELDS)
                row = last(output.rows)
                value = startswith(target, "JP-") ? row.expected_reports : row.probability
                @test value == (target == "hhs1" ? "1.0" : "0.0")
            end
        end
    end

    @testset "Unrepresentable evaluation distributions" begin
        nb2_boundary = "nb2,0.0,5.0,,"
        nb2_error = "scaled NB2 mean is outside the working precision"
        for (target, counts, role, original, replacement, cause) in (
            ("JP-01", nothing, "baseline", nb2_boundary, "nb2,$(floatmax(Float64)),5.0,,", nb2_error),
            ("JP-01", [4, 6, 9], "comparison", nb2_boundary, "nb2,$(nextfloat(0.0)),5.0,,", nb2_error),
            ("hhs1", nothing, "comparison", "beta_binomial,,,1.0,12.0",
             "beta_binomial,,,$(prevfloat(1.0)),12.0", "the scaled probability rounded to a boundary"),
        )
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target; counts)
                path = role == "baseline" ? first(inputs.blind) : last(inputs.blind)
                write(path, replace(read(path, String), original => replacement))
                out = joinpath(directory, "calibrated")
                week = last(inputs.evaluation)
                diagnostic = "$target $role calibration failed on evaluation week $week ($cause"
                @test_throws diagnostic calibrate_fixture(target, inputs, out)
                @test !ispath(out)
            end
        end

        mktempdir() do directory
            inputs = synthetic_target_inputs(directory, "JP-01"; counts=[4, 6, 9])
            path = last(inputs.blind)
            subnormal = nextfloat(0.0)
            write(path, replace(read(path, String), "nb2,28.0,5.0,," => "nb2,$(4 * subnormal),5.0,,"))
            out = joinpath(directory, "calibrated")
            calibrate_fixture("JP-01", inputs, out)
            output = read_numeric_csv(joinpath(out, "comparison-distributions.csv"), DISTRIBUTION_FIELDS)
            @test parse.(Float64, getproperty.(output.rows, :expected_reports)) == [subnormal, 0.0]
        end
    end

    @testset "No partial calibrated pair" begin
        mktempdir() do directory
            # Move an out-of-bounds NB2 root between roles, including the case where
            # the baseline has already been staged when comparison fails.
            inputs = synthetic_target_inputs(directory, "JP-01")
            out = joinpath(directory, "calibrated")
            baseline, comparison = inputs.blind
            original_baseline = read(baseline, String)
            original_comparison = read(comparison, String)
            out_of_bounds = replace(original_comparison, ",16.0,5.0," => ",1000.0,5.0,",
                ",24.0,5.0," => ",1000.0,5.0,", ",36.0,5.0," => ",1000.0,5.0,")
            pins = blind_pins(inputs)
            producer_pins = map(target_calibration_pin, inputs.producers)
            write(comparison, out_of_bounds)
            verify_inputs_only(distribution_pins, run_pins) = calibrate_fixed_distributions(
                "JP-01", joinpath(directory, "never-opened.csv"), inputs.blind..., out;
                blind_sha256=distribution_pins, producer_files=inputs.producers,
                producer_sha256=run_pins, synthetic=true)
            @test_throws "blind distribution digest mismatch" verify_inputs_only(pins, producer_pins)
            @test_throws "blind producer record does not pin its distribution CSV" verify_inputs_only(
                blind_pins(inputs), producer_pins)
            @test_throws "blind producer digest mismatch" verify_inputs_only(
                blind_pins(inputs), (first(producer_pins), repeat("0", 64)))
            @test !ispath(out)
            for (role, baseline_contents, comparison_contents) in (
                ("comparison", original_baseline, out_of_bounds),
                ("baseline", out_of_bounds, original_comparison),
            )
                write(baseline, baseline_contents)
                write(comparison, comparison_contents)
                diagnostic = "JP-01 $role calibration failed (the calibration score root lies outside"
                @test_throws diagnostic calibrate_fixture("JP-01", inputs, out)
                @test !ispath(out)
                @test read(baseline, String) == baseline_contents
                @test read(comparison, String) == comparison_contents
            end
            write(baseline, original_baseline)

            lines = split(chomp(original_comparison), '\n')
            # Distinct mismatch cases: missing calibration week, differing application week,
            # and duplicate distribution key.
            for invalid in (lines[1:end-1], vcat(lines[1], lines[3:end]), vcat(lines, last(lines)))
                write(comparison, join(invalid, '\n') * "\n")
                @test_throws ArgumentError calibrate_fixture("JP-01", inputs, out)
                @test !ispath(out)
            end

            write(comparison, original_comparison)
            observation_lines = readlines(inputs.calibration)
            write(inputs.calibration, join(vcat(observation_lines,
                replace(last(observation_lines), "2013-01-07" => "2018-01-01", "2013-01-13" => "2018-01-07")), '\n') * "\n")
            @test_throws ArgumentError calibrate_fixture("JP-01", inputs, out)
            @test !ispath(out)
        end
    end
end

if abspath(PROGRAM_FILE) == (@__FILE__) && !isempty(ARGS)
    @testset "Synthetic calibration-to-score CLI handoff" begin
        scorer = abspath(only(ARGS))
        scorer_root = dirname(dirname(scorer))
        calibrator = joinpath(@__DIR__, "..", "scripts", "pilot_target_calibration.jl")
        calibration_cli = `$(Base.julia_cmd()) --startup-file=no --project=$(dirname(@__DIR__)) $calibrator`
        scoring_cli = `$(Base.julia_cmd()) --startup-file=no --project=$scorer_root $scorer`

        for target in ("JP-01", "hhs1")
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target)
                out = joinpath(directory, "calibration")
                cli_inputs = calibration_cli_inputs(inputs, out)
                config_path = joinpath(@__DIR__, "..", "configs", "m4", "calibration-hhs1.toml")
                if target == "hhs1"
                    run(`$calibration_cli $cli_inputs --config $config_path --synthetic`)
                else
                    run(`$calibration_cli $target $cli_inputs --synthetic`)
                end

                observations = joinpath(directory, "synthetic-evaluation.csv")
                japan = startswith(target, "JP-")
                open(observations, "w") do io
                    csv(io, CALIBRATION_FIELDS...)
                    for (i, start) in enumerate(inputs.evaluation)
                        day = Dates.value(start - opening(target)) + 1
                        source = japan ? "NESID" : "NREVSS:52kb-ccu2"
                        denominator_kind = japan ? "paediatric_sentinel_sites" : "reported_tests"
                        csv(io, target, source, "synthetic", "fixture-$i", start, start + Day(6), day, day + 6,
                            "holdout", denominator_kind, 1, japan ? 0 : 1)
                    end
                end

                pair_path = joinpath(out, "run.toml")
                pair = TOML.parsefile(pair_path)
                if target == "hhs1"
                    @test pair["run_configuration_sha256"] == target_calibration_pin(config_path)
                end
                for (i, role) in enumerate(("baseline", "comparison"))
                    expected_blind = japan ? 5 * log(5 / (5 + (7, 28)[i])) : log(0.1)
                    expected_calibrated = japan ? 5 * log(5 / 19) : log((8 / 17, 1 / 4)[i])
                    for (mode, producer, prediction, expected) in (
                        ("blind", inputs.producers[i], inputs.blind_evaluation[i], expected_blind),
                        ("calibrated", joinpath(out, "$role-producer.toml"),
                         joinpath(out, "$role-distributions.csv"), expected_calibrated),
                    )
                        score = joinpath(directory, "$role-$mode-score")
                        prediction_pin = target_calibration_pin(prediction)
                        producer_pin = target_calibration_pin(producer)
                        run(`$scoring_cli $target baseline $role $producer $producer_pin $prediction $prediction_pin
                             $observations $(target_calibration_pin(observations)) $score`)
                        scored = TOML.parsefile(joinpath(score, "run.toml"))
                        @test scored["synthetic"]
                        @test scored["prediction_run_sha256"] == producer_pin
                        if mode == "blind"
                            @test !haskey(scored, "calibration_run_sha256")
                            @test scored["prediction_run_sha256"] == pair[role]["blind_producer_run_sha256"]
                            @test scored["prediction_sha256"] == pair[role]["blind_distributions_sha256"]
                            @test scored["evaluation_score_inputs_sha256"] == pair[role]["blind_evaluation_score_inputs_sha256"]
                        else
                            @test scored["evaluation_score_inputs_sha256"] == pair[role]["evaluation_score_inputs_sha256"]
                            @test scored["calibration_run_sha256"] == target_calibration_pin(pair_path)
                        end
                        rows = readlines(joinpath(score, "weekly-scores.csv"))[2:end]
                        masses = [parse(Float64, last(rsplit(row, ','; limit=2))) for row in rows]
                        @test length(masses) == 2
                        @test masses[1] ≈ expected atol=5e-4
                        @test masses[2] == 0.0
                    end
                end
            end
        end
    end
end
