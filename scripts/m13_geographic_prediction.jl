module M13GeographicPrediction

using Dates: Date, Day
using RSVSeasonality: geographic_folds, score_geographic_predictions,
    _climate_coverage, _climate_score_summary, _geographic_pass

include("m9_bundle_format.jl")
using .M9BundleFormat: LAST_DAY, native_week_starts

export summarize_geographic_predictions, write_geographic_gains, write_geographic_pass

function _fold_predictions(fold, predictions, model)
    ismissing(predictions) && return missing
    by_location = getproperty(predictions, model)
    (ismissing(by_location) || issubset(keys(by_location), fold.targets)) ||
        throw(ArgumentError("predictions for $(fold.id) contain a location outside the group"))
    return by_location
end

_location_predictions(predictions, id) = ismissing(predictions) ? missing :
    get(predictions, id, missing)

function _require_native_calendar(target)
    expected = Set((start, start + Day(6)) for start in native_week_starts(target.country_code)
                   if Date(2013, 1, 1) <= start && start + Day(6) <= LAST_DAY)
    supplied = Set((week.start_date, week.end_date) for week in target.weeks)
    length(target.weeks) == length(expected) && supplied == expected ||
        throw(ArgumentError("target $(target.id) must cover the full 2013–2017 native surveillance calendar"))
end

"""
    summarize_geographic_predictions(targets, observations, predictions)

Score the unconstrained and monotonic fits for the 14 planned groups of
locations left out. Supply every planned outcome-free `GeographicTarget` and
the separate surveillance dictionary from `geographic_observations` for each
target ID. Each target and its surveillance dictionary must cover every
complete native week in 2013–2017, with `missing` for unavailable observations.

Key `predictions` by the IDs in `geographic_folds()`. Each group has
`unconstrained` and `monotonic` fields containing the target dictionaries
returned in `predict_geographic_fold(...).predictions`. Omitted groups,
locations or weeks and `missing` predictions are retained as gaps. The
predictions must belong to the corresponding group and native weeks.
Supply only the 14 main groups. The simulated omission of Kyushu and
Yamaguchi is a separate comparison.

Return the group and country totals, the per-location paired scores and
`geographic_pass`. A country total is complete when every planned location
has complete scores with a defined aggregate gain. The decision requires
complete totals for both countries and a nonnegative gain in each.
"""
function summarize_geographic_predictions(targets, observations, predictions)
    folds = geographic_folds()
    fold_ids = Set(fold.id for fold in folds)
    planned = Set(id for fold in folds for id in fold.targets)
    targets = collect(targets)
    by_location = Dict(target.id => target for target in targets)
    length(targets) == length(by_location) && Set(keys(by_location)) == planned ||
        throw(ArgumentError("supply one target for each planned location"))
    Set(keys(observations)) == planned ||
        throw(ArgumentError("supply planned surveillance separately for each target"))
    issubset(keys(predictions), fold_ids) ||
        throw(ArgumentError("predictions contain a group outside the 14 planned omissions"))

    coverage = _climate_coverage((; target.id, target.country_code,
        weeks=Dict(key => !ismissing(observation) for (key, observation) in observations[target.id]))
        for target in targets)
    by_group = map(folds) do fold
        fits = get(predictions, fold.id, missing)
        free = _fold_predictions(fold, fits, :unconstrained)
        monotonic = _fold_predictions(fold, fits, :monotonic)
        return map(fold.targets) do id
            target = by_location[id]
            target.country_code == fold.country_code ||
                throw(ArgumentError("target $id must match the group's country"))
            _require_native_calendar(target)
            return score_geographic_predictions(target, observations[id],
                _location_predictions(free, id), _location_predictions(monotonic, id))
        end
    end
    scores = collect(Iterators.flatten(by_group))
    countries = _climate_score_summary(scores, coverage)
    groups = map(folds, by_group) do fold, local_scores
        group_coverage = Dict(id => coverage[id] for id in fold.targets)
        totals = getproperty(_climate_score_summary(local_scores, group_coverage),
                             Symbol(fold.country_code))
        return (; fold.id, fold.country_code, totals)
    end
    return (; countries, groups, scores, geographic_pass=_geographic_pass(countries))
end

_csv_row(io, fields...) = println(io, join((coalesce(field, "") for field in fields), ','))
_complete_gain(totals) = totals.complete ? totals.gain : missing

function _group_label(fold)
    fold.country_code == "JP" && return titlecase(string(fold.id))
    return "HHS " * join((id[4:end] for id in fold.targets), " and ")
end

"""
    write_geographic_gains(directory, comparison)

Write Figure 5's `geographic-gains.csv` and the per-location
`geographic-coverage.csv`. A gain is blank when the comparison is
incomplete or undefined. A defined infinite gain is preserved.
"""
function write_geographic_gains(directory, comparison)
    mkpath(directory)
    folds = geographic_folds()
    open(joinpath(directory, "geographic-gains.csv"), "w") do io
        println(io, "country,group,total,gain")
        for (country, label) in ((:JP, "Japan"), (:US, "US"))
            _csv_row(io, country, label, "TRUE", _complete_gain(getproperty(comparison.countries, country)))
        end
        for (fold, group) in zip(folds, comparison.groups)
            _csv_row(io, group.country_code, _group_label(fold), "FALSE", _complete_gain(group.totals))
        end
    end
    group_for_location = Dict(id => fold.id for fold in folds for id in fold.targets)
    open(joinpath(directory, "geographic-coverage.csv"), "w") do io
        println(io, "country,group,location_id,expected_weeks,exposed_weeks,observed_weeks,paired_weeks,",
                "missing_unconstrained,missing_monotonic,undefined_gain_weeks,complete")
        for score in comparison.scores
            _csv_row(io, score.country_code, group_for_location[score.id], score.id,
                score.expected_weeks, score.exposed_weeks, score.observed_weeks, score.paired_weeks,
                score.missing_unconstrained, score.missing_monotonic, score.undefined_gain_weeks,
                score.complete_comparison)
        end
    end
    return directory
end

"""
    write_geographic_pass(io, decisions)

Write `simulation_id => geographic_pass` pairs for the planned
moderate-effect evaluation datasets in the simulation detection summary.
Write a blank decision when geographic prediction is unresolved.
"""
function write_geographic_pass(io::IO, decisions)
    rows = collect(decisions)
    ids = [id for (id, _) in rows]
    allunique(ids) && all(id -> id isa AbstractString && occursin(r"^[A-Za-z0-9][A-Za-z0-9_.-]*\z", id), ids) ||
        throw(ArgumentError("supply distinct simulation IDs"))
    all(decision -> ismissing(decision) || decision isa Bool, (decision for (_, decision) in rows)) ||
        throw(ArgumentError("each geographic decision must be a Boolean or missing"))
    println(io, "simulation_id,geographic_pass")
    for (id, decision) in rows
        _csv_row(io, id, decision)
    end
    return nothing
end

end
