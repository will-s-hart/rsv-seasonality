using Test, TOML
using RSVSeasonality: TRANSMISSION_SCENARIOS

include("../scripts/m12_pooled_smoothing_export.jl")

const Export = M12PooledSmoothingExport
const Batch = Export.M12SimulationBatch
const JP_WEEK = "JP-01,2017-01-02"
const US_WEEK = "hhs1,2017-01-01"
const SCORE_HEADER = "location_id,week_start,log_score\n"

function fixture_plan(; replicates_per_scenario=1)
    shared = Dict("name" => "shared", "models" => ["free", "monotonic", "varying"],
                  "smoothing" => Dict(model => [0, 1, 10, 100]
                                      for model in ("free", "monotonic", "varying")))
    rainfall = Dict("name" => "rainfall", "models" => ["free", "monotonic"], "rainfall" => true,
                    "smoothing" => Dict(model => [10, 0, 100, 1] for model in ("free", "monotonic")))
    return Dict("role" => "smoothing", "configuration" => [shared, rainfall],
                "dataset" => [Dict("scenario" => string(scenario), "index" => index, "panel" => "absent")
                              for scenario in TRANSMISSION_SCENARIOS for index in 1:replicates_per_scenario])
end

function mock_fit(path, panel, locations, config, job, role, started, shared_fit)
    validation = if config.rainfall
        job.strength == 10 ? -1.0 : -2.0
    elseif job.model === :monotonic
        # Validation alone would favour the decreasing fit at strength 10.
        job.direction === :decreasing ? (job.strength == 10 ? 0.0 : -3.0) :
                                        (job.strength == 0 ? -1.0 : -2.0)
    elseif job.model === :varying
        job.strength == 10 ? -1.0 : -2.0
    else
        job.strength == 0 ? -2.0 : -1.0
    end
    write(joinpath(path, "tuning.csv"), SCORE_HEADER, "$JP_WEEK,$validation\n",
          config.rainfall ? "" : "$US_WEEK,0.0\n")
    # The penalty makes the increasing direction better in training at
    # strength 10 even though its unpenalised likelihood is worse.
    objective = job.direction === :decreasing && job.strength == 10 ? 2.0 : 1.0
    log_likelihood = job.direction === :decreasing ? -4.0 : -5.0
    return Dict("status" => "ok", "objective" => objective, "log_likelihood" => log_likelihood)
end

write_toml(path, record) = open(io -> TOML.print(io, record; sorted=true), path, "w")

