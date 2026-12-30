_by_country(f) = (; JP=f("JP"), US=f("US"))

function _climate_coverage(coverage)
    locations = collect(coverage)
    plan = Dict(location.id => location for location in locations)
    length(plan) == length(locations) || throw(ArgumentError("duplicate planned location"))
    for location in locations
        location.country_code in ("JP", "US") ||
            throw(ArgumentError("each location must use one supported country code"))
        all(location.weeks) do (key, observed)
            key isa Tuple && length(key) == 3 && first(key) == location.id && observed isa Bool
        end || throw(ArgumentError("planned weeks need native keys and a Boolean observation status"))
    end
    return plan
end

function _agreement_for_count(rows, observed_count, model)
    relevant = filter(row -> row.observed === observed_count, rows)
    matched = filter(row -> getproperty(row, model) === observed_count, relevant)
    return (; observed_years=length(relevant), matched_years=length(matched),
            unavailable_years=count(row -> ismissing(getproperty(row, model)), relevant),
            observed_locations=length(unique(row.id for row in relevant)),
            matched_locations=length(unique(row.id for row in matched)))
end

_outbreak_agreement(rows, model) =
    (; one=_agreement_for_count(rows, 1, model), two=_agreement_for_count(rows, 2, model))

function _count_agreement(counts, model, threshold)
    ismissing(threshold) && return missing
    any(country -> country.omitted_years > 0, counts) && return missing
    countries = map(country -> getproperty(country, model), counts)
    classes = (countries.JP.one, countries.JP.two, countries.US.one, countries.US.two)
    sum(country.two.observed_locations for country in countries) >= 2 || return missing
    sum(country.one.observed_years for country in countries) > 0 || return missing
    all(country -> country.one.observed_years + country.two.observed_years > 0, countries) ||
        return missing
    any(class -> class.unavailable_years > 0, classes) && return missing
    return all(classes) do class
        return class.matched_years >= threshold * class.observed_years &&
               class.matched_locations >= threshold * class.observed_locations
    end
end

function _score_coverage(weeks, score)
    rows = ismissing(score) ? () : score.rows
    reported = Set(row.key for row in rows)
    length(reported) == length(rows) || throw(ArgumentError("duplicate scored native week"))
    expected_weeks = length(weeks)
    planned_observed_weeks = count(values(weeks))
    omitted_weeks = count(key -> key ∉ reported, keys(weeks))
    unexpected_weeks = count(key -> !haskey(weeks, key), reported)
    observation_mismatches = count(row -> haskey(weeks, row.key) &&
                                         row.observed != weeks[row.key], rows)
    complete = !ismissing(score) && score.complete_comparison &&
               omitted_weeks == unexpected_weeks == observation_mismatches == 0
    return (; expected_weeks, planned_observed_weeks,
            planned_unavailable_weeks=expected_weeks - planned_observed_weeks,
            omitted_weeks, unexpected_weeks, observation_mismatches, complete)
end

function _climate_score_summary(scores, plan)
    supplied = ismissing(scores) ? () : collect(scores)
    by_location = Dict(score.id => score for score in supplied)
    all(score -> haskey(plan, score.id) && plan[score.id].country_code == score.country_code, supplied) &&
        length(by_location) == length(supplied) ||
        throw(ArgumentError("score summaries must identify distinct scheduled locations"))
    return _by_country() do country
        coverage = Dict(id => _score_coverage(location.weeks, get(by_location, id, missing))
                        for (id, location) in plan if location.country_code == country)
        expected_locations = length(coverage)
        local_scores = filter(score -> score.country_code == country, supplied)
        observed_weeks = sum(score -> score.observed_weeks, local_scores; init=0)
        paired_weeks = sum(score -> score.paired_weeks, local_scores; init=0)
        has_pairs = paired_weeks > 0
        with_pairs = filter(score -> score.paired_weeks > 0, local_scores)
        free = has_pairs ? sum(score -> score.unconstrained_log_mass, with_pairs) : missing
        monotonic = has_pairs ? sum(score -> score.monotonic_log_mass, with_pairs) : missing
        gain = has_pairs ? _paired_log_gain(free, monotonic) : missing
        complete = has_pairs && all(location -> location.complete, values(coverage)) && !ismissing(gain)
        return (; expected_locations, scored_locations=length(local_scores), observed_weeks,
                paired_weeks, coverage, complete, first_log_mass=free, second_log_mass=monotonic,
                gain, mean_gain=has_pairs ? gain / paired_weeks : missing)
    end
