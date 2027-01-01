# Outer validation groups use prefecture codes and HHS membership geography.
_japan_location_ids(codes) = Tuple("JP-" * lpad(code, 2, '0') for code in codes)
_hhs_location_ids(regions) = Tuple("hhs" * string(region) for region in regions)
_japan_fold(id, codes) = (; id, country_code="JP", targets=_japan_location_ids(codes))
_us_fold(id, regions) = (; id, country_code="US", targets=_hhs_location_ids(regions))

"""
    geographic_folds()

A partition of the M9 locations into groups to leave out of fitting. The US
pairs share a state boundary in the contiguous US. The groups are fixed
independently of weather and reported cases.
"""
geographic_folds() = (
    _japan_fold(:hokkaido, 1:1), _japan_fold(:tohoku, 2:7),
    _japan_fold(:kanto, 8:14), _japan_fold(:chubu, 15:23),
    _japan_fold(:kinki, 24:30), _japan_fold(:chugoku, 31:35),
    _japan_fold(:shikoku, 36:39), _japan_fold(:kyushu, 40:46),
    _japan_fold(:okinawa, 47:47),
    _us_fold(:hhs_1_2, (1, 2)), _us_fold(:hhs_3_4, (3, 4)),
    _us_fold(:hhs_5_7, (5, 7)), _us_fold(:hhs_6_8, (6, 8)),
    _us_fold(:hhs_9_10, (9, 10)),
)

"""
    geographic_sensitivity_omissions()

Omissions for sensitivity of the estimated climate effect. These may overlap.
"""
geographic_sensitivity_omissions() = (
    _japan_fold(:hokkaido, 1:1), _japan_fold(:honshu, 2:35),
    _japan_fold(:shikoku, 36:39), _japan_fold(:kyushu, 40:46),
    _japan_fold(:okinawa, 47:47), _japan_fold(:kyushu_okinawa, 40:47),
    (_us_fold(Symbol("hhs_", r), r:r) for r in 1:10)...,
)

"""
    GeographicWeek(start_date, end_date, days, denominator)

Native weekly dates, model-day indices and reported sentinel sites or tests.
"""
struct GeographicWeek{D}
    start_date::D
    end_date::D
    days::UnitRange{Int}
    denominator::Union{Missing, Int}

    function GeographicWeek(start_date::D, end_date::D, days::UnitRange{Int},
                            denominator::Union{Missing, Integer}) where {D}
        length(days) == 7 || throw(ArgumentError("a native week must cover seven model days"))
        return new{D}(start_date, end_date, days, _count(denominator))
    end
end

"""
    GeographicTarget(id, country_code, dates, members, demography, weather_available, weeks)

Prediction data with dates, weather and member populations, renewal demography,
and a vector of `GeographicWeek` values for complete native weeks in the
comparison period. The model never receives target counts, surveillance
coverage status, or source outlier flags.
"""
struct GeographicTarget{D, M, G<:Union{Missing, Demography}, W<:GeographicWeek}
    id::String
    country_code::String
    dates::D
    members::M
    demography::G
    weather_available::Bool
    weeks::Vector{W}

    function GeographicTarget(id::String, country_code::String, dates::D, members::M,
                              demography::G, weather_available::Bool,
                              weeks::Vector{W}) where {D, M, G<:Union{Missing, Demography}, W<:GeographicWeek}
        country_code in ("JP", "US") || throw(ArgumentError("unknown observation stream"))
        (ismissing(demography) || length(dates) == model_days(demography)) ||
            throw(ArgumentError("model dates and demography lengths differ"))
        for week in weeks
            checkbounds(Bool, dates, week.days) && dates[first(week.days)] == week.start_date &&
                dates[last(week.days)] == week.end_date ||
                throw(ArgumentError("weekly dates differ from model-day indices"))
        end
        return new{D, M, G, W}(id, country_code, dates, members, demography, weather_available, weeks)
    end
end