@testset "Export smoothing selections from batch checkpoints" begin
    mktempdir() do scratch
        batch = joinpath(scratch, "batch")
        plan_path = joinpath(scratch, "plan.toml")
        eligible = joinpath(scratch, "eligible.csv")
        strengths = joinpath(scratch, "strengths.toml")
        eligible_rows = "configuration,location_id,week_start\nshared,$US_WEEK\nshared,$JP_WEEK\nrainfall,$JP_WEEK\n"
        write(eligible, eligible_rows)
        raw_plan = fixture_plan()
        write_toml(plan_path, raw_plan)
        plan = Batch.read_batch_plan(plan_path)

        # Initialise a real batch record and keep all source panels absent.
        Batch.run_batch(plan_path, batch; fit=(args...) -> error("unexpected source panel"))
        export_strengths() = Export.write_strengths(plan_path, batch, eligible, strengths;
                                                    replicates_per_scenario=1)
        pending = export_strengths()
        @test isempty(TOML.parsefile(strengths))
        @test all(result -> ismissing(result.smoothing), values(pending))
        @test first(pending["shared", :monotonic].totals[1].datasets).status === :missing_trial

        for dataset in plan.datasets, config in plan.configurations, job in config.jobs
            destination = Batch.job_path(batch, config, dataset, job)
            Batch.checkpoint_fit(mock_fit, scratch, destination, nothing, nothing, config, job,
                                 dataset, :smoothing, nothing)
        end
        selected = export_strengths()
        complete = Dict("shared" => Dict("free" => 1, "monotonic" => 0, "varying" => 10),
                        "rainfall" => Dict("free" => 10, "monotonic" => 10))
        @test TOML.parsefile(strengths) == complete
        @test all(d -> d.direction === :increasing, selected["shared", :monotonic].totals[1].datasets)
        @test all(d -> d.direction === :increasing, selected["shared", :monotonic].totals[3].datasets)
        @test [t.score for t in selected["shared", :monotonic].totals] == [-8.0, -16.0, -16.0, -16.0]

        dataset = first(plan.datasets)
        shared = first(plan.configurations)
        job(direction) = only(j for j in shared.jobs if j.direction === direction && j.strength == 10)
        decreasing = Batch.job_path(batch, shared, dataset, job(:decreasing))
        decreasing_score = joinpath(decreasing, "tuning.csv")
        rm(decreasing_score)
        export_strengths()
        @test TOML.parsefile(strengths) == complete

        function expect_unresolved(status)
            result = export_strengths()
            affected = result["shared", :monotonic]
            @test ismissing(affected.smoothing)
            affected_dataset = only(d for d in affected.totals[3].datasets
                                    if d.simulation_id == dataset.simulation_id)
            @test affected_dataset.status === status
            partial = TOML.parsefile(strengths)
            @test partial["shared"] == Dict("free" => 1, "varying" => 10)
            @test partial["rainfall"] == complete["rainfall"]
        end

        checkpoint = joinpath(decreasing, "status.toml")
        saved_checkpoint = read(checkpoint, String)
        rm(checkpoint)
        expect_unresolved(:unusable_fit)
        for unusable in (Dict("status" => "unusable", "objective" => 0.0),
                         Dict("status" => "ok", "objective" => Inf), Dict("status" => "ok"))
            write_toml(checkpoint, unusable)
            expect_unresolved(:unusable_fit)
        end
        write(checkpoint, saved_checkpoint)

        increasing = Batch.job_path(batch, shared, dataset, job(:increasing))
        increasing_score = joinpath(increasing, "tuning.csv")
        saved_score = read(increasing_score, String)
        rm(increasing_score)
        expect_unresolved(:unusable_score)
        for rows in ("$JP_WEEK,-2.0\n", "$JP_WEEK,-2.0\n$JP_WEEK,-1.0\n",
                     "$JP_WEEK,-2.0\nhhs1,2017-01-08,0.0\n",
                     "$JP_WEEK,-2.0\n$US_WEEK,NaN\n", "$JP_WEEK,-2.0\n$US_WEEK,\n")
            write(increasing_score, SCORE_HEADER, rows)
            expect_unresolved(:unusable_score)
        end
        write(increasing_score, saved_score)
        export_strengths()
        @test TOML.parsefile(strengths) == complete

        write(eligible, eligible_rows, "rainfall,$JP_WEEK\n")
        @test_throws ArgumentError export_strengths()
        write(eligible, eligible_rows)

        write_toml(plan_path, merge(raw_plan, Dict("dataset" => raw_plan["dataset"][2:end])))
        @test_throws "Saved batch does not match" export_strengths()
        incomplete_batch = joinpath(scratch, "incomplete-batch")
        Batch.run_batch(plan_path, incomplete_batch; fit=(args...) -> error("unexpected source panel"))
        for config in plan.configurations, job in config.jobs, draw in plan.datasets[2:end]
            destination = Batch.job_path(incomplete_batch, config, draw, job)
            mkpath(dirname(destination))
            cp(Batch.job_path(batch, config, draw, job), destination)
        end
        incomplete = Export.write_strengths(plan_path, incomplete_batch, eligible, strengths;
                                            replicates_per_scenario=1)
        @test isempty(TOML.parsefile(strengths))
        @test all(d -> d.status === :ok, incomplete["shared", :free].totals[1].datasets[2:end])
        @test first(incomplete["shared", :free].totals[1].datasets).status === :missing_trial
    end
end

@testset "Require all four study smoothing strengths" begin
    mktempdir() do scratch
        plan_path = joinpath(scratch, "plan.toml")
        eligible = joinpath(scratch, "eligible.csv")
        strengths = joinpath(scratch, "strengths.toml")
        write(eligible, "configuration,location_id,week_start\nrainfall,$JP_WEEK\n")
        raw_plan = fixture_plan(; replicates_per_scenario=10)
        rainfall = last(raw_plan["configuration"])
        raw_plan["configuration"] = [rainfall]

        for (index, grid) in enumerate(([0], [0, 1, 10, 50], [0, 1, 10, 100, 200]))
            for model in rainfall["models"]
                rainfall["smoothing"][model] = grid
            end
            write_toml(plan_path, raw_plan)
            plan = Batch.read_batch_plan(plan_path)
            batch = joinpath(scratch, "batch-$index")
            Batch.run_batch(plan_path, batch; fit=(args...) -> error("unexpected source panel"))
            @test length(plan.datasets) == 80
            if grid == [0]
                for dataset in plan.datasets, config in plan.configurations, job in config.jobs
                    destination = Batch.job_path(batch, config, dataset, job)
                    Batch.checkpoint_fit(mock_fit, scratch, destination, nothing, nothing, config, job,
                                         dataset, :smoothing, nothing)
                end
            end
            @test_throws "rainfall.free requires smoothing strengths 0, 1, 10, 100" Export.write_strengths(
                plan_path, batch, eligible, strengths)
            @test !isfile(strengths)
        end
    end
end
