using Test

include("../scripts/simulation_detection_summary.jl")

comparison_csv(rows...) = join((COMPARISON_HEADER, rows...), '\n') * "\n"
comparisons(rows...) = first(read_comparisons(comparison_csv(rows...), "synthetic fixture"))

@testset "Detection of a non-monotonic climate effect" begin
    calibration = comparisons(
        "monotonic,cal1,ok,-11,-10,",
        "monotonic,cal2,ok,-10,-10,",
        "monotonic,cal3,ok,-7,-10,",
        "monotonic,cal4,ok,-7,-10,",
    )
    cutoff = calibrate_gain(calibration, 0.20)
    @test cutoff.status == "ok"
    @test cutoff.cutoff == 3
    @test calibrate_gain(calibration, 0.19).status == "insufficient_resolution"
    @test calibrate_gain(calibration, 0.40).cutoff == 3
    @test_throws ErrorException calibrate_gain(calibration, 1.0)

    evaluation = comparisons(
        "moderate,eval1,ok,-6,-10,true",
        "moderate,eval2,ok,-7,-10,true",
        "monotonic,eval3,ok,-6,-10,false",
        "monotonic,eval4,ok,-8,-10,true",
    )
    result = summarize_scenario(evaluation[1:2], cutoff.cutoff)
    @test result.detected == result.not_detected == 1
    @test result.frequency == 0.5
    @test result.lower ≈ 1 - sqrt(0.975)
    @test result.upper ≈ sqrt(0.975)
    null = summarize_scenario(evaluation[3:4], cutoff.cutoff)
    @test null.frequency == null.lower == 0
    @test null.upper ≈ 1 - sqrt(0.025)
    @test exact_binomial_interval(2, 2)[1] ≈ sqrt(0.025)
    @test exact_binomial_interval(2, 2)[2] == 1.0

    negative_cutoff = calibrate_gain(comparisons("monotonic,cal5,ok,-10.5,-10,"), 0.5).cutoff
    nonpositive = comparisons(
        "moderate,eval5,ok,-10.06,-10,true",
        "moderate,eval6,ok,-10,-10,",
        "moderate,eval7,ok,-9.99,-10,true",
    )
    result = summarize_scenario(nonpositive, negative_cutoff)
    @test result.detected == 1
    @test result.not_detected == 2
    @test result.frequency ≈ 1 / 3

    incomplete = comparisons(
        "moderate,eval1,ok,-6,-10,true",
        "moderate,eval2,ok,-7,-10,true",
        "moderate,eval3,unconstrained_unusable,,-10,",
        "moderate,eval4,ok,-6,-10,",
    )
    result = summarize_scenario(incomplete, cutoff.cutoff)
    @test result.total == 4
    @test result.unusable == result.unresolved == 1
    @test result.detected == result.not_detected == 1
    @test ismissing(result.frequency) && ismissing(result.lower) && ismissing(result.upper)
    @test result.possible_lower == 0.25
    @test result.possible_upper == 0.75

    below_cutoff = only(comparisons("moderate,eval5,ok,-7,-10,"))
    result = summarize_scenario([incomplete[1], below_cutoff], cutoff.cutoff)
    @test result.unresolved == 1
    @test result.detected == result.not_detected == 1
    @test result.frequency == 0.5
    @test ismissing(result.possible_upper)

    absent_minimum = comparisons("moderate,eval1,monotonic_unusable,-10,,false")
    result = summarize_scenario(absent_minimum, cutoff.cutoff)
    @test result.total == result.unusable == result.not_detected == 1
    @test result.unresolved == result.detected == result.frequency == result.lower == 0
    @test result.upper ≈ 0.975
    @test ismissing(result.possible_lower) && ismissing(result.possible_upper)

    push!(calibration, only(comparisons("monotonic,cal5,monotonic_unusable,-7,,")))
    cutoff = calibrate_gain(calibration, 0.20)
    @test cutoff.status == "incomplete" && cutoff.unusable == 1
    @test ismissing(cutoff.cutoff)
    @test ismissing(summarize_scenario(evaluation, cutoff.cutoff).detected)

    result = summarize_scenario(absent_minimum, cutoff.cutoff)
    @test result.unusable == 1
    @test ismissing(result.detected) && ismissing(result.not_detected) && ismissing(result.frequency)
    @test ismissing(result.possible_lower) && ismissing(result.possible_upper)

    @test_throws ErrorException comparisons("moderate,eval1,ok,-Inf,-10,true")
    @test_throws ErrorException comparisons("moderate,eval1,ok,-6,-10,yes")
    @test_throws ErrorException comparisons("moderate,eval1,ok,-6,,true")
    @test_throws ErrorException comparisons("moderate,eval1,ok,-6,-10,true", "null,eval1,ok,-6,-10,true")