end

"""
    clears_calibrated_fit_gain(gain, cutoff)

Test whether the unpenalised log-likelihood gain is strictly positive and
strictly above the calibrated cutoff. A missing input leaves the result
missing unless the other input determines failure.
"""
clears_calibrated_fit_gain(gain, cutoff) = (gain > 0) & (gain > cutoff)

function _training_comparison(comparison, plan)
    cold_dry, hot_humid, cutoff, scores = ismissing(comparison) ?
        (missing, missing, missing, missing) :
        (comparison.cold_dry, comparison.hot_humid, comparison.cutoff, comparison.scores)
    (ismissing(cutoff) || isfinite(cutoff)) ||
        throw(ArgumentError("the simulated cutoff must be finite or missing"))
    countries = _climate_score_summary(scores, plan)
    usable = all(country -> country.complete && isfinite(country.gain), countries)
    gain = usable ? countries.JP.gain + countries.US.gain : missing
    usable && !isfinite(gain) && (gain = missing)
    clears_cutoff = clears_calibrated_fit_gain(gain, cutoff)
    return (; cold_dry, hot_humid, shape=cold_dry & hot_humid, countries, gain, cutoff, clears_cutoff)
end

"""
    interpret_climate_comparison(annual_counts; coverage, training=missing, rainfall=missing,
                                 japan_baseline=missing, geographic=missing,
                                 simulation_complete=false, count_agreement=missing,
                                 fit_margin=log1p(0.05))

Apply the proposed interpretation to the two shared climate responses.
Supply `coverage` from the analysis plan and surveillance before scoring any
model. Each eligible location has an `id`, `country_code` (JP or US), the
planned `years` and a `weeks` dictionary keyed by
`(location_id, start_date, end_date)`. Include every scheduled native week
wholly within 2013–2017. Values are true where the surveillance observation
is eligible for scoring and false where it is known to be unavailable.

Supply one row per planned location-year with fields `id`, `country_code`,
`year`, `observed`, `unconstrained` and `monotonic`. Use a missing observed
count for a year that the outbreak-counting rule cannot assess. The default
reports annual count summaries and leaves agreement unresolved for both
models. An explicit `count_agreement` threshold in `(0, 1]` exercises the
provisional exact-match rule. That rule uses the observed one- and two-outbreak
years and requires both classes overall, a second outbreak in at least two
locations, and an observed one- or two-outbreak year in each country. An
omitted planned location-year leaves agreement unresolved even with a threshold.

For each training comparison, supply `cold_dry` and `hot_humid` as
true, false or missing for rises from a common interior minimum within
observed conditions. Supply the matched simulation `cutoff` in total
unpenalised log-likelihood units or missing. The joint training gain must
be positive and strictly exceed the cutoff. Supply `scores` as per-location
summaries with the fields returned by [`score_geographic_predictions`](@ref).
Every comparison must cover the planned week keys and observation statuses.
For `geographic`, supply summaries from locations left out of fitting. Use
missing predictions on observed weeks when a model fit is unusable. A week
known to be unavailable in surveillance needs a score row but no prediction.
Set `simulation_complete` when the planned study has finished.

Return the three-way conclusion alongside the count, shape, training and
geographic evidence. Geography must be complete and at least tied in both
countries for either conclusion. Support takes precedence when the
support criteria pass. Unnecessary requires a known failed support
criterion, monotonic count agreement and practical training equivalence
within each country. An unavailable support criterion leaves the conclusion
unresolved when all the other support criteria could hold.
With the default count criterion, the conclusion is unresolved.
"""
function interpret_climate_comparison(annual_counts; coverage, training=missing, rainfall=missing,
                                      japan_baseline=missing, geographic=missing,
                                      simulation_complete::Bool=false, count_agreement=missing,
                                      fit_margin=log1p(0.05))
    (ismissing(count_agreement) || 0 < count_agreement <= 1) ||
        throw(ArgumentError("count agreement must be missing or lie in (0, 1]"))
    isfinite(fit_margin) && fit_margin >= 0 ||
        throw(ArgumentError("the practical fit margin must be finite and nonnegative"))
    plan = _climate_coverage(coverage)
    for location in values(plan)
        allunique(location.years) && all(year -> year isa Integer && !(year isa Bool), location.years) ||
            throw(ArgumentError("each location needs distinct integer count years"))
    end
    seen = Set()
    rows = map(collect(annual_counts)) do row
        haskey(plan, row.id) && plan[row.id].country_code == row.country_code &&
            row.year in plan[row.id].years ||
            throw(ArgumentError("annual count must identify a scheduled location and year"))
        key = (row.id, row.year)
        key in seen && throw(ArgumentError("duplicate annual count for location and year"))
        push!(seen, key)
        return (; row.id, row.country_code, observed=_count(row.observed),
                unconstrained=_count(row.unconstrained), monotonic=_count(row.monotonic))
    end
    counts(group, planned_years) = (;
        planned_years, omitted_years=planned_years - length(group),
        unconstrained=_outbreak_agreement(group, :unconstrained),
        monotonic=_outbreak_agreement(group, :monotonic),
        unavailable_observed_years=count(row -> ismissing(row.observed), group),
        other_observed_years=count(row -> row.observed !== missing && row.observed ∉ (1, 2), group))
    country_counts = _by_country() do country
        planned_years = sum(length(location.years) for location in values(plan)
                            if location.country_code == country; init=0)
        counts(filter(row -> row.country_code == country, rows), planned_years)
    end
    location_counts = Dict(id => counts(filter(row -> row.id == id, rows), length(location.years))
                           for (id, location) in plan)
    free_agrees = _count_agreement(country_counts, :unconstrained, count_agreement)
    mono_agrees = _count_agreement(country_counts, :monotonic, count_agreement)

    primary = _training_comparison(training, plan)
    with_rainfall = _training_comparison(rainfall, plan)
    with_baseline_change = _training_comparison(japan_baseline, plan)
    held_out = _climate_score_summary(geographic, plan)
    geographic_pass = all(country -> country.complete, held_out) ?
        all(country -> country.gain >= 0, held_out) : missing
    fits_equivalent = ismissing(primary.gain) ? missing :
        all(country -> abs(country.mean_gain) <= fit_margin, primary.countries)
    support = free_agrees & primary.shape & primary.clears_cutoff &
              with_rainfall.shape & with_rainfall.clears_cutoff &
              with_baseline_change.shape & with_baseline_change.clears_cutoff & geographic_pass

    conclusion = :unresolved
    if simulation_complete && geographic_pass === true
        if support === true
            conclusion = :supported
        elseif support === false && mono_agrees === true && fits_equivalent === true
            conclusion = :unnecessary
        end
    end
    rainfall_removes_hot_humid_rise = primary.hot_humid & !with_rainfall.hot_humid
    return (; conclusion, country_counts, location_counts, free_agrees, mono_agrees,
            primary, with_rainfall, with_baseline_change, held_out, geographic_pass,
            fits_equivalent, support, rainfall_removes_hot_humid_rise, simulation_complete,
            count_agreement, fit_margin)
end
