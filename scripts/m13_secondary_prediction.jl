module M13SecondaryPrediction

# Run with --project=environments/pilot-profile.
include("m10_fit.jl")
using .M9FittingInputs.M9BundleFormat: FIRST_DAY, LAST_DAY
using RSVSeasonality: _geographic_week_key, _geographic_exposed, _geographic_observed,
    _geographic_distribution, _geographic_log_mass, _paired_log_gain

export secondary_target, secondary_predictions, score_secondary_predictions, write_secondary_scores

const SECONDARY_MODELS = (:free, :varying, :monotonic)

function _secondary_window(fit_through, through)
    Date(2013, 1, 1) <= fit_through < through <= LAST_DAY ||
        throw(ArgumentError("the synthetic evaluation window must end by 2017"))
    return nothing
end

function _secondary_starts(country, fit_through, through)
    native_start = FIRST_DAY[country]
    # The first scoring week must start strictly after the fitted daily window.
    offset = fld(Dates.value(fit_through - native_start), 7) + 1
    return (native_start + Week(offset)):Week(1):(through - Day(6))
end

"""
    secondary_target(id, country, members, demography, exposures;
                     fit_through, through, weather_available=true)

Build the outcome-free daily inputs from native opening through `through`.
Key `exposures` by native week start. Its values are sentinel sites in Japan
and PCR tests in the US. Absent exposure stays on the calendar as a gap.
Only weeks wholly inside the evaluation window enter the planned calendar.
This preparation only accepts synthetic dates ending by 2017.
"""
function secondary_target(id, country, members, demography, exposures;
                          fit_through, through, weather_available=true)
    _secondary_window(fit_through, through)
    country in ("JP", "US") || throw(ArgumentError("unknown surveillance country"))
    dates = FIRST_DAY[country]:Day(1):through
    starts = _secondary_starts(country, fit_through, through)
    issubset(keys(exposures), starts) ||
        throw(ArgumentError("exposures must belong to complete native evaluation weeks"))
    weeks = [begin
        d = Dates.value(start - first(dates)) + 1
        GeographicWeek(start, start + Day(6), d:d+6, get(exposures, start, missing))
    end for start in starts]
    return GeographicTarget(id, country, dates, members, demography, weather_available, weeks)
end

function _secondary_targets(targets, fit_through, through)
    _secondary_window(fit_through, through)
    !isempty(targets) && allunique(target.id for target in targets) ||
        throw(ArgumentError("supply one target per planned location"))
    for target in targets
        target.dates == FIRST_DAY[target.country_code]:Day(1):through ||
            throw(ArgumentError("require every day from native opening to evaluation end"))
        [w.start_date for w in target.weeks] == _secondary_starts(target.country_code, fit_through, through) &&
            all(w -> w.end_date == w.start_date + Day(6), target.weeks) ||
            throw(ArgumentError("require the complete native evaluation calendar for $(target.id)"))
    end
    return targets
end

function _secondary_surface_matches(model, surface)
    model === :varying && return surface isa LocationNetwork &&
        surface.network.direction === :free && !surface.network.rainfall
    return surface isa ClimateNetwork && !surface.rainfall &&
        (model === :free ? surface.direction === :free : surface.direction in (:increasing, :decreasing))
end

