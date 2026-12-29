const LOCAL_WEATHER_REFERENCES = (:cold_dry, :intermediate, :hot_humid)

function _local_weather_contrast(plan, effects, from, to)
    ids = sort!([id for (id, location) in plan
                 if location.supported_weather[from] && location.supported_weather[to]])
    changes = map(ids) do id
        response = ismissing(effects) ? missing : get(effects, id, missing)
        ismissing(response) && return missing
        lower = get(response, from, missing)
        upper = get(response, to, missing)
        change = upper - lower
        return !ismissing(change) && isfinite(change) ? change : missing
    end
    comparable = length(ids) >= 2
    complete = comparable && all(!ismissing, changes)
    if complete
        smallest, largest = argmin(changes), argmax(changes)
        smallest == largest && (largest = length(ids))
        difference = changes[largest] - changes[smallest]
        if isfinite(difference)
            return (; from, to, ids, changes, comparable, difference,
                    locations=(ids[smallest], ids[largest]))
        end
    end
    return (; from, to, ids, changes, comparable, difference=missing, locations=missing)
end

"""
    detects_local_climate_difference(gain, cutoff, shape_difference)

Apply the global decision. A missing gain, cutoff or shape comparison
leaves detection unresolved, as does a nonfinite gain or cutoff.
"""
function detects_local_climate_difference(gain, cutoff, shape_difference)
    any(ismissing, (gain, cutoff, shape_difference)) && return missing
    isfinite(gain) && isfinite(cutoff) || return missing
    return shape_difference && clears_calibrated_fit_gain(gain, cutoff)
end

"""
    compare_local_climate_responses(coverage; scores=missing, effects=missing, cutoff=missing,
                                    minimum_difference=log1p(0.10))

Compare the local-input and shared networks on the same eligible native
weeks. Each location in `coverage` has an `id`, `country_code`, a Boolean
`weeks` dictionary keyed by `(id, start_date, end_date)`, and a
`supported_weather` named tuple with Boolean flags for `cold_dry`,
`intermediate` and `hot_humid`. Set the flags from common 2013–2017
weather reference points before seeing fits. Supply `scores` in the format
returned by [`score_geographic_predictions`](@ref), placing the local-input
fit first and the shared fit second. Check fit qualification upstream and
leave predictions missing on eligible weeks for an unusable fit.

Give each location's three fitted log climate effects in `effects[id]`,
keyed by the same names as the support flags. Evaluate the local-input
network at the same weather reference points for every location, using
each location's fitted input. Only supported points enter the comparison.
Use missing, omitted or nonfinite effects for unavailable evaluations.
The effect table or an individual location's response may also be missing.

For each weather transition, compare the change in log transmission
between locations that both support the two endpoints. A range of changes
at least `minimum_difference` on the log scale supplies shape evidence.
We require complete effects for every comparable transition and at least
one comparable transition. `cutoff` is the independently calibrated
local-minus-shared gain on the joint unpenalised log-likelihood scale.
"""
function compare_local_climate_responses(coverage; scores=missing, effects=missing, cutoff=missing,
                                         minimum_difference=log1p(0.10))
    isfinite(minimum_difference) && minimum_difference > 0 ||
        throw(ArgumentError("the minimum log-multiplier difference must be finite and positive"))
    (ismissing(cutoff) || isfinite(cutoff)) ||
        throw(ArgumentError("the calibrated cutoff must be finite or missing"))
    plan = _climate_coverage(coverage)
    for location in values(plan)
        all(reference -> get(location.supported_weather, reference, missing) isa Bool,
            LOCAL_WEATHER_REFERENCES) ||
            throw(ArgumentError("each location needs Boolean support at each weather reference"))
    end
    countries = _climate_score_summary(scores, plan)
    usable = all(country -> country.complete && isfinite(country.gain), countries)
    local_loglik = usable ? sum(country -> country.first_log_mass, countries) : missing
    shared_loglik = usable ? sum(country -> country.second_log_mass, countries) : missing
    gain = local_loglik - shared_loglik
    if usable && !isfinite(gain)
        local_loglik = shared_loglik = gain = missing
    end

    contrasts = [_local_weather_contrast(plan, effects, from, to)
                 for (index, from) in enumerate(LOCAL_WEATHER_REFERENCES)
                 for to in LOCAL_WEATHER_REFERENCES[(index + 1):end]]
    comparable = filter(contrast -> contrast.comparable, contrasts)
    largest_difference = isempty(comparable) || any(c -> ismissing(c.difference), comparable) ?
                         missing : maximum(contrast -> contrast.difference, comparable)
    shape_difference = largest_difference >= minimum_difference
    detected = detects_local_climate_difference(gain, cutoff, shape_difference)
    return (; detected, countries, local_loglik, shared_loglik, gain, cutoff, shape_difference,
            largest_difference, minimum_difference, contrasts)
end
