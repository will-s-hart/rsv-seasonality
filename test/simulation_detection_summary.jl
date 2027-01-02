using Test

include("../scripts/simulation_detection_summary.jl")
include("../scripts/m12_geographic_omission_plans.jl")
include("../scripts/m13_geographic_prediction.jl")
using .M12GeographicOmissionPlans: write_geographic_omission_plan
using .M13GeographicPrediction: write_geographic_pass
using RSVSeasonality: geographic_folds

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

function summary_rows(output)
    lines = readlines(joinpath(output, "detection_summary.csv"))
    header = split(first(lines), ',')
    return Dict(fields[1] => Dict(zip(header, fields)) for fields in split.(lines[2:end], ','))
end

const STUDY_CALIBRATION = ["monotonic,calibration-monotonic-$index,ok,$(index - 200),-200,"
                           for index in 1:100]

function study_score(scenario, index, gain; shape=true)
    variant = scenario in (:seasonal_reporting, :between_location_reporting)
    transmission = variant ? :monotonic : scenario
    reporting = variant ? scenario : :constant
    draw = only(filter(draw -> draw.reporting == reporting, observation_draws(transmission, :evaluation, index)))
    return "$scenario,$(draw.simulation_id),ok,$(gain - 200),-200,$shape"
end

@testset "Planned detection study" begin
    expected_totals = Dict(string(scenario) => 20 for scenario in TRANSMISSION_SCENARIOS)
    merge!(expected_totals, Dict("monotonic" => 100, "moderate_nonmonotonic" => 100, "seasonal_reporting" => 100))
    expected_detections = Dict("monotonic" => 5, "moderate_nonmonotonic" => 80, "seasonal_reporting" => 10)
    scores = [study_score(Symbol(scenario), index, index <= get(expected_detections, scenario, 0) ? 97 : 96)
              for (scenario, total) in expected_totals for index in 1:total]
    mktempdir() do directory
        calibration = joinpath(directory, "calibration.csv")
        evaluation = joinpath(directory, "evaluation.csv")
        write(calibration, comparison_csv(STUDY_CALIBRATION...))
        write(evaluation, comparison_csv(reverse(scores)...))
        run(output) = detection_summary_cli(["--planned-study", calibration, evaluation, "0.05", output])

        output = joinpath(directory, "complete")
        run(output)
        rows = summary_rows(output)
        @test keys(rows) == keys(expected_totals)
        for (scenario, total) in expected_totals
            row = rows[scenario]
            detections = get(expected_detections, scenario, 0)
            @test row["calibration_total"] == "100"
            @test row["loglik_gain_cutoff"] == "96.0"
            @test row["evaluation_total"] == string(total)
            @test row["evaluation_unusable"] == "0"
            @test row["detection_frequency"] == string(detections / total)
        end
        @test parse(Float64, rows["monotonic"]["upper_95"]) ≈ 0.1128 atol=0.0001

        write(evaluation, comparison_csv(study_score(:moderate_nonmonotonic, 1, 97),
                                         study_score(:moderate_nonmonotonic, 2, 96; shape="")))
        output = joinpath(directory, "partial_evaluation")
        run(output)
        rows = summary_rows(output)
        moderate = rows["moderate_nonmonotonic"]
        @test moderate["evaluation_unusable"] == "98"
        @test moderate["detected"] == moderate["not_detected"] == "1"
        @test moderate["detection_frequency"] == moderate["lower_95"] == moderate["upper_95"] == ""
        @test (moderate["possible_frequency_lower"], moderate["possible_frequency_upper"]) == ("0.01", "0.99")
        @test rows["flat"]["evaluation_unusable"] == "20"
        @test rows["seasonal_reporting"]["evaluation_unusable"] == "100"
        @test (rows["flat"]["possible_frequency_lower"], rows["flat"]["possible_frequency_upper"]) == ("0.0", "1.0")
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["planned_study"]
        @test (record["calibration_omitted"], record["evaluation_omitted"]) == (0, 418)

        write(calibration, comparison_csv(STUDY_CALIBRATION[1:99]...))
        output = joinpath(directory, "partial_calibration")
        run(output)
        moderate = summary_rows(output)["moderate_nonmonotonic"]
        @test (moderate["calibration_total"], moderate["calibration_unusable"]) == ("100", "1")
        @test moderate["calibration_status"] == "incomplete"
        @test moderate["loglik_gain_cutoff"] == moderate["possible_frequency_upper"] == ""

        write(calibration, comparison_csv())
        write(evaluation, comparison_csv())
        output = joinpath(directory, "header_only")
        @test_throws "has no simulation rows" run_detection_summary(calibration, evaluation, 0.05, output)
        run(output)
        rows = summary_rows(output)
        @test keys(rows) == keys(expected_totals)
        @test all(row -> row["calibration_unusable"] == "100" &&
                         row["evaluation_unusable"] == row["evaluation_total"], values(rows))

        eval_score = study_score(:monotonic, 1, 97)
        invalid = joinpath(directory, "invalid")
        for (calibration_rows, evaluation_rows, message) in (
            ((eval_score,), (), "outside the planned datasets"),
            ((first(STUDY_CALIBRATION),), (first(STUDY_CALIBRATION),), "share a simulation ID"),
            ((replace(first(STUDY_CALIBRATION), "monotonic," => "flat,"),), (), "requires scenario monotonic"),
            ((), (replace(eval_score, "monotonic," => "flat,"),), "requires scenario monotonic"),
            ((), (study_score(:flat, 21, 97),), "outside the planned datasets"),
            ((), ("flat,smoothing-flat-1,ok,-103,-200,true",), "outside the planned datasets"),
            ((), (study_score(:between_location_reporting, 1, 97),), "outside the planned datasets"),
            ((), (eval_score, eval_score), "duplicate simulation ID"),
        )
            write(calibration, comparison_csv(calibration_rows...))
            write(evaluation, comparison_csv(evaluation_rows...))
            @test_throws message run(invalid)
            @test !ispath(invalid)
        end
    end
