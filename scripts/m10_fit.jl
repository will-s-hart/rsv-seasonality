# Run with --project=environments/pilot-profile. Callers pass retained
# locations only. The weather reference follows the same date cut as the fit.
include("pilot_training_fit.jl")
include("read_m9_bundle.jl")
using .M9FittingInputs

# Give the regional weather reader only the model days, so unavailable future
# weather cannot affect eligibility, standardisation or the training mean.
function m10_weather_window(location, dates)
    days = eachindex(dates)
    members = map(location.members) do m
        (; m.id, temperature_c=view(m.temperature_c, days),
           specific_humidity_g_kg=view(m.specific_humidity_g_kg, days),
           precipitation_mm=view(m.precipitation_mm, days),
           population_share=view(m.population_share, days))
    end
    return (; location.id, dates, members)
end

# Keep the native opening days for propagation. Use all complete weeks in the
# window, including the week across the former training/tuning boundary.
function m10_row(location, through)
    start = Date(2013, 1, 1)
    start <= through <= Date(2017, 12, 31) || throw(ArgumentError("invalid fitting window"))
    n = findfirst(day -> day == through, location.dates)
    isnothing(n) && throw(ArgumentError("end date absent from location"))
    days = location.dates[1:n]
    pop, births = location.population[1:n+1], location.births[1:n]
    (any(ismissing, pop) || any(ismissing, births)) && throw(ArgumentError("incomplete demography"))
    demo = Demography(collect(skipmissing(pop)), collect(skipmissing(births)))
    weeks = UnitRange{Int}[]
    observations = location.country_code == "JP" ? JapanObservation[] : USObservation[]
    for week in location.weeks
        start <= week.start_date <= week.end_date <= through || continue
        obs = weekly_observation(location, week)
        ismissing(obs) && continue
        push!(weeks, week.days)
        push!(observations, obs)
    end
    isempty(weeks) && throw(ArgumentError("no usable weeks for $(location.id)"))
    # The fitted NB2 shape uses the full likelihood directly. The beta-binomial
    # mass also needs the data-only log binomial coefficient.
    constants = [obs isa JapanObservation ? 0.0 :
        observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
        for obs in observations]
    return (; location.id, location.country_code, days, demo, weeks, observations, constants)
end

function m10_inputs(locations; through=Date(2017, 12, 31), japan_through=through, rainfall=false)
    japan_through <= through || throw(ArgumentError("Japan cut-off exceeds fitting window"))
    rows = [m10_row(site, site.country_code == "JP" ? japan_through : through) for site in locations]
    windows = [m10_weather_window(site, row.days) for (site, row) in zip(locations, rows)]
    weather = prepare_climate_panel((_, date) -> date >= Date(2013, 1, 1), windows; rainfall)
    panel = [(; row..., climate, weather.scale) for (row, climate) in zip(rows, weather.rows)]
    return (; panel, reference=weather.scale)
end

struct RegionalWeather{P,F,S}
    panel::P
    index::Int
    surface::F
    smoothing::S
    shared::Int
    change::Union{Nothing,Int}
end

# The Japanese surveillance calendar uses Monday starts and the year of the
# Thursday. The Monday after week 26 begins the new baseline.
function m10_change_day(row)
    training_is_japan(row) || return nothing
    shikoku = only(f.targets for f in geographic_folds() if f.id === :shikoku)
    y = row.id in shikoku ? 2017 : 2016
    start = firstdayofweek(Date(y, 1, 4)) + Week(26)
    index = findfirst(d -> d == start, row.days)
    isnothing(index) && return nothing
    any(w -> last(w) >= index, row.weeks) || return nothing
    return index
end

function m10_panel(rows, surface, nweights=climate_parameters(surface); smoothing=0, change=false)
    isfinite(smoothing) && smoothing >= 0 || throw(ArgumentError("invalid smoothing strength"))
    climate = (; rows=[row.climate for row in rows], first(rows).scale)
    varying = surface isa LocationNetwork
    last_index = nweights + varying * length(rows)
    return map(enumerate(rows)) do (i, row)
        step = change ? m10_change_day(row) : nothing
        indices = collect(1:nweights)
        varying && push!(indices, nweights+i)
        if !isnothing(step)
            last_index += 1
            push!(indices, last_index)
        end
        features = RegionalWeather(climate, i, surface, smoothing, nweights, step)
        (; row..., features, weights=indices)
    end
end

function training_response(weights, features::RegionalWeather)
    shared = view(weights, 1:features.shared)
    if features.surface isa LocationNetwork
        # Use the zero-input surface so a local perturbation cannot change
        # another location's likelihood through the common reference.
        centre = RSVSeasonality._climate_average(x -> features.surface(shared, x), features.panel.rows)
        return (; centre)
    end
    climate = regional_climate_effects(features.panel) do _, x
        features.surface(shared, x)
    end
    return (; climate.effects, climate.reference.centre)
