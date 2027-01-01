using Test, TOML

include("../scripts/m12_simulation_study_plans.jl")
include("../scripts/m12_simulation_batch.jl")

const Study = M12SimulationStudyPlans
const Batch = M12SimulationBatch

function planned_work(plan)
    fits = sum(length(config.jobs) for config in plan.configurations)
    starts = sum(config.starts + (job.model === :varying)
                 for config in plan.configurations for job in config.jobs)
    return length(plan.datasets) .* (fits, starts)
end

function count_workload(path, column)
    rows = split.(readlines(path)[2:end], ',')
    return sum(parse(Int, row[column]) for row in rows)
end

@testset "Simulation plans match the batch fitter's interface" begin
    mktempdir() do scratch
        panels, plans = joinpath.(scratch, ("missing panels", "plans"))
        Study.write_study_plans(panels, plans)
        @test Set(readdir(plans)) == Set(["smoothing.toml", "workload.csv"])
        read_plan(name, directory=plans) = Batch.read_batch_plan(joinpath(directory, name * ".toml"))
        smoothing = read_plan("smoothing")
        @test smoothing.role === :smoothing
        @test Set(config.name for config in smoothing.configurations) ==
              Set(["shared", "rainfall", "japan_baseline_change"])
        @test length(smoothing.datasets) == 80
        @test all(count(d -> d.scenario === scenario, smoothing.datasets) == 10
                  for scenario in Study.TRANSMISSION_SCENARIOS)
        @test all(d -> d.reporting === :constant && !ispath(d.directory), smoothing.datasets)
        @test all(Set(j.strength for j in c.jobs) == Set([0, 1, 10, 100]) for c in smoothing.configurations)
        @test planned_work(smoothing) == (3520, 28800)

        strengths = joinpath(scratch, "strengths.toml")
        shared_strengths = """
            [shared]
            free = 1
            monotonic = 10
            [rainfall]
            free = 0
            [japan_baseline_change]
            free = 100
            monotonic = 1
            """
        write(strengths, shared_strengths)
        Study.write_study_plans(panels, plans; strengths_path=strengths)
        @test Set(readdir(plans)) == Set(["smoothing.toml", "workload.csv", "calibration-shared.toml",
                                        "calibration-japan-baseline-change.toml", "evaluation-monotonic.toml",
                                        "evaluation-other-constant.toml", "evaluation-seasonal-reporting.toml"])
        shared_calibration = read_plan("calibration-shared")
        japan_calibration = read_plan("calibration-japan-baseline-change")
        monotonic = read_plan("evaluation-monotonic")
        @test length(shared_calibration.datasets) == length(japan_calibration.datasets) == length(monotonic.datasets) == 100
        @test all(p -> only(p.configurations).models == [:free, :monotonic],
                  (shared_calibration, japan_calibration))
        @test only(monotonic.configurations).models == [:free, :monotonic, Study.FORMULAS...]
        @test planned_work(shared_calibration) == (300, 2400)
        @test planned_work(monotonic) == (700, 5600)

        formula_only = joinpath(scratch, "formula-only")
        write(strengths, "[shared]\nfree = 1\n")
        Study.write_study_plans(panels, formula_only; strengths_path=strengths)
        @test Set(readdir(formula_only)) == Set(["smoothing.toml", "workload.csv",
                                               "evaluation-monotonic.toml", "evaluation-other-constant.toml"])
        @test only(read_plan("evaluation-monotonic", formula_only).configurations).models ==
              [:free, Study.FORMULAS...]

        full_strengths = """
            [shared]
            free = 1
            monotonic = 10
            varying = 0
            [rainfall]
            free = 0
            monotonic = 100
            [japan_baseline_change]
            free = 100
            monotonic = 1
            varying = 10
            """
        write(strengths, full_strengths)
        @test_throws "plan changed" Study.write_study_plans(panels, plans; strengths_path=strengths)
        full = joinpath(scratch, "full")
        Study.write_study_plans(panels, full; strengths_path=strengths)
        full_plan(name) = read_plan(name, full)
        calibration = full_plan.(("calibration-shared", "calibration-rainfall", "calibration-japan-baseline-change"))
        @test all(p -> p.role === :calibration && length(p.datasets) == 100, calibration)
        @test all(p -> p.datasets == first(calibration).datasets, calibration)
        @test all(d -> d.scenario === :monotonic && d.reporting === :constant, first(calibration).datasets)
        @test only(calibration[2].configurations).rainfall
        @test only(calibration[3].configurations).change
        @test sum(first ∘ planned_work, calibration) == 1100
        @test sum(last ∘ planned_work, calibration) == 9000

        reference, other, seasonal, between = full_plan.(("evaluation-monotonic", "evaluation-other-constant",
                                                          "evaluation-seasonal-reporting", "evaluation-between-location-reporting"))
        @test shared_calibration.datasets == first(calibration).datasets
        @test monotonic.datasets == reference.datasets
        evaluation = (reference, other, seasonal, between)
        @test all(p -> p.role === :evaluation, evaluation)
        @test length.(getproperty.(evaluation, :datasets)) == (100, 220, 100, 100)
        @test count(d -> d.scenario === :moderate_nonmonotonic, other.datasets) == 100
        @test all(count(d -> d.scenario === scenario, other.datasets) == 20
                  for scenario in Study.TRANSMISSION_SCENARIOS
                  if scenario ∉ (:monotonic, :moderate_nonmonotonic))
        for (a, b, c) in zip(reference.datasets, seasonal.datasets, between.datasets)
            @test a.index == b.index == c.index
            @test a.directory == b.directory == c.directory == joinpath(panels, a.simulation_id)
            @test (a.reporting, b.reporting, c.reporting) ==
                  (:constant, :seasonal_reporting, :between_location_reporting)
            @test allunique((a.simulation_id, b.simulation_id, c.simulation_id))
        end
        datasets = vcat(smoothing.datasets, first(calibration).datasets, (p.datasets for p in evaluation)...)
        @test allunique(d.simulation_id for d in datasets)
        @test allunique(d.seed for d in datasets)
        @test !ispath(panels)
        @test Set(only(reference.configurations).models) ==
              Set([:free, :monotonic, :varying, :linear, :linear_product, :quadratic, :quadratic_product])
        @test Set(only(other.configurations).models) == setdiff(Set(only(reference.configurations).models), [:varying])
        @test Set(only(seasonal.configurations).models) == Set([:free, :monotonic])
        @test Set(only(between.configurations).models) == Set([:free, :varying])
        @test sum(first ∘ planned_work, evaluation) == 2840
        @test sum(last ∘ planned_work, evaluation) == 22920
        @test all(c.starts == 8 && c.iterations == 500 && c.immunity_days === nothing
                  for plan in (smoothing, calibration..., evaluation...) for c in plan.configurations)
        reference_jobs = only(reference.configurations).jobs
        @test only(j for j in reference_jobs if j.model === :free).strength == 1
        @test [j.strength for j in reference_jobs if j.model === :monotonic] == [10, 10]
        @test only(j for j in reference_jobs if j.model === :varying).strength == 0
        @test read(joinpath(plans, "workload.csv")) == read(joinpath(full, "workload.csv"))
        @test count_workload(joinpath(plans, "workload.csv"), 8) == 7460
        @test count_workload(joinpath(plans, "workload.csv"), 10) == 60720
        @test "evaluation-between-location-reporting,evaluation,shared,varying,100,1,1,100,9,900" in
              readlines(joinpath(plans, "workload.csv"))

        # A complete directory is reusable with identical inputs, but a
        # deferred or reduced plan must never leave stale files silently.
        Study.write_study_plans(panels, full; strengths_path=strengths)
        files = Dict(name => read(joinpath(full, name)) for name in readdir(full))
        write(strengths, replace(full_strengths, "varying = 0\n" => ""))
        @test_throws "plan changed" Study.write_study_plans(panels, full; strengths_path=strengths)
        @test_throws "plan changed" Study.write_study_plans(panels, full)
        @test Dict(name => read(joinpath(full, name)) for name in readdir(full)) == files

        wide = joinpath(scratch, "wide")
        write(strengths, full_strengths)
        open(strengths, "a") do io
            for name in ("shared_8", "rainfall_8", "japan_baseline_change_8")
                println(io, "[$name]\nfree = 10\nmonotonic = 100")
            end
        end
        Study.write_study_plans(panels, wide; strengths_path=strengths, eight_units=true)
        wide_smoothing = Batch.read_batch_plan(joinpath(wide, "smoothing.toml"))
        @test planned_work(wide_smoothing) == (6400, 51840)
        for name in ("shared", "rainfall", "japan-baseline-change")
            plan = Batch.read_batch_plan(joinpath(wide, "calibration-$name-8.toml"))
            config = only(plan.configurations)
            @test config.units == 8
            @test config.models == [:free, :monotonic]
            @test plan.datasets == first(calibration).datasets
        end
        @test count_workload(joinpath(wide, "workload.csv"), 8) == 11240
        @test count_workload(joinpath(wide, "workload.csv"), 10) == 90960

        write(strengths, "[shared]\nfree = 2\n")
        @test_throws "expected one of" Study.write_study_plans(panels, plans; strengths_path=strengths)
        write(strengths, "[shared]\nfree = 100\nmonotonic = 10\n")
        @test_throws "plan changed" Study.write_study_plans(panels, plans; strengths_path=strengths)
    end
end
