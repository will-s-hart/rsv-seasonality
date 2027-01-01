using Test, TOML

include("../scripts/m12_simulation_batch.jl")
using .M12SimulationBatch: observation_draws

module BatchFixture
include("m12_panel_fixture.jl")
end

const Batch = M12SimulationBatch

@testset "Resume simulation fits by model and direction" begin
    @test Threads.nthreads() > 1
    mktempdir() do scratch
        panel = mkdir(joinpath(scratch, "panel"))
        output = joinpath(scratch, "fits")
        draws = observation_draws(:monotonic, :evaluation, 1)
        BatchFixture.recovery_fixture(panel; scenario=:monotonic, role=:evaluation, draws)
        plan_path = joinpath(scratch, "plan.toml")
        plan = """
            role = "evaluation"
            [[dataset]]
            scenario = "monotonic"
            index = 1
            panel = "panel"

            [[dataset]]
            scenario = "monotonic"
            index = 2
            reporting = "seasonal_reporting"
            panel = "unstarted"

            [[configuration]]
            name = "shared"
            models = ["free", "monotonic", "linear"]
            starts = 1
            iterations = 5
            immunity_days = 300

            [configuration.smoothing]
            free = 1
            monotonic = 10
            """
        write(plan_path, plan)
        calls = Tuple{Symbol,Symbol}[]
        function fail_location_score(inputs, failure)
            features = first(Batch.m10_panel(inputs, Batch.ClimateNetwork())).features
            # Exercise the parallel scorer's worker loop with a 16-location index set.
            Batch.map_location_scores(1:16, features) do i
                i == 2 && throw(failure)
                return i
            end
        end
        function fit(destination, inputs, locations, config, job, role, started, shared_fit)
            push!(calls, (job.model, job.direction))
            if job.model === :linear
                return Batch.fit_simulation_job(destination, inputs, locations, config, job, role, started, shared_fit)
            end
            if job.direction === :increasing
                fail_location_score(inputs, ErrorException("forced fit failure"))
            end
            decreasing_attempt = count(==((:monotonic, :decreasing)), calls)
            if job.direction === :decreasing && decreasing_attempt <= 2
                write(joinpath(destination, "partial.csv"), "incomplete")
                if decreasing_attempt == 1
                    fail_location_score(inputs, InterruptException())
                else
                    fetch(Threads.@spawn fail_location_score(inputs, InterruptException()))
                end
            end
            return Dict{String,Any}("status" => "ok", "objective" => 4.0, "log_likelihood" => -6.0,
                                    "supported_interior_minimum" => true)
        end

        @test_logs (:error, "Simulation fit failed") begin
            @test_throws CompositeException Batch.run_batch(plan_path, output; fit)
        end
        planned = Batch.read_batch_plan(plan_path)
        first_dataset = first(planned.datasets)
        config = only(planned.configurations)
        free, increasing, decreasing, formula = [Batch.job_path(output, config, first_dataset, job)
                                                for job in config.jobs]
        @test TOML.parsefile(joinpath(free, "run.toml"))["status"] == "ok"
        failure = TOML.parsefile(joinpath(increasing, "run.toml"))
        @test failure["status"] == "error"
        @test occursin("forced fit failure", failure["error"])
        @test TOML.parsefile(joinpath(increasing, "status.toml"))["status"] == "error"
        @test !ispath(decreasing)
        Batch.with_batch_lock(output) do
            @test_throws SystemError Batch.run_batch(plan_path, output; fit)
        end
        @test isempty(readdir(joinpath(output, ".staging")))
        @test occursin("monotonic,evaluation-monotonic-1,monotonic_unusable,,,true",
                       read(joinpath(output, "shared-comparison.csv"), String))

        weeks = joinpath(panel, first_dataset.simulation_id, "weekly.csv")
        original = read(weeks, String)
        write(weeks, original * "\n")
        @test_throws "differs from recorded weekly.csv" Batch.run_batch(plan_path, output; fit)
        write(weeks, original)
        @test_throws TaskFailedException Batch.run_batch(plan_path, output; fit)
        @test !ispath(decreasing)
        @test isempty(readdir(joinpath(output, ".staging")))
        Batch.run_batch(plan_path, output; fit)
        @test calls == [(:free, :free), (:monotonic, :increasing), (:monotonic, :decreasing),
                        (:monotonic, :decreasing), (:monotonic, :decreasing), (:linear, :free)]
        @test !ispath(joinpath(decreasing, "partial.csv"))
        result = TOML.parsefile(joinpath(formula, "run.toml"))
        @test result["status"] in ("ok", "unusable")
        @test isfinite(result["log_likelihood"])
        @test length(result["start_diagnostics"]) == 1
        status = TOML.parsefile(joinpath(formula, "status.toml"))
        @test status["status"] == result["status"]
        @test !haskey(status, "start_diagnostics")
        @test length(readlines(joinpath(formula, "weekly.csv"))) == 1040
        @test length(readlines(joinpath(formula, "daily.csv"))) > 4 * 1826

        fits = readlines(joinpath(output, "fits.csv"))
        @test count(line -> occursin(",pending,", line), fits) == 4
        @test length(fits) == 9
        @test occursin("seasonal_reporting,evaluation-monotonic-seasonal-reporting-2,both_unusable,,,",
                       read(joinpath(output, "shared-comparison.csv"), String))
        Batch.run_batch(plan_path, output; fit)
        @test length(calls) == 6
        write(plan_path, replace(plan, "starts = 1" => "starts = 2"))
        @test_throws "execution settings changed" Batch.run_batch(plan_path, output; fit)
    end