end

function m10_effect(weights, features::RegionalWeather, response)
    row = features.panel.rows[features.index]
    if features.surface isa LocationNetwork
        n = features.shared
        surface = location_surface(features.surface, view(weights, 1:n), weights[n+1])
        return RSVSeasonality._daily_log_effect((_, x) -> surface(x), row) .- response.centre
    end
    return response.effects[row.id]
end

function prepared_features(weights, features::RegionalWeather, response::NamedTuple)
    effect = m10_effect(weights, features, response)
    if !isnothing(features.change)
        effect = copy(effect)  # Keep the shared climate series separate from the baseline.
        effect[features.change:end] .+= last(weights)
    end
    return ([1], reshape(effect, 1, :))
end

model_features(weights, features::RegionalWeather) =
    prepared_features(weights, features, training_response(weights, features))

# The prepared daily log effect includes any baseline step. Reserve half the
# exponent range for products with infection pressure and their derivatives.
# Extreme negative trials can also give zero weekly means and invalid scores.
function valid_training_trial(::RegionalWeather, features, nuisance)
    log_reproduction = first(nuisance) + first(features)
    limit = log(floatmax(typeof(float(log_reproduction)))) / 2
    return all(effect -> abs(first(nuisance) + effect) < limit, features)
end

feature_penalty_required(f::RegionalWeather) = !iszero(f.smoothing)

function fit_penalty(w, f::RegionalWeather, l2, deviation_l2)
    net = f.surface
    w = view(w, 1:f.shared)
    # Penalise actual coefficients on the same scale in both parameterisations.
    ridge = if net isa ClimateNetwork && net.direction !== :free
        h = net.units
        sum(i -> (i <= 2h || 3h < i <= 4h) ? w[i]^4 : w[i]^2, eachindex(w))
    else
        sum(abs2, w)
    end
    roughness = iszero(f.smoothing) ? zero(ridge) : climate_roughness(net, w, f.panel.rows)
    return l2 * ridge + f.smoothing * roughness
end

# Split the penalty across sites so differentiating a local input only visits
# its own training weather, even when there are many locations.
const LocalWeather = RegionalWeather{P,LocationNetwork,S} where {P,S}

function site_penalty(w, f::LocalWeather, i, ridge, shrinkage)
    shared = view(w, 1:length(w)-1)
    n = length(f.panel.rows)
    result = ridge * sum(abs2, shared) / n + shrinkage * last(w)^2
    iszero(f.smoothing) && return result
    roughness = RSVSeasonality._climate_average((f.panel.rows[i],)) do x
        p = climate_value_slope(f.surface, shared, x, last(w))
        p.dt^2 + p.dq^2 + p.dr^2
    end
    return result + f.smoothing * roughness / n
end

function fit_penalty(w, f::LocalWeather, ridge, shrinkage)
    n = climate_parameters(f.surface)
    return sum(site_penalty(view(w, vcat(1:n, n+i)), f, i, ridge, shrinkage)
               for i in eachindex(f.panel.rows))
end

function add_fit_penalty!(storage, w, f::LocalWeather, ridge, shrinkage)
    n = climate_parameters(f.surface)
    for i in eachindex(f.panel.rows)
        indices = vcat(1:n, n+i)
        penalty(x) = site_penalty(x, f, i, ridge, shrinkage)
        storage[indices] .+= ForwardDiff.gradient(penalty, w[indices])
    end
end

function m10_problem(rows, net; smoothing=net isa ClimateFormula ? 0.0 : 1.0,
                     ridge=net isa ClimateFormula ? 0.0 : 0.1, shrinkage=0.5, change=false,
                     immunity_days=nothing)
    net isa ClimateFormula && !iszero(smoothing) &&
        throw(ArgumentError("slope penalty is for networks only"))
    if net isa LocationNetwork
        net.network.direction === :free || throw(ArgumentError("use a free network for location inputs"))
        isfinite(shrinkage) && shrinkage > 0 || throw(ArgumentError("expected positive shrinkage"))
    end
    isfinite(ridge) && ridge >= 0 || throw(ArgumentError("invalid ridge strength"))
    panel = m10_panel(rows, net; smoothing, change)
    return m10_renewal_problem(panel; ridge, shrinkage=net isa LocationNetwork ? shrinkage : 0,
                               immunity_days)
end

const M10_REPRODUCTION_NUMBER_FLOOR = 0.5

function m10_renewal_problem(panel; ridge=0, shrinkage=0, immunity_days=nothing)
    estimate_immunity = isnothing(immunity_days)
    days = something(immunity_days, IMMUNITY_PRIOR_MEDIAN_DAYS)
    days isa Real && !(days isa Bool) && isfinite(days) && days > 0 ||
        throw(ArgumentError("immunity_days must be finite and positive"))
    waning = -expm1(-inv(days))
    waning < 1 || throw(ArgumentError("immunity_days rounds daily waning to one"))
    return location_objective(panel, any(training_is_japan, panel), any(!training_is_japan, panel);
                              reproduction_number_floor=M10_REPRODUCTION_NUMBER_FLOOR,
                              waning, estimate_immunity, l2_penalty=ridge,
                              deviation_l2_penalty=shrinkage)
