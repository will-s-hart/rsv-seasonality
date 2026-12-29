_by_country(f) = (; JP=f("JP"), US=f("US"))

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

function _count_agreement(countries, threshold)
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

function _climate_score_summary(scores, roster)
    supplied = ismissing(scores) ? () : collect(scores)
    ids = [score.id for score in supplied]
    all(score -> get(roster, score.id, nothing) == score.country_code, supplied) &&
        allunique(ids) || throw(ArgumentError("score summaries must identify distinct scheduled locations"))
    return _by_country() do country
        expected_locations = count(==(country), values(roster))
        local_scores = filter(score -> score.country_code == country, supplied)
        observed_weeks = sum(score -> score.observed_weeks, local_scores; init=0)
        paired_weeks = sum(score -> score.paired_weeks, local_scores; init=0)
        has_pairs = paired_weeks > 0
        with_pairs = filter(score -> score.paired_weeks > 0, local_scores)
        free = has_pairs ? sum(score -> score.unconstrained_log_mass, with_pairs) : missing
        monotonic = has_pairs ? sum(score -> score.monotonic_log_mass, with_pairs) : missing
        gain = has_pairs ? _paired_log_gain(free, monotonic) : missing
        complete = has_pairs && length(local_scores) == expected_locations &&
                   all(score -> score.complete_comparison, local_scores) && !ismissing(gain)
        return (; expected_locations, scored_locations=length(local_scores), observed_weeks,
                paired_weeks, complete, gain, mean_gain=has_pairs ? gain / paired_weeks : missing)
    end
end

function _training_comparison(comparison, roster)
    cold_dry, hot_humid, cutoff, scores = ismissing(comparison) ?
        (missing, missing, missing, missing) :
        (comparison.cold_dry, comparison.hot_humid, comparison.cutoff, comparison.scores)
    (ismissing(cutoff) || isfinite(cutoff)) ||
        throw(ArgumentError("the simulated cutoff must be finite or missing"))
    countries = _climate_score_summary(scores, roster)
    usable = all(country -> country.complete && isfinite(country.gain), countries)
    gain = usable ? countries.JP.gain + countries.US.gain : missing
    usable && !isfinite(gain) && (gain = missing)
    clears_cutoff = (gain > 0) & (gain > cutoff)
    return (; cold_dry, hot_humid, shape=cold_dry & hot_humid, countries, gain, cutoff, clears_cutoff)
end

"""
    interpret_climate_comparison(annual_counts; training=missing, rainfall=missing,
                                 japan_baseline=missing, geographic=missing,
                                 simulation_complete=false, count_agreement=4//5,
                                 fit_margin=log1p(0.05))

Apply the proposed interpretation to the two shared climate responses.
Supply one row per planned location and count year with fields `id`,
`country_code` (JP or US), `year`, `observed`, `unconstrained` and `monotonic`.
Use every planned count year for every location eligible for the main
analysis after the predetermined exclusions for missing inputs. Use missing
counts for unavailable years. These annual rows establish the location
roster for every score.
Count agreement uses the observed one- and two-outbreak years. It requires
both classes overall, a second outbreak in at least two locations, and an
observed one- or two-outbreak year in each country.

For each training comparison, supply `cold_dry` and `hot_humid` as
true, false or missing for rises from a common interior minimum within
observed conditions. Supply the matched simulation `cutoff` in total
unpenalised log-likelihood units or missing. The joint training gain must
be positive and strictly exceed the cutoff. Supply `scores` as per-location
summaries with the fields returned by [`score_geographic_predictions`](@ref).
Use the fixed complete native weeks from 2013–2017 for all comparisons,
including `geographic`, which takes summaries from locations left out of
fitting. Use missing predictions on observed weeks when an arm's fit is
unusable. Set `simulation_complete` when the planned study has finished.

Return the three-way conclusion alongside the count, shape, training and
geographic evidence. Geography must be complete and at least tied in both
countries for either conclusion. Support takes precedence when the
support criteria pass. Unnecessary requires a known failed support
criterion, monotonic count agreement and practical training equivalence
within each country. An unavailable support criterion leaves the conclusion
unresolved when all the other support criteria could hold.
"""
function interpret_climate_comparison(annual_counts; training=missing, rainfall=missing,
                                      japan_baseline=missing, geographic=missing,
                                      simulation_complete::Bool=false, count_agreement=4//5,
                                      fit_margin=log1p(0.05))
    0 < count_agreement <= 1 || throw(ArgumentError("count agreement must lie in (0, 1]"))
    isfinite(fit_margin) && fit_margin >= 0 ||
        throw(ArgumentError("the practical fit margin must be finite and nonnegative"))
    roster = Dict{String,String}()
    seen = Set()
    rows = map(collect(annual_counts)) do row
        row.country_code in ("JP", "US") &&
            get!(roster, row.id, row.country_code) == row.country_code ||
            throw(ArgumentError("each location must use one supported country code"))
        key = (row.id, row.year)
        key in seen && throw(ArgumentError("duplicate annual count for location and year"))
        push!(seen, key)
        return (; row.id, row.country_code, observed=_count(row.observed),
                unconstrained=_count(row.unconstrained), monotonic=_count(row.monotonic))
    end
    counts(group) = (; unconstrained=_outbreak_agreement(group, :unconstrained),
                     monotonic=_outbreak_agreement(group, :monotonic),
                     unavailable_observed_years=count(row -> ismissing(row.observed), group),
                     other_observed_years=count(row -> row.observed !== missing &&
                                                      row.observed ∉ (1, 2), group))
    country_counts = _by_country(country -> counts(filter(row -> row.country_code == country, rows)))
    location_counts = Dict(id => counts(filter(row -> row.id == id, rows)) for id in keys(roster))
    free_agrees = _count_agreement(map(country -> country.unconstrained, country_counts), count_agreement)
    mono_agrees = _count_agreement(map(country -> country.monotonic, country_counts), count_agreement)

    primary = _training_comparison(training, roster)
    with_rainfall = _training_comparison(rainfall, roster)
    with_baseline_change = _training_comparison(japan_baseline, roster)
    held_out = _climate_score_summary(geographic, roster)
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
