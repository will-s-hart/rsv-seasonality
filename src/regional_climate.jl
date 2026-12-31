# M9 member weather is already averaged within each state or prefecture.
# Keep the state dimension until *after* applying the response.
function _member_inputs(location, rainfall)
    members, dates = location.members, location.dates
    isempty(members) && throw(ArgumentError("no weather members for $(location.id)"))
    length(unique(m.id for m in members)) == length(members) ||
        throw(ArgumentError("repeated weather member for $(location.id)"))
    for m in members
        length(m.temperature_c) == length(m.specific_humidity_g_kg) ==
            length(m.population_share) == length(dates) &&
            (!rainfall || length(m.precipitation_mm) == length(dates)) ||
            throw(ArgumentError("misaligned weather or shares for $(m.id)"))
    end

    function required(x, m, day)
        !ismissing(x) && isfinite(x) ||
            throw(ArgumentError("incomplete weather or share for $(m.id) on $(dates[day])"))
        return x
    end
    shares = [required(m.population_share[d], m, d) for m in members, d in eachindex(dates)]
    all(>(0), shares) && all(s -> isapprox(sum(s), 1), eachcol(shares)) ||
        throw(ArgumentError("daily shares must be positive and sum to one for $(location.id)"))
    function point(m, d)
        t = required(m.temperature_c[d], m, d)
        q = required(m.specific_humidity_g_kg[d], m, d)
        rainfall || return (t, q)
        rain = required(m.precipitation_mm[d], m, d)
        rain >= 0 || throw(ArgumentError("negative rainfall for $(m.id) on $(dates[d])"))
        return (t, q, log1p(rain))
    end
    weather = [point(m, d) for m in members, d in eachindex(dates)]
    return (; id=location.id, weather, shares)
end

function _reference_average(f, rows)
    total = sum(rows) do row
        sum(d -> f(row, d), row.reference_days) / length(row.reference_days)
    end
    return total / length(rows)
end

function _member_average(f, row, day)
    return sum(m -> row.shares[m, day] * f(row.weather[m, day]), axes(row.weather, 1))
end

# Use the training distribution for the zero-input reference and slope penalty too.
function _climate_average(f, rows)
    return _reference_average(rows) do row, day
        _member_average(f, row, day)
    end
end

function _weather_moments(rows, k)
    # Taking differences first also detects a constant coordinate exactly.
    first_row = first(rows)
    origin = first_row.weather[1, first(first_row.reference_days)][k]
    centre = origin + _reference_average(rows) do row, d
        _member_average(x -> x[k] - origin, row, d)
    end
    variance = _reference_average(rows) do row, d
        _member_average(x -> abs2(x[k] - centre), row, d)
    end
    isfinite(variance) && variance > 0 ||
        throw(ArgumentError("weather coordinate $k needs positive training variance"))
    return (; centre, sd=sqrt(variance))
end

function _standardise_members(row, scale)
    weather = map(row.weather) do x
        map((value, s) -> (value - s.centre) / s.sd, x, scale)
    end
    return (; row..., weather)
end

"""
    prepare_climate_panel(is_reference, locations; rainfall=false)

Prepare retained M9 fitting locations once per fold. The predicate
`is_reference(location, date)` selects training dates for both the weather
scale and the log-effect centre. Each location has equal weight, each
reference day within it has equal weight, and each member has its daily
population share. Standardise temperature, specific humidity and optionally
log(1 + rainfall in mm) on that distribution. Keep every native model day,
including run-in and prediction days, for the renewal trajectory.

Pass only retained locations. Missing required inputs invalidate the location.
No weekly surveillance fields are used.
"""
function prepare_climate_panel(is_reference, locations; rainfall=false)
    !isempty(locations) && length(unique(l.id for l in locations)) == length(locations) ||
        throw(ArgumentError("supply distinct retained locations"))
    raw = map(locations) do location
        days = findall(date -> is_reference(location, date), location.dates)
        isempty(days) && throw(ArgumentError("no reference days for $(location.id)"))
        return (; _member_inputs(location, rainfall)..., reference_days=days)
    end
    scale = ntuple(k -> _weather_moments(raw, k), rainfall ? 3 : 2)
    return (; rows=map(row -> _standardise_members(row, scale), raw), scale)
end

function _daily_log_effect(surface, row)
    return [_member_average(x -> surface(row.id, x), row, d) for d in axes(row.weather, 2)]
end

"""
    regional_climate_effects(surface, panel)

Call once per likelihood evaluation on a prepared panel. Supply the raw
log effect as `surface(location_id, standardised_weather_tuple)`. The ID is
the region's, even when the weather belongs to a state. Evaluate the surface
once per member-day, then centre all daily series with a single training mean.
The centre retains derivatives with respect to the fitted parameters.

Use `effects[id]` as the daily contribution to log reproduction and keep
`reference` for predictions at other locations with the same fitted surface.
For example, given a bundle from `M9FittingInputs.read_m9_bundle` and a
geographic fold, prepare the preliminary 2013–2016 reference once.

```julia
using Dates, RSVSeasonality
inputs = M9FittingInputs.geographic_fold_inputs(bundle, fold)
panel = prepare_climate_panel(inputs.retained) do location, date
    Date(2013, 1, 1) <= date <= Date(2016, 12, 31)
end

# Re-evaluate at each candidate set of coefficients before looping over locations.
surface(id, x) = 0.1 * tanh(x[1] - 0.5 * x[2])
climate = regional_climate_effects(surface, panel)
daily_log_effect = climate.effects[first(inputs.retained).id]
prediction = target_climate_effect(surface, first(inputs.targets), climate.reference)
```

For a third input, set `rainfall=true` in both preparation calls. Then
`x[3]` is standardised log(1 + rainfall in mm).
"""
function regional_climate_effects(surface, panel)
    raw = map(row -> _daily_log_effect(surface, row), panel.rows)
    centre = sum(zip(panel.rows, raw)) do (row, series)
        sum(view(series, row.reference_days)) / length(row.reference_days)
    end / length(panel.rows)
    effects = Dict(row.id => series .- centre for (row, series) in zip(panel.rows, raw))
    return (; effects, reference=(; scale=panel.scale, centre))
end

"""
    target_climate_effect(surface, target, reference)

Apply a fitted surface to an outcome-free geographic target, reusing the
retained weather scale and log-effect centre. Supply the prediction rule
for any local input in `surface`. Return `missing` for unavailable weather.
"""
function target_climate_effect(surface, target::GeographicTarget, reference)
    target.weather_available || return missing
    rainfall = length(reference.scale) == 3
    # A target prepared for a two-input fit may also be passed to a rainfall fit.
    rainfall && any(m -> any(ismissing, m.precipitation_mm), target.members) && return missing
    return _apply_climate_reference(surface, target, reference)
end

# Temporal prediction uses a retained location with a longer calendar.
function _apply_climate_reference(surface, location, reference)
    row = _member_inputs(location, length(reference.scale) == 3)
    return _daily_log_effect(surface, _standardise_members(row, reference.scale)) .- reference.centre
end