"""
    GeographicLocalParameters(log_baseline, susceptible_fraction,
                              prehistory_daily_fraction, log_reporting_scale;
                              log_baseline_change=0)

Local parameters in the predictor's units. The reporting scale multiplies
absolute delayed infections. The prehistory is a constant rate per resident
per day. A baseline change is a log multiplier from the prescribed change
date onward.
"""
struct GeographicLocalParameters{T<:Real}
    log_baseline::T
    susceptible_fraction::T
    prehistory_daily_fraction::T
    log_reporting_scale::T
    log_baseline_change::T

    function GeographicLocalParameters(log_baseline::Real, susceptible_fraction::Real,
                                       prehistory_daily_fraction::Real, log_reporting_scale::Real;
                                       log_baseline_change::Real=zero(log_baseline))
        values = (log_baseline, susceptible_fraction, prehistory_daily_fraction, log_reporting_scale,
                  log_baseline_change)
        all(x -> !(x isa Bool) && isfinite(x), values) ||
            throw(ArgumentError("local parameter values must be finite numbers"))
        0 <= susceptible_fraction <= 1 || throw(ArgumentError("susceptible fraction must be in [0, 1]"))
        0 <= prehistory_daily_fraction <= 1 ||
            throw(ArgumentError("prehistory rate per resident must be in [0, 1]"))
        promoted = promote(values...)
        return new{typeof(first(promoted))}(promoted...)
    end
end

_geographic_week_key(target, week) = (target.id, week.start_date, week.end_date)
_geographic_exposed(week) = !ismissing(week.denominator) && week.denominator > 0

# A fitting-input adapter can extend this method for its retained locations.
# The offset converts a raw log reporting scale to comparable country units.
_geographic_reporting_offset(location) = missing

_geographic_reporting_offset(target::GeographicTarget) =
    ismissing(target.demography) ? missing :
    _geographic_reporting_offset(target.country_code, first(target.demography.population), target.weeks)

function _geographic_reporting_offset(country, opening_population, weeks)
    (ismissing(opening_population) || !isfinite(opening_population) || opening_population <= 0) &&
        return missing
    log_population = log(opening_population)
    country == "JP" && return log_population

    tests = sort!(Int[week.denominator for week in weeks if _geographic_exposed(week)])
    isempty(tests) && return missing
    lower = (length(tests) + 1) ÷ 2
    upper = length(tests) ÷ 2 + 1
    median_tests = tests[lower] / 2 + tests[upper] / 2
    return log_population - log(median_tests)
end

"""
    predict_geographic_fold(fit, predict, fold, retained, targets)

Call `fit(retained)` for one model. The callback receives only training
locations and chooses all settings, including smoothing, from those data.
It returns `(shared=..., locals=...)` with one `GeographicLocalParameters`
entry keyed by each retained location ID, or `missing` if the fit is unusable.
`predict(shared, target, parameters,
local_context)` receives a `GeographicTarget` (see the M9 adapter), the
same-country average of retained local parameters with a reporting scale
converted to the target's units, and a zero context for the new location.
Reporting sensitivity is averaged on the log scale after multiplying the
raw scale by native opening population in both countries and dividing by
median positive weekly PCR exposure in the US. The inverse conversion uses
the target's own exposure metadata. A missing required scale for a donor
leaves the fold unavailable. A missing target scale affects only that target.
The returned parameters and weekly predictions are each keyed by target ID,
with `missing` for unavailable entries. Keep the fit and donor IDs with them.
"""
function predict_geographic_fold(fit, predict, fold, retained, targets)
    all(target -> target isa GeographicTarget, targets) ||
        throw(ArgumentError("prediction requires outcome-free geographic targets"))
    retained_ids = [location.id for location in retained]
    target_ids = [target.id for target in targets]
    held = Set(fold.targets)
    length(held) == length(targets) && Set(target_ids) == held &&
        all(target -> target.country_code == fold.country_code, targets) ||
        throw(ArgumentError("prediction targets must match the geographic fold"))
    length(unique(retained_ids)) == length(retained) &&
        all(id -> id ∉ held, retained_ids) ||
        throw(ArgumentError("retained locations must be unique and outside the fold"))
    donor_locations = [location for location in retained if location.country_code == fold.country_code]
    donor_ids = [location.id for location in donor_locations]
    fitted = isempty(donor_ids) ? missing : fit(retained)
    if ismissing(fitted)
        return (; fit=missing, donor_ids, parameters=Dict(id => missing for id in target_ids),
                predictions=Dict(id => missing for id in target_ids))
    end

    Set(keys(fitted.locals)) == Set(retained_ids) &&
        all(parameter -> parameter isa GeographicLocalParameters, values(fitted.locals)) ||
        throw(ArgumentError("local parameters must come from the retained locations"))
    donors = [fitted.locals[id] for id in donor_ids]
    offsets = _geographic_reporting_offset.(donor_locations)
    log_sensitivity = sum(donor.log_reporting_scale + offset for (donor, offset) in zip(donors, offsets)) /
                      length(donors)
    average(field) = sum(getproperty(donor, field) for donor in donors) / length(donors)
    # For a common recovery delay, the opening population constraint is
    # linear in these fractions, so averaging feasible opening states preserves it.
    baseline = average(:log_baseline)
    susceptible = average(:susceptible_fraction)
    prehistory = average(:prehistory_daily_fraction)
    baseline_change = average(:log_baseline_change)
    parameters = Dict(map(targets) do target
        log_reporting = log_sensitivity - _geographic_reporting_offset(target)
        local_parameters = ismissing(log_reporting) ? missing :
            GeographicLocalParameters(baseline, susceptible, prehistory, log_reporting;
                                      log_baseline_change=baseline_change)
        return target.id => local_parameters
    end)
    predictions = Dict(map(targets) do target
        local_parameters = parameters[target.id]
        prediction = target.weather_available && !ismissing(local_parameters) ?
            predict(fitted.shared, target, local_parameters, zero(local_parameters.log_baseline)) : missing
        return target.id => prediction
    end)
    return (; fit=fitted, donor_ids, parameters, predictions)