end

@testset "Planned local-response comparison" begin
    mktempdir() do directory
        calibration = joinpath(directory, "calibration.csv")
        evaluation = joinpath(directory, "evaluation.csv")
        local_csv(rows...) = join((LOCAL_COMPARISON_HEADER, rows...), '\n') * "\n"
        write(calibration, local_csv(STUDY_CALIBRATION...))
        write(evaluation, local_csv(study_score(:monotonic, 1, 97; shape=false),
                                    study_score(:between_location_reporting, 1, 97)))
        output = joinpath(directory, "output")
        detection_summary_cli(["--local-responses", "--planned-study", calibration, evaluation, "0.05", output])
        rows = summary_rows(output)
        @test Set(keys(rows)) == Set(["monotonic", "between_location_reporting"])
        @test all(row -> row["calibration_total"] == row["evaluation_total"] == "100" &&
                         row["loglik_gain_cutoff"] == "96.0" && row["evaluation_unusable"] == "99", values(rows))
        @test rows["monotonic"]["possible_frequency_upper"] == "0.99"
        @test rows["between_location_reporting"]["possible_frequency_lower"] == "0.01"
        @test TOML.parsefile(joinpath(output, "run.toml"))["evaluation_omitted"] == 198

        write(evaluation, local_csv(study_score(:seasonal_reporting, 1, 97)))
        @test_throws "outside the planned datasets" detection_summary_cli(
            ["--planned-study", "--local-responses", calibration, evaluation, "0.05", joinpath(directory, "invalid")])
    end
end