function _secondary_model(targets, endpoint, model, fit_through)
    ismissing(endpoint) && return missing
    (; problem, result) = endpoint
    ismissing(result) && return missing
    (; fit, reference) = result
    result.diagnostics["converged"] && isfinite(fit.score) && isfinite(reference.centre) || return missing
    panel = problem.panel
    _secondary_surface_matches(model, first(panel).features.surface) &&
        all(row -> isnothing(row.features.change) && !hasproperty(row, :week_weights), panel) ||
        throw(ArgumentError("expected the original temperature and humidity fit for $model"))
    all(row -> last(row.days) == fit_through, panel) ||
        throw(ArgumentError("fitted daily calendar must end at fit_through"))
    indices = Dict(row.id => i for (i, row) in enumerate(panel))
    waning = fitted_waning(fit, problem.settings.waning)
    response = training_response(fit.weights, first(panel).features)
    return Dict(map(targets) do target
        i = get(indices, target.id, nothing)
        if isnothing(i) || !target.weather_available || ismissing(target.demography)
            return target.id => missing
        end
        row = panel[i]
        n = length(row.days)
        row.country_code == target.country_code && row.days == target.dates[1:n] &&
            row.demo.population == view(target.demography.population, 1:n+1) &&
            row.demo.births == view(target.demography.births, 1:n) ||
            throw(ArgumentError("fitted and forecast calendars or demography differ for $(target.id)"))
        nuisance = fit.locals[i]
        parameters = GeographicLocalParameters(nuisance[1], opening_susceptible_fraction(nuisance),
                                               exp(nuisance[3]), nuisance[4])
        surface = m10_surface(problem, result; index=i)
        # Replay the deterministic trajectory from its original opening. Every
        # day, including partial weeks and reporting gaps, advances the state.
        effect = target_climate_effect(surface, target, reference)
        fitted_effect = m10_effect(view(fit.weights, row.weights), row.features, response)
        view(effect, 1:n) == fitted_effect ||
            throw(ArgumentError("fitted and forecast climate effects differ for $(target.id)"))
        japan = training_is_japan(row)
        delay = japan ? DELAYS.japan : DELAYS.us
        dispersion = japan ? training_location_shape(fit.shape, row) : fit.concentration
        return target.id => geographic_renewal_predictions(target, parameters, effect, MODEL, delay,
            dispersion; waning, importation_fraction=IMPORTATION_FRACTION)
    end)
end

"""
    secondary_predictions(targets, endpoints; fit_through, through)

Continue three qualified regional fits. Each field of `endpoints` (`free`,
`varying`, `monotonic`) is `missing` or `(; problem, result)` from the
regional fitter. Supply the monotonic direction already selected on the
training data. Prediction retains each fitted local input, opening state,
reporting scale, dispersion, immunity, and weather standardisation and
centring. The target includes future exposures and has no surveillance counts.
"""
function secondary_predictions(targets, endpoints; fit_through, through)
    _secondary_targets(targets, fit_through, through)
    return NamedTuple{SECONDARY_MODELS}(map(SECONDARY_MODELS) do model
        _secondary_model(targets, getproperty(endpoints, model), model, fit_through)
    end)
end

function _secondary_country(country, rows)
    weeks = filter(row -> row.country == country, rows)
    paired = filter(row -> row.paired, weeks)
    planned_weeks = length(weeks)
    exposed_weeks = count(row -> row.exposed, weeks)
    observed_weeks = count(row -> row.observed, weeks)
    paired_weeks = length(paired)
    missing_exposure = planned_weeks - exposed_weeks
    missing_observation = exposed_weeks - observed_weeks
    missing_prediction = observed_weeks - paired_weeks
    function missing_arm(model)
        return count(row -> row.observed && !getproperty(row.available, model), weeks)
    end
    function total(model)
        return isempty(paired) ? missing : sum(row -> getproperty(row.masses, model), paired)
    end
    free, varying, monotonic = map(total, SECONDARY_MODELS)
    free_gain = isempty(paired) ? missing : _paired_log_gain(free, monotonic)
    varying_gain = isempty(paired) ? missing : _paired_log_gain(varying, monotonic)
    return (; country, planned_weeks, exposed_weeks, observed_weeks, paired_weeks,
            missing_exposure, missing_observation, missing_prediction,
            missing_free=missing_arm(:free), missing_varying=missing_arm(:varying),
            missing_monotonic=missing_arm(:monotonic),
            undefined_free_gain=count(row -> row.paired && ismissing(row.free_gain), weeks),
            undefined_varying_gain=count(row -> row.paired && ismissing(row.varying_gain), weeks),
            free, varying, monotonic, free_gain, varying_gain)
