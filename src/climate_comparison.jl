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

function _outbreak_years(counts)
    return (; one_years=count(==(1), skipmissing(counts)),
            two_years=count(>=(2), skipmissing(counts)),
            unavailable_years=count(ismissing, counts))
end

function _modeled_outbreak_counts(rows, model, reported_class)
    years = _outbreak_years(getproperty(row, model) for row in rows)
    agrees = missing
    if years.unavailable_years == 0
        if reported_class === :one
            agrees = years.one_years >= 3
        elseif reported_class === :two
            agrees = years.two_years >= 2
        end
    end
    return (; years..., agrees)
end

function _location_outbreak_counts(rows, location)
    planned_years = length(location.years)
    omitted_years = planned_years - length(rows)
    observed = _outbreak_years(row.observed for row in rows)
    reported_class = if omitted_years > 0
        missing
    elseif observed.two_years >= 3
        :two
    elseif observed.one_years >= 3
        :one
    else
        :mixed
    end
    return (; location.country_code, planned_years, omitted_years, reported_class, rows, observed,
            unconstrained=_modeled_outbreak_counts(rows, :unconstrained, reported_class),
            monotonic=_modeled_outbreak_counts(rows, :monotonic, reported_class))
end

function _outbreak_location_totals(locations, reported_class, model)
    relevant = filter(location -> location.reported_class === reported_class, locations)
    agreements = [getproperty(location, model).agrees for location in relevant]
    return (; observed_locations=length(relevant),
            matched_locations=count(agreement -> agreement === true, agreements),
            unavailable_locations=count(ismissing, agreements))
end

_country_model_outbreak_counts(locations, model) = (;
    one=_outbreak_location_totals(locations, :one, model),
    two=_outbreak_location_totals(locations, :two, model))

function _country_outbreak_counts(locations)
    return (; planned_years=sum(location -> location.planned_years, locations; init=0),
            omitted_years=sum(location -> location.omitted_years, locations; init=0),
            unavailable_observed_years=sum(location -> location.observed.unavailable_years, locations; init=0),
            mixed_locations=count(location -> location.reported_class === :mixed, locations),
            unconstrained=_country_model_outbreak_counts(locations, :unconstrained),
            monotonic=_country_model_outbreak_counts(locations, :monotonic))
end

function _count_agreement(counts, model)
    any(country -> country.omitted_years > 0, counts) && return missing
    countries = map(country -> getproperty(country, model), counts)
    any(country -> country.one.unavailable_locations > 0 || country.two.unavailable_locations > 0,
        countries) && return missing
    observed_twos = sum(country.two.observed_locations for country in countries)
    observed_twos > 0 || return missing
    matched_twos = sum(country.two.matched_locations for country in countries)
    two_agreement = 3 * matched_twos >= 2 * observed_twos
    one_agreement = all(country -> 5 * country.one.matched_locations >= 4 * country.one.observed_locations,
                        countries)
    return two_agreement && one_agreement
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

_geographic_pass(countries) = all(country -> country.complete, countries) ?
    all(country -> country.gain >= 0, countries) : missing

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
                                 simulation_complete=false,
                                 fit_margin=log1p(0.05))

Apply the proposed interpretation to the two shared climate responses.
Supply `coverage` from the analysis plan and surveillance before scoring any
model. Each eligible location has an `id`, `country_code` (JP or US), the
planned `years` and a `weeks` dictionary keyed by
`(location_id, start_date, end_date)`. Include every scheduled native week
wholly within 2013–2017. Values are true where the surveillance observation
is eligible for scoring and false where it is known to be unavailable.

Supply four planned seasonal years per location. Each annual count row has
fields `id`, `country_code`, `year`, `observed`, `unconstrained` and
`monotonic`. Count both models on the seasonal years determined from the
reports. Use `missing` for a count the outbreak rule cannot assess. A
location is classified from the reports as recurrent one-outbreak (exactly
one in at least three years), recurrent two-outbreak (two or more in at
least three years), or mixed.

A model agrees when it gives two or more outbreaks in at least two years
in at least two-thirds of the recurrent two-outbreak locations, and one
outbreak in at least three years in at least 80% of the recurrent
one-outbreak locations in each country. A country without recurrent
one-outbreak locations contributes no requirement for that class.
Agreement is unavailable if there are no recurrent two-outbreak locations,
if a planned row is omitted, or if the model has a missing count in any
year at a scored location. Mixed locations are shown and excluded from
the agreement calculation.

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
The location summaries include the annual rows, the class determined from
reports and the agreement of each model. The country summaries give planned
and omitted years, missing reported counts, mixed locations and each model's
denominators, matches and unavailable comparisons for both scored classes.
"""
function interpret_climate_comparison(annual_counts; coverage, training=missing, rainfall=missing,
                                      japan_baseline=missing, geographic=missing,
                                      simulation_complete::Bool=false,
                                      fit_margin=log1p(0.05))
    isfinite(fit_margin) && fit_margin >= 0 ||
        throw(ArgumentError("the practical fit margin must be finite and nonnegative"))
    plan = _climate_coverage(coverage)
    for location in values(plan)
        length(location.years) == 4 && allunique(location.years) &&
            all(year -> year isa Integer && !(year isa Bool), location.years) ||
            throw(ArgumentError("each location needs four distinct integer count years"))
    end
    seen = Set()
    rows = map(collect(annual_counts)) do row
        haskey(plan, row.id) && plan[row.id].country_code == row.country_code &&
            row.year in plan[row.id].years ||
            throw(ArgumentError("annual count must identify a scheduled location and year"))
        key = (row.id, row.year)
        key in seen && throw(ArgumentError("duplicate annual count for location and year"))
        push!(seen, key)
        return (; row.id, row.country_code, row.year, observed=_count(row.observed),
                unconstrained=_count(row.unconstrained), monotonic=_count(row.monotonic))
    end
    location_counts = Dict(id => _location_outbreak_counts(filter(row -> row.id == id, rows), location)
                           for (id, location) in plan)
    country_counts = _by_country() do country
        locations = [location for location in values(location_counts) if location.country_code == country]
        _country_outbreak_counts(locations)
    end
    free_agrees = _count_agreement(country_counts, :unconstrained)
    mono_agrees = _count_agreement(country_counts, :monotonic)

    primary = _training_comparison(training, plan)
    with_rainfall = _training_comparison(rainfall, plan)
    with_baseline_change = _training_comparison(japan_baseline, plan)
    held_out = _climate_score_summary(geographic, plan)
    geographic_pass = _geographic_pass(held_out)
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
            fit_margin)
end
