using Test, TOML

include("../scripts/m12_figure_four_errors.jl")
const F = FigureFourErrors
const Batch = F.M12SimulationBatch
module Fixture
include("m12_panel_fixture.jl")
end

@testset "A gap just beyond a season affects both sides of the comparison" begin
    starts = collect(0:7:7*103)
    native = [2013 => 0, 2014 => 364, 2015 => 728]
    reports = ones(104)
    truth = zeros(104)
    truth[50:51] .= 1
    incomplete = Union{Missing,Float64}[truth...]
    incomplete[53] = missing
    years = F.outbreak_years(starts, reports, native)
    @test first(F.seasonal_outbreaks(starts, truth, years)).count == 1
    @test first(F.seasonal_outbreaks(starts, incomplete, years)).count == 0
    full = F.paired_counts(starts, native, reports, truth, Dict(:network => truth))
    @test [s.count for s in full.truth] == [1, 0]
    @test full.fitted[:network] == full.truth
    # Deriving the quietest week after masking would move the start.
    @test F.outbreak_years(starts, ifelse.(ismissing.(incomplete), missing, reports), native) != years
    for (generated, fit) in ((truth, incomplete), (incomplete, truth))
        result = F.paired_counts(starts, native, reports, generated, Dict(:network => fit, :linear => truth))
        @test result.years == years
        for series in (result.truth, result.fitted[:network], result.fitted[:linear])
            @test first(series).count == 0
            @test ismissing(last(series).count)
        end
    end
end

@testset "Equal location weights on the intersection of days" begin
    truth = Dict("a" => [1, 2, 3], "b" => [0, 1, 2])
    network = Dict("a" => [3, 4, 5], "b" => [2, 3, 4])
    linear = Dict("a" => [2, missing, missing], "b" => [-1, 0, 1])
    other = Dict("a" => [1, 999, 999], "b" => [0, 1, 2])
    x = F.climate_errors(truth, Dict(:network => network, :linear => linear, :other => other))
    @test x.days == 4
    @test x.errors == Dict(:network => 0, :linear => 1, :other => 0)
end