end

"""
    score_secondary_predictions(targets, observations, predictions; fit_through, through)

Score all three models on the intersection of complete native weeks with a
report and predictions from all three fits. Key `observations` by location ID
and then `(location_id, start_date, end_date)`, using `missing` for unavailable
reports. Country totals use exactly the same weeks in every arm. Keep weekly
coverage for planned weeks, including absent exposure, reports or predictions.
An impossible observed count retains log mass `-Inf`. A difference between
two such masses is undefined.
"""
function score_secondary_predictions(targets, observations, predictions; fit_through, through)
    _secondary_targets(targets, fit_through, through)
    ids = Set(target.id for target in targets)
    Set(keys(observations)) == ids ||
        throw(ArgumentError("supply surveillance for each planned location"))
    for arm in predictions
        ismissing(arm) || issubset(keys(arm), ids) ||
            throw(ArgumentError("predictions contain an unplanned location"))
    end
    by_location = map(targets) do target
        country = target.country_code
        outcomes = observations[target.id]
        keys_in_order = [_geographic_week_key(target, week) for week in target.weeks]
        expected = Set(keys_in_order)
        Set(keys(outcomes)) == expected ||
            throw(ArgumentError("observations must match the planned native weeks for $(target.id)"))
        local_predictions = map(SECONDARY_MODELS) do model
            arm = getproperty(predictions, model)
            site = ismissing(arm) ? missing : get(arm, target.id, missing)
            ismissing(site) || issubset(keys(site), expected) ||
                throw(ArgumentError("predictions contain weeks outside the native calendar for $(target.id)"))
            return site
        end
        return map(keys_in_order, target.weeks) do key, week
            outcome = outcomes[key]
            exposed = _geographic_exposed(week)
            observed = _geographic_observed(outcome, week, country)
            distributions = map(local_predictions) do arm
                _geographic_distribution(arm, key, week, country)
            end
            available = NamedTuple{SECONDARY_MODELS}(map(!ismissing, distributions))
            paired = observed && all(available)
            masses = NamedTuple{SECONDARY_MODELS}(map(distributions) do distribution
                paired ? _geographic_log_mass(outcome, distribution) : missing
            end)
            free_gain = paired ? _paired_log_gain(masses.free, masses.monotonic) : missing
            varying_gain = paired ? _paired_log_gain(masses.varying, masses.monotonic) : missing
            return (; country, key, week.denominator, exposed, observed, paired, available, masses, free_gain, varying_gain)
        end
    end
    rows = collect(Iterators.flatten(by_location))
    countries = (; JP=_secondary_country("JP", rows), US=_secondary_country("US", rows))
    return (; rows, countries)
end

_secondary_csv(io, values...) = println(io, join((coalesce(value, "") for value in values), ','))

"""Write paired weekly scores and country totals, leaving score fields blank when unavailable."""
function write_secondary_scores(directory, scores)
    mkpath(directory)
    open(joinpath(directory, "secondary-weekly.csv"), "w") do io
        println(io, "country,location_id,week_start,week_end,denominator,exposed,observed,paired,",
                "free_available,varying_available,monotonic_available,",
                "free_log_mass,varying_log_mass,monotonic_log_mass,free_gain,varying_gain")
        for row in scores.rows
            _secondary_csv(io, row.country, row.key..., row.denominator, row.exposed, row.observed,
                           row.paired, values(row.available)..., values(row.masses)...,
                           row.free_gain, row.varying_gain)
        end
    end
    open(joinpath(directory, "secondary-country.csv"), "w") do io
        println(io, join(keys(scores.countries.JP), ','))
        for row in scores.countries
            _secondary_csv(io, values(row)...)
        end
    end
    return directory
end

end
