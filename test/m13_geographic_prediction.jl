using Test, Dates, TOML
include("../scripts/m13_geographic_prediction.jl")
module GeographicFixture
include("m12_panel_fixture.jl")
end
const G = GeographicPrediction
const M9 = G.M9FittingInputs

# Fixed mock endpoints exercise the real standardisation, transfer,
# renewal predictions and scores. No optimisation or study draws.
function mock_search(sites, model; kwargs...)
    inputs = G.m10_inputs(sites)
    direction = model == :free ? :free : :decreasing
    net = G.ClimateNetwork(4; direction)
    problem = G.m10_problem(inputs.panel,net)
    weights = fill(0.2,16)
    locals = [[log(2.2),0.55,log(0.0003),log(s.country_code=="JP" ? 0.002 : 0.025)]
              for s in sites]
    fit = (; weights, locals, shape=40.0, concentration=400.0, z=Float64[])
    response = G.training_response(weights,first(problem.panel).features)
    reference = (; scale=inputs.reference, response.centre)
    result = (; fit, reference, waning=G.WANING, loglikelihood=-1.0, runs=NamedTuple[],
               diagnostics=Dict("converged"=>true))
    selected = (; direction,problem,result)
    refit = (; selected,candidates=[selected])
    trials = map(G.GRID) do smoothing
        (; smoothing, score=-abs(smoothing-1.0), refit...)
    end
    return (; smoothing=1, refit, trials)
end

function copy_site(site, id; weeks=site.weeks)
    return M9.FittingLocation(id,site.country_code,site.name,site.source_region_id,site.source_calendar,
                              site.dates,weeks,site.population,site.births,site.members,site.coverage)
end

@testset "Retained fits, weekly predictions and separate synthetic omission" begin
    mktempdir() do dir
        GeographicFixture.recovery_fixture(dir)
        source = joinpath(dir,"example-constant")
        bundle = G.read_m9_bundle(source)
        held = bundle["JP-01"]
        calls = []
        function train(sites,model;kwargs...)
            push!(calls,(model,[s.id for s in sites]))
            return mock_search(sites,model)
        end
        group = G.predict_group(bundle,:hokkaido;tuner=train)
        @test calls == [(m,["JP-47","hhs1","hhs5"]) for m in G.MODELS]
        @test group.free.prediction.donor_ids == ["JP-47"]
        @test group.free.prediction.parameters[held.id].susceptible_fraction ≈
              G.opening_susceptible_fraction([log(2.2),0.55,log(0.0003),log(0.002)])
        score = only(G.score_group(bundle,group))
        @test score.paired_weeks == score.observed_weeks == 260
        @test score.complete_comparison && isfinite(score.gain)
        @test !hasproperty(first(only(group.targets).weeks),:count)
        # Changing omitted outcomes changes scores, never the predictions.
        changed = deepcopy(bundle)
        w = changed[held.id].weeks[2]
        changed[held.id].weeks[2] = M9.NativeWeek(w.start_date,w.end_date,w.days,w.source_week_year,
            w.source_week_code,w.count+100,w.denominator,w.source_outlier,w.coverage,w.split)
        other = G.predict_group(changed,:hokkaido;tuner=train)
        for model in G.MODELS
            @test group[model].prediction.predictions == other[model].prediction.predictions
        end
        @test only(G.score_group(changed,other)).unconstrained_log_mass != score.unconstrained_log_mass
        no_fit(sites,model;kwargs...) = model == :free ? mock_search(sites,model) :
            (; trials=[], smoothing=missing, refit=missing)
        partial = G.predict_group(bundle,:hokkaido;tuner=no_fit)
        @test partial.monotonic.status == "unresolved_tuning"
        unavailable = only(G.score_group(bundle,partial))
        @test unavailable.paired_weeks==0 && ismissing(unavailable.gain)
        @test all(r -> !ismissing(r.free_mass) && ismissing(r.mono_mass), unavailable.rows)
        output = joinpath(dir,"export")
        G.run_omission(source,:hokkaido,output;tuner=train)
        @test length(readlines(joinpath(output,"weekly.csv")))==261
        @test !isfile(joinpath(output,"example-outbreaks.csv"))
        record = TOML.parsefile(joinpath(output,"run.toml"))
        @test record["validation_group"]
        @test [t["strength"] for t in record["free"]["tuning"]] == collect(G.GRID)

        us = M9.FittingBundle("synthetic",[bundle.locations;copy_site(bundle["hhs5"],"hhs2")])
        pair = G.predict_group(us,:hhs_1_2;tuner=train)
        us_scores = G.score_group(us,pair)
        @test [s.paired_weeks for s in us_scores]==[259,260]
        @test all(s -> s.complete_comparison,us_scores)
        @test all(r -> 0 <= r.distribution.p <= 1, values(pair.free.prediction.predictions["hhs1"]))
        @test pair.free.prediction.donor_ids == ["hhs5"]

        @test_throws "synthetic" G.omission(G.EXAMPLE,"empirical")
        @test length(G.geographic_folds()) == 14
        @test all(f -> f.id != G.EXAMPLE,G.geographic_folds())
        special = G.omission(G.EXAMPLE,"synthetic")
        @test special.targets == ("JP-35",ntuple(i -> "JP-$(39+i)",7)...)
        extra = [copy_site(held,id) for id in special.targets]
        extended = M9.FittingBundle("synthetic",[bundle.locations; extra])
        demo = G.predict_group(extended,G.EXAMPLE;tuner=train)
        @test demo.retained == [s.id for s in bundle.locations]
        demo_scores = G.score_group(extended,demo)
        io = IOBuffer()
        G.write_outbreaks(io,extended,demo,demo_scores)
        lines = readlines(IOBuffer(take!(io)))
        @test length(lines)==33
        @test_throws ErrorException G.write_outbreaks(IOBuffer(),bundle,group,[score])
        seasons = G.predicted_outbreaks(extra[1],demo_scores[1],demo)
        @test all(r -> !ismissing(r.free) && !ismissing(r.monotonic), seasons)
        @test all(r -> r.stop-r.start in (Day(363),Day(370)),seasons)
        println("Paired weeks in mock exports: ",score.paired_weeks," and ",[s.paired_weeks for s in us_scores])
        println("Extra omission: ",length(lines)-1," location-years from copied synthetic calendars")
    end
end