end

function m10_initial_points(f; starts=8, seed=SEED)
    starts > 0 || throw(ArgumentError("at least one start is required"))
    initial = training_starts(f.panel, f.nweights, f.offset, any(!training_is_japan, f.panel);
        starts, seed, reproduction_number_floor=M10_REPRODUCTION_NUMBER_FLOOR, waning=f.settings.waning)
    if f.estimate_immunity
        foreach(z -> push!(z, log(IMMUNITY_PRIOR_MEDIAN_DAYS)), initial)
    end
    return initial
end

# Starts must be nonzero, including the squared weights in constrained fits.
function m10_starts(f; starts=8, seed=SEED)
    rng = Xoshiro(seed)
    initial = m10_initial_points(f; starts, seed)
    net = first(f.panel).features.surface
    for z in initial
        w = view(z, 1:f.nweights)
        w .= 0.2 .* randn(rng, length(w))
        w[climate_parameters(net)+1:end] .= 0
        if net isa ClimateNetwork && net.direction !== :free
            h = net.units
            for j in (1:2h, 3h+1:4h)
                w[j] .= sqrt.(abs.(w[j]))
            end
        end
    end
    return initial
end

include("m10_polish.jl")
include("m13_climate_bounds.jl")

function m10_optimize(f, initial; iterations=500, newton=length(f.panel) <= 4,
                      search_starts=optimize_starts)
    # Avoid a dense whole-panel Hessian in large fits. Use the same final gradient criterion.
    fit, runs = fit_model(f, f.decode, initial; iterations, newton, search_starts)
    fit.gradient_maximum > TRAINING_GRADIENT_TOLERANCE && (fit = polish_locations(f, fit))
    waning = fitted_waning(fit, f.settings.waning)
    immunity_days = f.estimate_immunity ? exp(fit.log_immunity_days) : -inv(log1p(-waning))
    diagnostics = training_fit_diagnostics(f.panel, fit, training_local_lower_bounds(M10_REPRODUCTION_NUMBER_FLOOR);
        waning, japan_shape_fitted=f.offset)
    if first(f.panel).features isa RegionalWeather
        check_climate_bounds!(diagnostics, f, fit)
    end
    diagnostics["immunity_estimated"] = f.estimate_immunity
    diagnostics["immunity_days"] = immunity_days
    diagnostics["daily_waning"] = waning
    if f.estimate_immunity
        diagnostics["immunity_prior_median_days"] = IMMUNITY_PRIOR_MEDIAN_DAYS
        diagnostics["immunity_prior_log_sd"] = IMMUNITY_PRIOR_LOG_SD
    end
    return (; fit, runs, diagnostics, waning, immunity_days)
end

function m10_fit(f; starts=8, seed=SEED, iterations=500, initial=m10_starts(f; starts, seed),
                 newton=length(f.panel) <= 4, search_starts=optimize_starts)
    (; fit, runs, diagnostics, immunity_days, waning) =
        m10_optimize(f, initial; iterations, newton, search_starts)
    response = training_response(fit.weights, first(f.panel).features)
    predictions = map(eachindex(f.panel)) do i
        row = f.panel[i]
        means, _ = fit_expected_reports(row, fit.weights, fit.locals[i], f.offset;
                                        response, waning)
        expected = [obs isa JapanObservation ? mu :
                    obs.denominator.tests * conditional_test_positivity(mu, obs.denominator.tests)
                    for (mu, obs) in zip(means, row.observations)]
        (; row.id, expected, effect=m10_effect(view(fit.weights, row.weights), row.features, response))
    end
    ll = sum(training_scores(f.panel, fit, f.offset, waning))
    reference = (; first(f.panel).scale, response.centre)
    return (; fit, runs, diagnostics, predictions, reference, loglikelihood=ll,
            immunity_days, waning)
end

function compare_networks(rows; units=4, rainfall=false, smoothing=1.0, ridge=0.1, change=false,
                          immunity_days=nothing, kwargs...)
    function estimate(direction)
        net = ClimateNetwork(units; direction, rainfall)
        m10_fit(m10_problem(rows, net; smoothing, ridge, change, immunity_days); kwargs...)
    end
    free, increasing, decreasing = map(estimate, (:free, :increasing, :decreasing))
    # Do not claim a direction if either constrained search is unresolved.
    selected = if increasing.diagnostics["converged"] && decreasing.diagnostics["converged"]
        increasing.fit.score >= decreasing.fit.score ? :increasing : :decreasing
    else
        missing
    end
    return (; free, increasing, decreasing, selected)
end

include("m10_smoothing.jl")