# Construct predictions, without an optimisation. Use the batch writer and
# checkpoint format so that the example also exercises the export interface.
function example(root)
    id = F.EXAMPLE
    panel = mkdir(joinpath(root, id))
    draws = Batch.observation_draws(:warm_humid_peak, :evaluation, 1)
    Fixture.recovery_fixture(panel; scenario=:warm_humid_peak, role=:evaluation, draws)
    run = joinpath(panel, "run.toml")
    simulation = TOML.parsefile(run)
    simulation["climate_multipliers"] = Dict(string(k) => v for (k, v) in pairs(Fixture.Sim.CLIMATE_MULTIPLIERS))
    Fixture.Sim.write_toml(run, simulation)
    rows = Fixture.recovery_inputs(joinpath(panel, id)).rows
    batch = joinpath(root, "batch")
    plan = joinpath(root, "plan.toml")
    write(plan, """
        role = "evaluation"
        [[dataset]]
        scenario = "warm_humid_peak"
        index = 1
        panel = "$id"
        [[configuration]]
        name = "shared"
        models = ["free", "linear", "linear_product", "quadratic", "quadratic_product"]
        [configuration.smoothing]
        free = 1
        """)
    function mock_fit(dir, inputs, locations, config, job, role, started, shared)
        model = job.model
        model == :quadratic && return Dict{String,Any}("status" => "unusable")
        predictions = map(rows) do r
            offset = model == :linear ? (r.country_code == "JP" ? 0.125 : -0.125) : 0.5
            expected = model == :linear ? zero.(r.true_expected) : r.true_expected
            (; r.id, effect=r.truth .+ offset, expected)
        end
        Batch.write_fitted_series(dir, inputs, (; predictions))
        # One climate estimate has no weekly output. The other predictions
        # remain comparable on every complete season.
        if model == :linear_product
            mv(joinpath(dir, "weekly.csv"), joinpath(root, "unused.csv"))
        end
        # Panel A uses illustrative coefficients independent of these errors.
        weights = model == :free ? repeat([0.3, -0.1, 0.2, 0.1], 4) : [0.04, 0.05, -0.02, -0.01, 0.01]
        return Dict{String,Any}("status" => "ok", "locations" => [r.id for r in inputs],
            "training_bounds" => ["2013-01-01", "2017-12-31"], "rainfall" => false, "change" => false,
            "units" => model == :free ? 4 : 0, "coordinates" => weights,
            "weather_scale" => [Dict("centre" => s.centre, "sd" => s.sd) for s in first(inputs).scale],
            "series_sha256" => Dict(name => Batch.file_hash(joinpath(dir, name)) for name in readdir(dir)))
    end
    Batch.run_batch(plan, batch; fit=mock_fit)
    output = joinpath(root, "result")
    summary = F.export_figure(output, [batch]; mock=true)
    @test length(summary) == 32
    @test sum(values(F.study_totals())) == 320
    findrow(m) = only(r for r in summary if r.scenario == :warm_humid_peak && r.model == m)
    linear = findrow(:linear)
    @test (linear.planned, linear.network_failed, linear.formula_failed) == (20, 19, 19)
    @test linear.effect.network < 1e-12
    @test linear.effect.formula ≈ 0.125
    @test linear.outbreaks.network == 0
    @test linear.outbreaks.formula == 1
    @test findrow(:linear_interaction).effect.n == 1
    @test findrow(:linear_interaction).outbreaks.n == 0
    @test findrow(:quadratic).formula_failed == 20
    @test findrow(:quadratic_interaction).outbreaks.mid == 0
    @test all(r -> r.effect.n == 0 && r.outbreaks.n == 0,
              filter(r -> r.scenario != :warm_humid_peak, summary))
    @test length(readlines(joinpath(output, "inputs", "errors.csv"))) == 1 + 320 * 5
    coverage = readlines(joinpath(output, "coverage.csv"))
    @test "$id,network,ok,7304,15" in coverage
    @test "$id,linear_interaction,ok,7304,0" in coverage
    @test "$id,quadratic,unusable,0,0" in coverage
    seasons = readlines(joinpath(output, "seasons.csv"))[2:end]
    @test length(seasons) == 16
    @test count(r -> isempty(split(r, ',')[5]), seasons) == 1
    @test occursin("MOCK DATA", read(joinpath(output, "figure", "figure-four.svg"), String))
    curves = F.FigureFour.read_curves(joinpath(output, "inputs", "multipliers.csv"), id)
    @test all(ismissing, curves.curves[5])
    @test curves.curves[1][findfirst(==(1), curves.x)] ≈ 1.2
    @test any(ismissing, curves.curves[1])
    @test_throws "duplicate dataset" F.batch_inputs([batch, batch], F.FigureFour.evaluation_plan(F.study_totals()))

    # A blank in the fitted counts removes another season across all models
    # with weekly estimates, while leaving climate errors unchanged.
    # Keep the original checkpoints consistent with the exported example.
    with_gap = cp(batch, joinpath(root, "batch-with-gap"))
    input = F.batch_inputs([with_gap], F.FigureFour.evaluation_plan(F.study_totals()))[id]
    job = only(j for j in input.config.jobs if j.model == :linear)
    dir = Batch.job_path(with_gap, input.config, input.draw, job)
    weekly = joinpath(dir, "weekly.csv")
    lines = readlines(weekly)
    lines[100] = replace(lines[100], r"[^,]+$" => "")
    write(weekly, join(lines, '\n') * "\n")
    record = TOML.parsefile(joinpath(dir, "run.toml"))
    record["series_sha256"]["weekly.csv"] = Batch.file_hash(weekly)
    Fixture.Sim.write_toml(joinpath(dir, "run.toml"), record)
    io = (; errors=IOBuffer(), seasons=IOBuffer(), coverage=IOBuffer(), curves=IOBuffer())
    F.export_dataset(io, id, input)
    updated = readlines(seekstart(io.coverage))
    @test "$id,network,ok,7304,14" in updated
    @test "$id,linear,ok,7304,14" in updated
    @test "$id,quadratic_interaction,ok,7304,14" in updated
end

@testset "From saved synthetic predictions to Figure 4" begin
    if !isempty(ARGS) && abspath(PROGRAM_FILE) == @__FILE__
        example(mkdir(only(ARGS)))
    else
        mktempdir(example)
    end
end