end

@testset "Detection summary files" begin
    mktempdir() do directory
        calibration = joinpath(directory, "calibration.csv")
        evaluation = joinpath(directory, "evaluation.csv")
        output = joinpath(directory, "output")
        write(calibration, comparison_csv("monotonic,cal1,ok,-7,-10,"))
        write(evaluation, comparison_csv("monotonic,cal1,ok,-7,-10,true"))
        @test_throws ErrorException run_detection_summary(calibration, evaluation, 0.5, output)
        @test !ispath(output)

        write(evaluation, comparison_csv("monotonic,eval1,ok,-7,-10,true",
                                         "moderate,eval2,ok,-6,-10,true"))
        run_detection_summary(calibration, evaluation, 0.5, output)
        lines = readlines(joinpath(output, "detection_summary.csv"))
        @test length(lines) == 3
        @test split(lines[1], ',')[1:7] == ["scenario", "calibration_scenario", "calibration_total",
            "calibration_unusable", "alpha", "calibration_status", "loglik_gain_cutoff"]
        @test startswith(lines[2], "moderate,monotonic,1,0,0.5,ok,3.0,1,0,0,1,0,1.0,")
        @test startswith(lines[3], "monotonic,monotonic,1,0,0.5,ok,3.0,1,0,0,0,1,0.0,")
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["synthetic"]
        @test record["calibration_sha256"] == bytes2hex(sha256(read(calibration)))
        @test record["evaluation_sha256"] == bytes2hex(sha256(read(evaluation)))
        @test record["alpha"] == 0.5
        @test_throws ErrorException run_detection_summary(calibration, evaluation, 0.5, output)
    end
end

@testset "Spurious local climate differences under varying reporting" begin
    local_csv(rows...) = join((LOCAL_COMPARISON_HEADER, rows...), '\n') * "\n"
    read_local(csv) = first(read_comparisons(csv, "synthetic fixture"; local_responses=true))
    calibration = local_csv(("monotonic,cal$i,ok,-$(24 - i),-10," for i in 1:19)...)
    evaluation = local_csv(
        "constant_reporting,eval1,ok,-5,-10,true",
        "constant_reporting,eval2,ok,-4,-10,false",
        "location_reporting,eval3,ok,-4,-10,true",
        "location_reporting,eval4,ok,-7,-10,",
        "location_reporting,eval5,shared_unusable,-4,,false",
        "location_reporting,eval6,incomplete_coverage,,,false",
        "location_reporting,eval7,ok,-5,-10,true",
    )
    cutoff = calibrate_gain(read_local(calibration), 0.05)
    @test cutoff.status == "ok"
    @test cutoff.cutoff == 5
    @test calibrate_gain(read_local(calibration)[1:18], 0.05).status == "insufficient_resolution"
    rows = read_local(evaluation)
    reference = summarize_scenario(rows[1:2], cutoff.cutoff; local_responses=true)
    @test reference.frequency == 0
    @test reference.not_detected == 2
    @test reference.upper ≈ 1 - sqrt(0.025)
    varying = summarize_scenario(rows[3:end], cutoff.cutoff; local_responses=true)
    @test varying.total == 5
    @test varying.detected == varying.not_detected == varying.unresolved == 1
    @test varying.unusable == 2
    @test ismissing(varying.frequency)
    @test (varying.possible_lower, varying.possible_upper) == (0.2, 0.8)

    mktempdir() do directory
        calibration_file = joinpath(directory, "calibration.csv")
        evaluation_file = joinpath(directory, "evaluation.csv")
        output = joinpath(directory, "output")
        write(calibration_file, calibration)
        write(evaluation_file, evaluation)
        run_detection_summary(calibration_file, evaluation_file, 0.05, output; local_responses=true)
        lines = readlines(joinpath(output, "detection_summary.csv"))
        @test split(lines[1], ',')[10] == "shape_difference_unresolved"
        @test startswith(lines[2], "constant_reporting,monotonic,19,0,0.05,ok,5.0,2,0,0,0,2,0.0,")
        @test endswith(lines[3], "5.0,5,2,1,1,1,,,,0.2,0.8")
        @test TOML.parsefile(joinpath(output, "run.toml"))["comparison"] == "local_vs_shared"
    end
end
