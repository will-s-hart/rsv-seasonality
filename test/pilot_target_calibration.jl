include(joinpath(@__DIR__, "..", "scripts", "pilot_target_calibration.jl"))
using .PilotTargetCalibration: CALIBRATION_FIELDS, DISTRIBUTION_FIELDS, read_numeric_csv,
    calibrate_fixed_distributions, csv, opening
using Dates, SHA, TOML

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
    return (; calibration, blind, train, evaluation)
end

blind_pins(inputs) = map(path -> bytes2hex(open(sha256, path)), inputs.blind)

function calibrate_fixture(target, inputs, output)
    calibrate_fixed_distributions(target, inputs.calibration, inputs.blind..., output;
                                  blind_sha256=blind_pins(inputs), synthetic=true)
end

@testset "Paired target calibration producer" begin
    @testset "NB2 weekly means and beta-binomial odds" begin
        for target in ("JP-01", "JP-47", "hhs1", "hhs5")
            mktempdir() do directory
                inputs = synthetic_target_inputs(directory, target)
                out = joinpath(directory, "calibrated")
                baseline_pin, comparison_pin = blind_pins(inputs)
                record = PilotTargetCalibration.main([target, inputs.calibration,
                    first(inputs.blind), baseline_pin, last(inputs.blind), comparison_pin, out, "--synthetic"])
                @test record == TOML.parsefile(joinpath(out, "run.toml"))
                @test record["synthetic"] && record["calibration_weeks"] == 3 && record["evaluation_weeks"] == 2
                @test record["calibration_observations_sha256"] == bytes2hex(open(sha256, inputs.calibration))
                for (i, role) in enumerate(("baseline", "comparison"))
                    output = read_numeric_csv(joinpath(out, "$role-distributions.csv"), DISTRIBUTION_FIELDS)
                    @test Date.(getproperty.(output.rows, :week_start)) == inputs.evaluation
                    @test record[role]["blind_distributions_sha256"] == bytes2hex(open(sha256, inputs.blind[i]))
                    @test record[role]["evaluation_score_inputs_sha256"] == output.sha256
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

    @testset "No partial calibrated pair" begin
        mktempdir() do directory
            # Baseline has an interior root; comparison would have log multiplier below -4.
            inputs = synthetic_target_inputs(directory, "JP-01")
            out = joinpath(directory, "calibrated")
            comparison = last(inputs.blind)
            blind = read(comparison, String)
            baseline = read(first(inputs.blind), String)
            invalid_comparison = replace(blind, ",16.0,5.0," => ",1000.0,5.0,",
                ",24.0,5.0," => ",1000.0,5.0,", ",36.0,5.0," => ",1000.0,5.0,")
            pins = blind_pins(inputs)
            write(comparison, invalid_comparison)
            @test_throws "blind distribution digest mismatch" calibrate_fixed_distributions(
                "JP-01", joinpath(directory, "never-opened.csv"), inputs.blind..., out; blind_sha256=pins)
            @test !ispath(out)
            @test_throws "calibration score root lies outside" calibrate_fixture("JP-01", inputs, out)
            @test !ispath(out)
            @test read(first(inputs.blind), String) == baseline && read(comparison, String) == invalid_comparison

            lines = split(chomp(blind), '\n')
            # Distinct mismatch cases: missing calibration week, differing application week,
            # and duplicate distribution key.
            for invalid in (lines[1:end-1], vcat(lines[1], lines[3:end]), vcat(lines, last(lines)))
                write(comparison, join(invalid, '\n') * "\n")
                @test_throws ArgumentError calibrate_fixture("JP-01", inputs, out)
                @test !ispath(out)
            end

            write(comparison, blind)
            observation_lines = readlines(inputs.calibration)
            write(inputs.calibration, join(vcat(observation_lines,
                replace(last(observation_lines), "2013-01-07" => "2018-01-01", "2013-01-13" => "2018-01-07")), '\n') * "\n")
            @test_throws ArgumentError calibrate_fixture("JP-01", inputs, out)
            @test !ispath(out)
        end
    end
end