end

"""
    geographic_renewal_predictions(target, parameters, climate_effect, model,
                                   delay, dispersion; waning=0,
                                   importation_fraction=0, change_day=nothing)

Predict weekly distributions conditional on a retained fit. `climate_effect`
contains the daily centred log effects evaluated with its retained reference
and smoothing setting. Add the transferred log baseline, and optionally the
baseline change starting on model day `change_day`. Convert opening fractions
and daily importation per resident to counts using the target's opening
population, as in the fitted renewal model. Predict Japan reports with a
sentinel-site offset and NB2 shape, and US PCR positivity with
the observed test denominator and beta-binomial concentration. Keys are
`(location_id, start_date, end_date)` and each value carries the denominator
used. A target without required daily inputs or with infeasible demographic
exits under the transferred parameters returns `missing`.
"""
function geographic_renewal_predictions(target::GeographicTarget, parameters::GeographicLocalParameters,
                                        climate_effect, model::RenewalModel, delay::DiscreteDelay,
                                        dispersion::Real; waning=0, importation_fraction=0,
                                        change_day=nothing)
    (!target.weather_available || ismissing(target.demography) || ismissing(climate_effect)) &&
        return missing
    demography = target.demography
    n = demography.population[1]
    prehistory_days = max(max_lag(model.generation), max_lag(model.recovery), max_lag(delay))
    initial = InitialState(n * parameters.susceptible_fraction,
                           fill(n * parameters.prehistory_daily_fraction, prehistory_days))
    log_reproduction = parameters.log_baseline .+ climate_effect
    if change_day !== nothing
        1 <= change_day <= model_days(demography) || throw(ArgumentError("invalid baseline change day"))
        log_reproduction[change_day:end] .+= parameters.log_baseline_change
    elseif !iszero(parameters.log_baseline_change)
        throw(ArgumentError("a baseline change needs a prescribed model day"))
    end
    trajectory = simulate_renewal(model, log_reproduction, demography, initial; waning,
                                  importation=importation_fraction * n, reject_excess_exits=true)
    isnothing(trajectory) && return missing
    scale = exp(parameters.log_reporting_scale)
    _check_observation_scale(scale)
    weeks = filter(_geographic_exposed, target.weeks)
    totals = expected_weekly_reports(trajectory, delay, [week.days for week in weeks];
                                     ascertainment=scale)

    return Dict(_geographic_week_key(target, week) => (; week.denominator,
        distribution=target.country_code == "JP" ? NB2(total * week.denominator, dispersion) :
            BetaBinomialPositivity(conditional_test_positivity(total, week.denominator), dispersion))
        for (week, total) in zip(weeks, totals))
end

