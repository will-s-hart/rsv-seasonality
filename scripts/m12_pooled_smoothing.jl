module M12PooledSmoothing

using Dates: Date, Day
using RSVSeasonality: TRANSMISSION_SCENARIOS, simulation_replicate

const STUDY_SMOOTHING_GRID = (0, 1, 10, 100)

"""Return the planned independent constant-reporting smoothing dataset IDs."""
function smoothing_simulation_ids(replicates_per_scenario=10)
    replicates_per_scenario isa Integer && !(replicates_per_scenario isa Bool) &&
        replicates_per_scenario > 0 || throw(ArgumentError("expected a positive replicate count"))
    return [simulation_replicate(scenario, :smoothing, index).simulation_id
            for scenario in TRANSMISSION_SCENARIOS for index in 1:replicates_per_scenario]
end

finite_score(x) = x isa Real && !(x isa Bool) && isfinite(x)

function training_candidate(candidates, model)
    ismissing(candidates) && return missing
    directions = model === :monotonic ? (:increasing, :decreasing) : (:free,)
    length(candidates) == length(directions) &&
        issetequal((c.direction for c in candidates), directions) || return missing
    all(c -> get(c.result.diagnostics, "converged", false) === true &&
             finite_score(c.result.fit.score), candidates) || return missing

    # Keep the fitter's increasing direction on an exact training tie.
    ordered = map(d -> only(c for c in candidates if c.direction === d), directions)
    return reduce((best, c) -> c.result.fit.score > best.result.fit.score ? c : best, ordered)
end

function complete_sum(scores)
    all(finite_score, scores) || return missing
    total = sum(scores)
    return finite_score(total) ? total : missing
end

function complete_week_score(scored_weeks, planned_weeks)
    ismissing(scored_weeks) && return missing
    rows = collect(scored_weeks)
    length(rows) == length(planned_weeks) || return missing
    scores = Dict(rows)
    issetequal(keys(scores), planned_weeks) || return missing
    return complete_sum([scores[key] for key in planned_weeks])
end

"""
    pooled_smoothing(score_weeks, trials, planned_weeks, configurations;
                     grid=(0, 1, 10, 100), models=(:free, :monotonic),
                     replicates_per_scenario=10)

Choose one smoothing strength per model and fitting configuration. Each trial
has `configuration`, `model`, `simulation_id`, `smoothing` and `candidates`.
Candidates have the regional fitter's fields `direction`, `result.fit.score`
(the penalised training objective) and `result.diagnostics["converged"]`.
Supply the training candidates from 2013–2016 for every strength, including
both directions in the monotonic comparison. An exact training tie selects
the increasing direction.

Call `score_weeks(trial, candidate)` only for the training-selected candidate.
It must return actual `(location_id, week_start) => log_score` pairs or
`missing`. Supply a common set of eligible native weeks in 2017 as
`planned_weeks`, fixed before fitting. The default uses the ten independent
constant-reporting smoothing datasets per transmission scenario.

The returned dictionary is keyed by `(configuration, model)`. Each entry has
`smoothing` and `totals`, with scores and directions for each planned dataset.
Selection is missing if any trial or score in the grid is unavailable.
The lower strength wins an exact tie in the pooled score.

```julia
results = pooled_smoothing(trials, planned_weeks, (:default, :rainfall)) do trial, candidate
    weekly_scores(candidate.problem, candidate.result, locations[trial.simulation_id])
end
strength = results[:default, :monotonic].smoothing
```

`weekly_scores` is the adapter to the regional forecasting loop. It needs to
return actual weekly scores with their keys. Call the training trial loop
before its dataset-specific refit. For a constructed example, run
`julia --startup-file=no --project=. test/m12_pooled_smoothing.jl`.
"""
function pooled_smoothing(score_weeks, trials, planned_weeks, configurations;
                          grid=STUDY_SMOOTHING_GRID, models=(:free, :monotonic),
                          replicates_per_scenario=10)
    configurations, models = collect(configurations), collect(models)
    !isempty(configurations) && allunique(configurations) ||
        throw(ArgumentError("expected distinct fitting configurations"))
    !isempty(models) && allunique(models) && all(m -> m in (:free, :monotonic, :varying), models) ||
        throw(ArgumentError("expected distinct network models"))
    strengths = collect(grid)
    !isempty(strengths) && allunique(strengths) && all(s -> finite_score(s) && s >= 0, strengths) ||
        throw(ArgumentError("expected a distinct, finite and nonnegative smoothing grid"))
    sort!(strengths)
    weeks = collect(planned_weeks)
    !isempty(weeks) && allunique(weeks) &&
        all(w -> w isa Tuple{AbstractString,Date} && !isempty(w[1]) &&
                 Date(2017, 1, 1) <= w[2] <= Date(2017, 12, 31) - Day(6), weeks) ||
        throw(ArgumentError("expected distinct location and start-date keys for complete 2017 weeks"))
    sort!(weeks)

    ids = smoothing_simulation_ids(replicates_per_scenario)
    plan = Set((c, m, id, s) for c in configurations for m in models for id in ids for s in strengths)
    evidence = Dict{eltype(plan),NamedTuple}()
    for trial in trials
        key = (trial.configuration, trial.model, trial.simulation_id, trial.smoothing)
        key in plan || throw(ArgumentError("unplanned smoothing trial: $key"))
        haskey(evidence, key) && throw(ArgumentError("duplicate smoothing trial: $key"))
        selected = training_candidate(trial.candidates, trial.model)
        if ismissing(selected)
            evidence[key] = (; score=missing, direction=missing, status=:unusable_fit)
            continue
        end
        score = complete_week_score(score_weeks(trial, selected), weeks)
        status = ismissing(score) ? :unusable_score : :ok
        evidence[key] = (; score, selected.direction, status)
    end

    function summarize(configuration, model)
        absent = (; score=missing, direction=missing, status=:missing_trial)
        totals = map(strengths) do smoothing
            datasets = [merge((; simulation_id), get(evidence, (configuration, model, simulation_id, smoothing), absent))
                        for simulation_id in ids]
            return (; smoothing, score=complete_sum([d.score for d in datasets]), datasets)
        end
        # Strengths are sorted so the smaller one wins an exact score tie.
        smoothing = missing
        if all(t -> !ismissing(t.score), totals)
            smoothing = reduce((best, t) -> t.score > best.score ? t : best, totals).smoothing
        end
        return (; smoothing, totals)
    end
    return Dict((c, m) => summarize(c, m) for c in configurations for m in models)
end

end
