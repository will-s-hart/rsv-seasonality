module TestM12PooledSmoothing

using Dates: Date
using Test

include("../scripts/m12_pooled_smoothing.jl")
using .M12PooledSmoothing: pooled_smoothing, smoothing_simulation_ids

const WEEKS = [("JP-01", Date(2017, 1, 2)), ("hhs1", Date(2017, 1, 1))]

function candidate(direction, score; converged=true)
    return (; direction, result=(; fit=(; score), diagnostics=Dict("converged" => converged)))
end

function trial(configuration, model, simulation_id, smoothing)
    increasing = (simulation_id == "smoothing-flat-1") == (configuration == :default && smoothing != 1)
    candidates = if model === :monotonic
        (candidate(:decreasing, increasing ? -2 : -1), candidate(:increasing, increasing ? -1 : -2))
    else
        (candidate(:free, -1),)
    end
    return (; configuration, model, simulation_id, smoothing, candidates)
end

function mock_week_scores(t, selected)
    preferred = t.model == :free ? :free : first(sort(collect(t.candidates); by=c -> -c.result.fit.score)).direction
    selected.direction == preferred || return [week => 0 for week in WEEKS]
    score = if t.configuration == :rainfall
        t.smoothing == 10 ? -1 : -3
    elseif t.model == :monotonic
        t.smoothing == 0 ? -1 : -3
    elseif t.smoothing == 0
        t.simulation_id == "smoothing-flat-1" ? -12 : -2
    else
        -3
    end
    return [WEEKS[2] => 0, WEEKS[1] => score]
end

@testset "Pool smoothing scores across planned simulations" begin
    @test length(smoothing_simulation_ids()) == 80
    @test allunique(smoothing_simulation_ids())
    ids = smoothing_simulation_ids(1)
    configurations, models, grid = (:default, :rainfall), (:free, :monotonic), (10, 0, 1)
    trials = [trial(c, m, id, s) for c in configurations for m in models for id in ids for s in grid]
    pool(rows, scorer=mock_week_scores; weeks=WEEKS) =
        pooled_smoothing(scorer, rows, weeks, configurations; grid, models, replicates_per_scenario=1)

    result = pool(reverse(trials))
    free = result[:default, :free]
    @test [(t.smoothing, t.score) for t in free.totals] == [(0, -26), (1, -24), (10, -24)]
    @test free.smoothing == 1
    @test count(d -> d.score == -2, free.totals[1].datasets) == 7
    monotonic = result[:default, :monotonic]
    @test monotonic.smoothing == 0
    @test first(monotonic.totals[1].datasets).direction == :increasing
    @test last(monotonic.totals[1].datasets).direction == :decreasing
    @test first(monotonic.totals[2].datasets).direction == :decreasing
    @test first(result[:rainfall, :monotonic].totals[1].datasets).direction == :decreasing
    @test result[:rainfall, :free].smoothing == result[:rainfall, :monotonic].smoothing == 10

    target = findfirst(t -> t.configuration == :default && t.model == :monotonic &&
                            t.simulation_id == first(ids) && t.smoothing == 0, trials)
    bad_group(result) = result[:default, :monotonic]
    affected(result) = first(first(bad_group(result).totals).datasets)
    missing_trial = pool(trials[eachindex(trials) .!= target])
    @test ismissing(bad_group(missing_trial).smoothing)
    @test affected(missing_trial).status == :missing_trial
    @test affected(missing_trial).score === missing
    @test missing_trial[:default, :free].smoothing == 1

    for candidates in (missing, (candidate(:increasing, -1), candidate(:decreasing, -2; converged=false)),
                       (candidate(:increasing, -1), candidate(:decreasing, -Inf)),
                       (candidate(:increasing, -1),))
        changed = copy(trials)
        changed[target] = merge(changed[target], (; candidates))
        result = pool(changed, (t, c) -> begin
            t === changed[target] && error("an unqualified comparison was scored")
            mock_week_scores(t, c)
        end)
        @test bad_group(result).smoothing === missing
        @test affected(result).status == :unusable_fit
    end

    tied = copy(trials)
    tied[target] = merge(tied[target], (; candidates=(candidate(:decreasing, -1), candidate(:increasing, -1))))
    result = pool(tied, (t, c) -> t === tied[target] ?
                 [week => (c.direction == :increasing ? -1 : 0) for week in WEEKS] : mock_week_scores(t, c))
    @test affected(result).direction == :increasing
    @test affected(result).score == -2

    for weekly in (missing, [WEEKS[1] => -1], [WEEKS[1] => -1, WEEKS[1] => -2],
                   [WEEKS[1] => -1, ("hhs5", WEEKS[2][2]) => -2],
                   [WEEKS[1] => -1, ("hhs1", Date(2017, 1, 8)) => -2],
                   [WEEKS[1] => -1, WEEKS[2] => missing], [WEEKS[1] => NaN, WEEKS[2] => -1],
                   [WEEKS[1] => -1, WEEKS[2] => -Inf],
                   [WEEKS[1] => -floatmax(), WEEKS[2] => -floatmax()])
        result = pool(trials, (t, c) -> t === trials[target] ? weekly : mock_week_scores(t, c))
        @test bad_group(result).smoothing === missing
        @test affected(result).status == :unusable_score
        @test affected(result).score === missing
    end

    zero_score = pool(trials, (t, c) -> t === trials[target] ?
                      [week => 0 for week in WEEKS] : mock_week_scores(t, c))
    @test bad_group(zero_score).smoothing == 0
    @test affected(zero_score).score == 0
    @test affected(zero_score).status == :ok

    overflow = pool(trials, (t, c) -> [WEEKS[1] => -floatmax(), WEEKS[2] => 0.0])
    @test bad_group(overflow).smoothing === missing
    @test bad_group(overflow).totals[1].score === missing
    @test affected(overflow).status == :ok

    @test_throws ArgumentError pool([trials; first(trials)])
    @test_throws ArgumentError pool([merge(first(trials), (; simulation_id="evaluation-flat-1"))])
    @test_throws ArgumentError pool(trials; weeks=[WEEKS; [("hhs1", Date(2017, 12, 31))]])
end

end
