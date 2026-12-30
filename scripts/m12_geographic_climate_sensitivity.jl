module M12GeographicClimateSensitivity

using Dates: Date
using RSVSeasonality: geographic_sensitivity_omissions

export compare_geographic_climate_effects

is_effect(x) = x isa Real && !(x isa Bool) && isfinite(x)

function compare_omission(omission, planned_days, full_effect, refits)
    retained = filter(day -> first(day) ∉ omission.targets, planned_days)
    refit = get(refits, omission.id, missing)
    paired = if ismissing(full_effect) || ismissing(refit)
        Tuple{String,Date}[]
    else
        filter(day -> is_effect(get(full_effect, day, missing)) &&
                      is_effect(get(refit, day, missing)), retained)
    end
    coverage = (; omission.id, omitted_locations=omission.targets,
                planned_days=length(retained), paired_days=length(paired))
    unavailable(status) = (; coverage..., status, daily=missing)

    isempty(retained) && return unavailable(:no_retained_weather)
    ismissing(full_effect) && return unavailable(:unusable_full_fit)
    haskey(refits, omission.id) || return unavailable(:refit_not_supplied)
    ismissing(refit) && return unavailable(:unusable_refit)
    length(paired) == length(retained) || return unavailable(:incomplete_effects)

    # Give each location equal weight, then each date within a location.
    days_by_location = Dict{String,Int}()
    for (id, _) in paired
        days_by_location[id] = get(days_by_location, id, 0) + 1
    end
    centre(effect) = sum(effect[day] / days_by_location[first(day)] for day in paired) /
                     length(days_by_location)
    full_mean, refit_mean = centre(full_effect), centre(refit)
    daily = map(paired) do day
        full_log_effect = full_effect[day] - full_mean
        refit_log_effect = refit[day] - refit_mean
        return (; location=first(day), date=last(day), full_log_effect, refit_log_effect,
                difference=refit_log_effect - full_log_effect)
    end
    return (; coverage..., status=:ok, daily)
end

"""
    compare_geographic_climate_effects(observed_days, full_effect, refits)

Compare the shared log climate effect from the full fit with each prespecified
geographic omission. Supply the planned observed-weather `(location_id, Date)`
keys and a dictionary of log effects keyed by these days for each qualified
fit. For HHS regions, supply the daily population-weighted state log effects.
Use the same weather input in both evaluations. The dictionaries may use the
fit's own centring and may include additional days.

Key `refits` by omission ID from `geographic_sensitivity_omissions()`. Missing
fit values indicate unsuccessful fits. For each comparison, centre both
effects over the same weather in retained locations, weighting locations
equally and days equally within each location. Daily differences are omission
minus full, on the log scale. A gap in either estimate for a planned day
leaves the comparison unavailable. This comparison describes sensitivity
along the retained weather series.
"""
function compare_geographic_climate_effects(observed_days, full_effect, refits)
    days = collect(observed_days)
    !isempty(days) && allunique(days) &&
        all(day -> day isa Tuple{AbstractString,Date} && !isempty(first(day)), days) ||
        throw(ArgumentError("supply distinct location and date keys for observed weather"))
    sort!(days)
    omissions = geographic_sensitivity_omissions()
    all(id -> any(omission -> omission.id == id, omissions), keys(refits)) ||
        throw(ArgumentError("unrecognised geographic omission"))
    return map(omission -> compare_omission(omission, days, full_effect, refits), omissions)
end

end
