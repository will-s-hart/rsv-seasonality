using Test, TOML, Dates, Statistics
using RSVSeasonality: observation_draws, TRANSMISSION_SCENARIOS, climate_parameters
include("../scripts/m12_figure_four_errors.jl")
module RecoveryFixture
include("m12_panel_fixture.jl")
end
const E = FigureFourErrors
const Batch = E.M12SimulationBatch

# Exercise the real batch writer with deliberately constructed predictions.
# The free fit recovers truth up to a constant. The linear fit adds opposite
# offsets in the two countries and predicts no outbreaks.
function mock_checkpoint(root, output, panel, locations, config, job, role, started, shared)
    job.model == :quadratic && return Dict{String,Any}("status" => "unusable")
    id = only(observation_draws(:warm_humid_peak, :evaluation, 1)).simulation_id
    rows = RecoveryFixture.with_generating_series(panel, root, id)
    predictions = map(rows) do row
        delta = row.country_code == "JP" ? 0.125 : -0.125
        effect = row.truth .+ 2 .+ (job.model == :linear ? delta : 0)
        effect[1] += 100 # outside the reference period
        expected = job.model == :linear ? zero(row.true_expected) : row.true_expected
        (; row.id, effect, expected)
    end
    Batch.write_fitted_series(output, panel, (; predictions))
    surface = job.model == :free ? Batch.ClimateNetwork() : Batch.FORMULAS[job.model]
    weights = zeros(climate_parameters(surface))
    job.model == :linear && (weights[1] = 0.2)
    open(io -> TOML.print(io, Dict("weights" => weights)), joinpath(output, "parameters.toml"), "w")
    files = Dict(name => Batch.file_hash(joinpath(output, name)) for name in readdir(output))
    job.model == :linear_product && delete!(files, "weekly.csv")
    return Dict{String,Any}("status" => "ok", "log_likelihood" => -1.0,
        "training_bounds" => ["2013-01-01", "2017-12-31"], "rainfall" => false, "change" => false,
        "units" => job.model == :free ? 4 : 0, "locations" => [r.id for r in panel],
        "series_sha256" => files, "weather_scale" => [Dict("centre" => s.centre, "sd" => s.sd)
                                                      for s in first(panel).scale])
end

function example(root)
    draws = observation_draws(:warm_humid_peak, :evaluation, 1)
    id = only(draws).simulation_id
    RecoveryFixture.recovery_fixture(root; role=:evaluation, draws)
    batch = joinpath(root, "batch")
    path = joinpath(root, "batch.toml")
    write(path, """
        role = "evaluation"
        [[dataset]]
        scenario = "warm_humid_peak"
        index = 1
        panel = "."
        [[dataset]]
        scenario = "monotonic"
        index = 1
        reporting = "seasonal_reporting"
        panel = "absent"
        [[dataset]]
        scenario = "flat"
        index = 1
        panel = "absent"
        [[configuration]]
        name = "primary"
        models = ["free", "linear", "linear_product", "quadratic", "quadratic_product"]
        [configuration.smoothing]
        free = 1
        """)
    Batch.run_batch(path, batch; fit=(args...) -> mock_checkpoint(root, args...))
    plan = joinpath(root, "plan.toml")
    open(plan, "w") do io
        TOML.print(io, Dict("mock" => true, "example_id" => id,
            "replicates" => Dict(string(s) => 2 for s in TRANSMISSION_SCENARIOS)))
    end
    out = joinpath(root, "summary")
    E.export_errors(plan, "primary", out, [batch])
    return (; out, batch, id, plan)
end

@testset "Figure 4 from evaluation checkpoints and generating expectations" begin
    @test E.effect_error(Dict("a"=>[0.0], "b"=>[0.0, 0.0]),
                         Dict("a"=>[1.0], "b"=>[3.0, 3.0])) == 1
    function check(root)
        (; out, batch, id, plan) = example(root)
        summaries = E.FigureFour.render(out, joinpath(root, "figure"))
        warm = filter(r -> r.scenario == :warm_humid_peak, summaries)
        @test length(summaries) == 32
        # A blank prediction removes its season for every usable count
        # comparison, even when all other models cover that season.
        lookup = E.evaluation_plan(TOML.parsefile(plan)["replicates"])
        jobs = E.batch_jobs([batch], ["primary"], lookup)
        job = jobs[id, :network]
        truth = E.generating_series(job)
        complete = E.fitted_counts(joinpath(job.path, "weekly.csv"), truth)
        weeks = readlines(joinpath(job.path, "weekly.csv"))
        fields = split(weeks[101], ',')
        weeks[101] = join([fields[1:end-1]; ""], ',')
        path = joinpath(root, "one-gap.csv")
        write(path, join(weeks, '\n') * "\n")
        partial = E.fitted_counts(path, truth)
        @test length(E.common_seasons(truth, [(; counts=complete), (; counts=partial)])) == 14
        fields = split(weeks[101], ',')
        fields[4] = string(parse(Int, fields[4]) + 1)
        weeks[101] = join(fields, ',')
        write(path, join(weeks, '\n') * "\n")
        @test_throws "mismatched simulated week" E.fitted_counts(path, truth)
        @test warm[1].effect.network < 1e-12
        @test warm[1].effect.formula ≈ 0.125
        @test warm[1].outbreaks.network == 0
        @test warm[1].outbreaks.formula > 0
        @test warm[2].effect.n == 1 && warm[2].outbreaks.n == 0
        @test warm[3].formula_failed == 2
        @test warm[4].outbreaks.n == 1
        coverage = readlines(joinpath(out, "coverage.csv"))
        @test length(coverage) == 81
        @test any(contains("flat-1,network,pending,"), coverage)
        @test any(contains("monotonic-1,network,absent,"), coverage)
        @test any(contains("linear_interaction,ok,weekly_unavailable,"), coverage)
        @test !any(contains("seasonal-reporting"), coverage)
        @test any(contains("network,ok,ok,4,7304,16,15"), coverage)
        curves = E.FigureFour.read_curves(joinpath(out, "multipliers.csv"), id)
        @test all(ismissing, curves.curves[5])
        @test all(i -> ismissing(curves.curves[3][i]) ||
                  curves.curves[3][i] ≈ exp(0.2curves.x[i]), eachindex(curves.x))
        @test_throws "duplicate fit" E.export_errors(plan, "primary", joinpath(root, "again"), [batch, batch])
        @test_throws "choose a new" E.export_errors(plan, "primary", out, [batch])
        println(join(filter(contains(id), coverage), '\n'))
        println(join(filter(contains(id), readlines(joinpath(out, "errors.csv"))), '\n'))
    end
    isempty(ARGS) ? mktempdir(check) : check(mkdir(only(ARGS)))
end