@testset "Geographic prediction on the same moderate-effect simulations" begin
    mktempdir() do directory
        calibration = joinpath(directory, "calibration.csv")
        evaluation = joinpath(directory, "evaluation.csv")
        geography = joinpath(directory, "geography.csv")
        panels = joinpath(directory, "panels with spaces")
        planfile = joinpath(directory, "omission_plans", "plan.toml")
        moderate_id(i) = only(observation_draws(:moderate_nonmonotonic, :evaluation, i)).simulation_id
        write(calibration, comparison_csv(STUDY_CALIBRATION...))
        write(evaluation, comparison_csv(
            (study_score(:moderate_nonmonotonic, i, i <= 80 ? 97 : 96) for i in 100:-1:1)...))

        @test write_geographic_omission_plan(calibration, evaluation, 0.05, panels, planfile) == planfile
        plan = TOML.parsefile(planfile)
        draws, folds = plan["dataset"], plan["fold"]
        @test length(draws) == 100
        @test plan["loglik_gain_cutoff"] == 96
        @test plan["role"] == "evaluation"
        @test plan["smoothing_scope"] == "retained_locations_per_fold"
        @test plan["configuration"]["smoothing"] == Dict(model => [0, 1, 10, 100]
                                                        for model in ("free", "monotonic"))
        @test plan["configuration"]["units"] == 4
        @test plan["configuration"]["starts"] == 8
        @test !plan["configuration"]["rainfall"] && !plan["configuration"]["japan_baseline_change"]
        @test [fold["id"] for fold in folds] == string.([fold.id for fold in geographic_folds()])
        @test [fold["targets"] for fold in folds] == [collect(fold.targets) for fold in geographic_folds()]
        @test [fold["country_code"] for fold in folds] == [fold.country_code for fold in geographic_folds()]
        @test all(draw["simulation_id"] == moderate_id(i) && draw["index"] == i &&
                  draw["panel"] == joinpath(panels, moderate_id(i)) &&
                  draw["reporting"] == "constant" for (i, draw) in enumerate(draws))
        @test all(draw["status"] == "planned" && draw["folds"] == getindex.(folds, "id") for draw in draws[1:80])
        @test all(draw["status"] == "skipped" && isempty(draw["folds"]) for draw in draws[81:100])
        @test sum(draw -> length(draw["folds"]), draws) == 1120
        @test !ispath(panels)
        @test write_geographic_omission_plan(calibration, evaluation, 0.05, panels, planfile) == planfile
        @test_throws "plan changed" write_geographic_omission_plan(calibration, evaluation, 0.06, panels, planfile)

        decisions = [moderate_id(i) => (i <= 65) for i in 75:-1:1]
        open(io -> write_geographic_pass(io, [decisions; moderate_id(76) => missing]), geography, "w")
        summarize(output) = detection_summary_cli(["--planned-study", "--geographic=$geography",
                                                     calibration, evaluation, "0.05", output])

        output = joinpath(directory, "incomplete_geography")
        summarize(output)
        @test summary_rows(output)["moderate_nonmonotonic"]["detection_frequency"] == "0.8"
        file = "geographic_detection_summary.csv"
        report = readlines(joinpath(output, file))
        @test report[2] == "retained_detection,100,20,0,5,ok,65,30,,,,0.65,0.7"
        @test report[3] == "detection_loss,100,20,0,5,ok,10,85,,,,0.1,0.15"
        status = readlines(joinpath(output, "geographic_detection_draws.csv"))
        @test length(status) == 101
        @test status[2] == "$(moderate_id(1)),prediction_passed"
        @test status[67] == "$(moderate_id(66)),prediction_failed"
        @test status[77] == "$(moderate_id(76)),prediction_missing"
        @test status[78] == "$(moderate_id(77)),prediction_missing"
        @test status[82] == "$(moderate_id(81)),skipped"
        @test TOML.parsefile(joinpath(output, "run.toml"))["geographic_sha256"] ==
              bytes2hex(sha256(read(geography)))

        open(geography, "a") do io
            foreach(i -> println(io, moderate_id(i), ",true"), 76:80)
        end
        @test_throws "duplicate simulation ID" summarize(joinpath(directory, "duplicate"))
        # An extra prediction on a skipped draw cannot affect either frequency.
        extra = [moderate_id(i) => true for i in 76:81]
        open(io -> write_geographic_pass(io, [decisions; extra]), geography, "w")
        output = joinpath(directory, "resolved")
        summarize(output)
        report = readlines(joinpath(output, file))
        @test startswith(report[2], "retained_detection,100,20,0,0,ok,70,30,0.7,")
        @test startswith(report[3], "detection_loss,100,20,0,0,ok,10,90,0.1,")
        @test parse(Float64, split(report[3], ',')[10]) ≈ 0.0490 atol=0.0001

        # A high gain without a supported shape cannot schedule work. Missing
        # shape or fit evidence also cannot, and remains in the frequency bounds.
        write(evaluation, comparison_csv(study_score(:moderate_nonmonotonic, 1, 97),
                                        study_score(:moderate_nonmonotonic, 2, 97; shape=false),
                                        study_score(:moderate_nonmonotonic, 3, 97; shape=""),
                                        "moderate_nonmonotonic,$(moderate_id(4)),monotonic_unusable,,,true"))
        path = joinpath(directory, "unresolved-eligibility.toml")
        write_geographic_omission_plan(calibration, evaluation, 0.05, panels, path)
        draws = TOML.parsefile(path)["dataset"]
        @test getindex.(draws[1:5], "status") ==
              ["planned", "skipped", "eligibility_unresolved", "eligibility_unresolved", "eligibility_unresolved"]
        @test sum(draw -> length(draw["folds"]), draws) == 14
        open(io -> write_geographic_pass(io, [moderate_id(1) => true, moderate_id(3) => false]), geography, "w")
        output = joinpath(directory, "unresolved_eligibility")
        summarize(output)
        @test readlines(joinpath(output, file))[2] == "retained_detection,100,1,98,0,ok,1,1,,,,0.01,0.99"
        @test readlines(joinpath(output, file))[3] == "detection_loss,100,1,98,0,ok,0,2,,,,0.0,0.98"

        write(calibration, comparison_csv(STUDY_CALIBRATION[1:99]...))
        output = joinpath(directory, "incomplete_calibration")
        summarize(output)
        @test readlines(joinpath(output, file))[2] == "retained_detection,100,1,99,0,incomplete,,,,,,,"
        path = joinpath(directory, "incomplete-calibration.toml")
        write_geographic_omission_plan(calibration, evaluation, 0.05, panels, path)
        plan = TOML.parsefile(path)
        @test !haskey(plan, "loglik_gain_cutoff")
        @test plan["calibration_status"] == "incomplete"
        @test all(draw -> isempty(draw["folds"]), plan["dataset"])

        open(geography, "a") do io
            println(io, "evaluation-flat-1,true")
        end
        @test_throws "outside the planned moderate-effect evaluation" summarize(joinpath(directory, "unplanned"))
        @test_throws "requires the planned unconstrained-versus-monotonic study" run_detection_summary(
            calibration, evaluation, 0.05, joinpath(directory, "no_plan"); geographic_path=geography)
    end
end