end

@testset "Publish tuning scores only for a complete retained set" begin
    mktempdir() do scratch
        draws = observation_draws(:monotonic, :smoothing, 1)
        BatchFixture.recovery_fixture(scratch; scenario=:monotonic, role=:smoothing, draws)
        bundle = Batch.read_m9_bundle(joinpath(scratch, only(draws).simulation_id))
        locations = bundle.locations[[1, 3]]
        output = mkdir(joinpath(scratch, "scores"))
        scores = joinpath(output, "tuning.csv")
        cutoff = Batch.Date(2016, 12, 31)

        function score_retained(sites)
            training = Batch.m10_inputs(sites; through=cutoff)
            problem = Batch.m10_problem(training.panel, Batch.ClimateNetwork(); immunity_days=300)
            start = only(Batch.m10_starts(problem; starts=1))
            fit = problem.decode(start)
            response = Batch.training_response(fit.weights, first(problem.panel).features)
            result = (; fit, reference=(; scale=training.reference, response.centre),
                      loglikelihood=-problem(start))
            return Batch.write_tuning_scores(output, problem, result, sites)
        end

        @test isfinite(score_retained(locations))
        @test length(readlines(scores)) == 105
        rm(scores)
        filter!(week -> week.end_date <= cutoff, last(locations).weeks)
        for sites in (locations, reverse(locations))
            @test ismissing(score_retained(sites))
            @test !ispath(scores)
        end
    end
end

@testset "Simulation settings and monotonic direction" begin
    configs = Dict("name" => "rain", "rainfall" => true, "japan_baseline_change" => true,
                   "models" => ["free", "monotonic", "varying"], "units" => 8,
                   "smoothing" => Dict(model => [100, 0, 10, 1] for model in ("free", "monotonic", "varying")))
    parsed = Batch.read_configuration(configs, :smoothing)
    unpaired = merge(configs, Dict("models" => ["varying"], "smoothing" => Dict("varying" => [1])))
    @test_throws "varying needs the paired free fit" Batch.read_configuration(unpaired, :smoothing)
    @test parsed.rainfall && parsed.change && parsed.units == 8
    @test length(parsed.jobs) == 16
    @test [job.strength for job in parsed.jobs if job.model === :free] == [0, 1, 10, 100]
    @test_throws "expected finite nonnegative smoothing" Batch.read_configuration(configs, :evaluation)
    increasing = Dict("status" => "ok", "objective" => 1.0, "log_likelihood" => -2.0)
    decreasing = Dict("status" => "ok", "objective" => 2.0, "log_likelihood" => -1.0)
    @test Batch.selected_monotonic(increasing, decreasing) === increasing
    decreasing["objective"] = 1.0
    @test Batch.selected_monotonic(increasing, decreasing) === increasing
    @test isnothing(Batch.selected_monotonic(increasing, Dict("status" => "unusable")))
end

@testset "Local warm start preserves the shared fit" begin
    rows = Batch.monotonic_example(; locations=2, prefectures=1, through=Batch.Date(2013, 3, 31))
    shared_network = Batch.ClimateNetwork()
    shared = Batch.m10_problem(rows, shared_network)
    local_fit = Batch.m10_problem(rows, Batch.LocationNetwork(shared_network))
    shared_coordinates = only(Batch.m10_starts(shared; starts=1))
    expanded = Batch.local_warm_start(local_fit, shared_coordinates)
    @test local_fit(expanded) ≈ shared(shared_coordinates)
    coefficients = Batch.climate_parameters(shared_network)
    @test all(iszero, expanded[(coefficients + 1):(coefficients + shared_network.units + length(rows))])
end

@testset "An unusable shared fit blocks its local comparison" begin
    mktempdir() do scratch
        path = joinpath(scratch, "varying")
        config = (; name="shared")
        job = (; model=:varying, direction=:free, strength=1.0)
        dataset = (; simulation_id="evaluation-monotonic-1")
        should_not_fit(args...) = error("a blocked fit must not run")
        record = Batch.checkpoint_fit(should_not_fit, scratch, path, nothing, nothing,
                                      config, job, dataset, :evaluation, Dict("status" => "unusable"))
        @test record["status"] == "blocked"
        @test TOML.parsefile(joinpath(path, "run.toml"))["reason"] == "paired free fit is unusable"
    end
end

module FigureFourCheckpointTests
include("m12_figure_four_errors.jl")
end