function _geographic_distribution(predictions, key, week, country)
    ismissing(predictions) && return missing
    prediction = get(predictions, key, missing)
    ismissing(prediction) && return missing
    (_geographic_exposed(week) && isequal(prediction.denominator, week.denominator)) ||
        throw(ArgumentError("prediction denominator differs from target exposure for $key"))
    if country == "JP"
        prediction.distribution isa NB2 || throw(ArgumentError("expected Japan NB2 prediction"))
    else
        prediction.distribution isa BetaBinomialPositivity ||
            throw(ArgumentError("expected US beta-binomial prediction"))
    end
    return prediction.distribution
end

function _geographic_observed(observation, week, country)
    ismissing(observation) && return false
    fits_week = if country == "JP"
        observation isa JapanObservation && !ismissing(observation.cases) &&
            isequal(observation.sites.network_sites, week.denominator)
    else
        observation isa USObservation && observation.method == PCR &&
            !ismissing(observation.positives) &&
            isequal(observation.denominator.tests, week.denominator)
    end
    (_geographic_exposed(week) && fits_week) ||
        throw(ArgumentError("observation must match the exposed week and stream"))
    return true
end

function _geographic_log_mass(observation, distribution)
    (ismissing(observation) || ismissing(distribution)) && return missing
    score = observation_loglikelihood(observation, distribution)
    (isfinite(score) || score == -Inf) || throw(ArgumentError("invalid weekly log predictive mass"))
    return score
end

_paired_log_gain(first, second) =
    (first == -Inf && second == -Inf) ? missing : first - second

"""
    score_geographic_predictions(target, observations, unconstrained, monotonic)

Compare log predictive masses, conditional on the two retained fits, on
matching native weeks in one location. Supply a keyed observation for every
expected week, with `missing` for unavailable observations, and keyed
predictions from each model. Missing predictions reduce coverage and leave
the paired contribution unavailable. Log mass `-Inf` is an impossible
observed count and remains a score. If both arms give zero mass, their
difference is undefined. A summary may cover only a subset of eligible weeks.
The `complete_comparison` flag requires paired predictions on all observed
weeks and a defined aggregate gain. The separate exposure and observation
counts show surveillance coverage. Scores stay on each country's scale.
"""
function score_geographic_predictions(target::GeographicTarget, observations, unconstrained, monotonic)
    keys_in_order = [_geographic_week_key(target, week) for week in target.weeks]
    expected = Set(keys_in_order)
    length(expected) == length(target.weeks) && Set(keys(observations)) == expected ||
        throw(ArgumentError("observations must match the expected native weeks exactly"))
    for predictions in (unconstrained, monotonic)
        (ismissing(predictions) || issubset(keys(predictions), expected)) ||
            throw(ArgumentError("predictions contain weeks outside the target calendar"))
    end
    rows = map(keys_in_order, target.weeks) do key, week
        observation = observations[key]
        exposed = _geographic_exposed(week)
        observed = _geographic_observed(observation, week, target.country_code)
        free = _geographic_distribution(unconstrained, key, week, target.country_code)
        mono = _geographic_distribution(monotonic, key, week, target.country_code)
        free_mass = _geographic_log_mass(observation, free)
        mono_mass = _geographic_log_mass(observation, mono)
        paired = !ismissing(free_mass) && !ismissing(mono_mass)
        gain = paired ? _paired_log_gain(free_mass, mono_mass) : missing
        return (; key, week.denominator, exposed, observed, paired,
                free_mass, mono_mass, gain)
    end
    paired = filter(row -> row.paired, rows)
    count_observed = count(row -> row.observed, rows)
    free_total = isempty(paired) ? missing : sum(row -> row.free_mass, paired)
    mono_total = isempty(paired) ? missing : sum(row -> row.mono_mass, paired)
    gain = isempty(paired) ? missing : _paired_log_gain(free_total, mono_total)
    return (; target.id, target.country_code, rows, expected_weeks=length(expected),
            exposed_weeks=count(row -> row.exposed, rows), observed_weeks=count_observed,
            paired_weeks=length(paired),
            missing_unconstrained=count(row -> row.observed && ismissing(row.free_mass), rows),
            missing_monotonic=count(row -> row.observed && ismissing(row.mono_mass), rows),
            undefined_gain_weeks=count(row -> row.paired && ismissing(row.gain), rows),
            complete_comparison=count_observed > 0 && length(paired) == count_observed && !ismissing(gain),
            unconstrained_log_mass=free_total, monotonic_log_mass=mono_total, gain)
end
