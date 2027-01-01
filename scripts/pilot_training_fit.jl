#!/usr/bin/env julia
# Run with --project=environments/pilot-profile on complete training weeks.
include("pilot_training_profile.jl")
include("pilot_run_config.jl")

const NEURAL_VARIANTS = ("shared_neural", "country_mixed_neural")
const HARMONIC_VARIANTS = ("no_climate", "shared_harmonics", "annual_harmonics")
const TRAINING_VARIANTS = (HARMONIC_VARIANTS..., "constant", "linear", "fixed_mixed", NEURAL_VARIANTS...)
const JAPAN_LAWS = ("nb2_offset", "nb2_legacy")
const PCR_LAWS = ("beta_binomial", "binomial")
const JAPAN_SHAPE_BOUNDS = (0.05, 1e6)
const SEASONAL_ORIGIN = Date(2013, 1, 1)
const SEASONAL_PERIOD_DAYS = 365.25
const TRAINING_GRADIENT_TOLERANCE = 1e-4
const BOUND_POSITION_TOLERANCE = 0.001
const LOCAL_BOUND_PARAMETERS = ("log_reproduction_number", "opening_fraction",
                                "log_prehistory_rate", "log_reporting_scale")

function training_local_lower_bounds(floor)
    floor isa Real && !(floor isa Bool) && isfinite(floor) && floor > 0 && log(floor) < first(LOCAL_UPPER) ||
        throw(ArgumentError("reproduction_number_floor must be finite, positive and below 6"))
    return [log(floor), LOCAL_LOWER[2:end]...]
end

struct SharedNeuralWeather{Weather,Reference}
    weather::Weather
    reference::Reference
end

struct CountryMixedNeuralWeather{Weather,Reference}
    shared::SharedNeuralWeather{Weather,Reference}
    country_sign::Int
end

model_features(weights, features) = (weights, features)

# All rows made by training_fit_panel share the same training reference.
# The country model has two different readouts, each with its own mean.
training_response(weights, features) = nothing
training_response(weights, features::SharedNeuralWeather) =
    centred_climate_response(reshape(weights, :, 4), features.reference)

function country_weights(weights, sign)
    units = length(weights) ÷ 5
    readout = weights[3units+1:4units] .+ sign .* weights[4units+1:5units]
    return vcat(weights[1:3units], readout)
end

function training_response(weights, features::CountryMixedNeuralWeather)
    return (japan=training_response(country_weights(weights, 1), features.shared),
            us=training_response(country_weights(weights, -1), features.shared))
end

model_features(weights, features::SharedNeuralWeather) =
    prepared_features(weights, features, training_response(weights, features))
model_features(weights, features::CountryMixedNeuralWeather) =
    model_features(country_weights(weights, features.country_sign), features.shared)

prepared_features(weights, features, ::Nothing) = model_features(weights, features)
prepared_features(weights, features::SharedNeuralWeather, response::Function) =
    ([1], reshape(response(features.weather), 1, :))
function prepared_features(weights, features::CountryMixedNeuralWeather, response::NamedTuple)
    curve = features.country_sign == 1 ? response.japan : response.us
    return prepared_features(weights, features.shared, curve)
end

function check_neural_settings(variant, hidden_units, l2_penalty, deviation_l2_penalty=nothing)
    if variant in NEURAL_VARIANTS
        hidden_units isa Integer && hidden_units in 2:8 ||
            throw(ArgumentError("$variant needs between 2 and 8 hidden units"))
        l2_penalty isa Real && !(l2_penalty isa Bool) && isfinite(l2_penalty) && l2_penalty > 0 ||
            throw(ArgumentError("$variant needs a finite positive L2 penalty"))
    elseif hidden_units !== nothing || l2_penalty !== nothing
        throw(ArgumentError("hidden units and L2 penalty apply only to neural variants"))
    end
    if variant == "country_mixed_neural"
        deviation_l2_penalty isa Real && !(deviation_l2_penalty isa Bool) &&
            isfinite(deviation_l2_penalty) && deviation_l2_penalty > l2_penalty ||
            throw(ArgumentError("country_mixed_neural needs a finite deviation L2 penalty above the common L2 penalty"))
    elseif deviation_l2_penalty !== nothing
        throw(ArgumentError("the deviation L2 penalty applies only to country_mixed_neural"))
    end
    return nothing
end

function training_fit_panel(panel, variant; hidden_units=nothing, reference=nothing)
    mixed_countries = any(training_is_japan, panel) && any(!training_is_japan, panel)
    variant == "country_mixed_neural" && !mixed_countries &&
        throw(ArgumentError("country_mixed_neural needs fitted locations from both countries"))
    map(enumerate(panel)) do (i, row)
        if variant in HARMONIC_VARIANTS
            phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / SEASONAL_PERIOD_DAYS for day in row.days]
            if variant == "annual_harmonics"
                features = permutedims(hcat(sin.(phase), cos.(phase)))
                weights = (2i - 1):2i
            else
                features = permutedims(hcat(sin.(phase), cos.(phase), sin.(2 .* phase), cos.(2 .* phase)))
                weights = variant == "shared_harmonics" ? (1:4) : ((4i - 3):4i)
            end
        elseif variant == "constant"
            features = zeros(0, length(row.days))
            weights = 1:0
        elseif variant == "linear"
            features = row.standardised_weather
            weights = 1:2
        elseif variant in NEURAL_VARIANTS
            shared = SharedNeuralWeather(row.standardised_weather, reference)
            if variant == "country_mixed_neural"
                features = CountryMixedNeuralWeather(shared, training_is_japan(row) ? 1 : -1)
                weights = 1:5hidden_units
            else
                features = shared
                weights = 1:4hidden_units
            end
        else
            features = row.features
            weights = mixed_countries && !training_is_japan(row) ? [1, 3] : (1:2)
        end
        return (; row..., features, weights)
    end
end

function fit_expected_reports(row, weights, nuisance, japan_offset; waning=WANING, response=nothing)
    local_weights, features = prepared_features(view(weights, row.weights), row.features, response)
    return expected_from_features(row, local_weights, nuisance, features, japan_offset; waning)
end

function expected_from_features(row, local_weights, nuisance, features, japan_offset;
                                waning, reject_excess_exits=false)
    result = local_predictions(row, local_weights, nuisance, features; waning, reject_excess_exits)
    isnothing(result) && return nothing
    means, trajectory = result
    if japan_offset && training_is_japan(row)
        means = [mean * obs.sites.network_sites for (mean, obs) in zip(means, row.observations)]
    end
    return means, trajectory
end

function training_logmass(obs::JapanObservation, mean, constant, shape, concentration)
    shape === nothing && return fast_mass(obs, mean, constant, nothing)
    cases = obs.cases
    log_combinations = loggamma(shape + cases) - loggamma(shape) - loggamma(cases + 1.0)
    return log_combinations + cases * log(mean / shape) - (cases + shape) * log1p(mean / shape)
end

training_logmass(obs::USObservation, mean, constant, shape, concentration) =
    fast_mass(obs, mean, constant, concentration)

fit_penalty(weights, features, l2, deviation_l2) = l2 * sum(abs2, weights)

function fit_penalty(weights, features::CountryMixedNeuralWeather, l2, deviation_l2)
    common = 4 * (length(weights) ÷ 5)
    return l2 * sum(abs2, view(weights, 1:common)) +
           deviation_l2 * sum(abs2, view(weights, common+1:length(weights)))
end

training_location_shape(shape, row) = shape
training_location_shape(shapes::NamedTuple, row) =
    training_is_japan(row) ? getproperty(shapes, Symbol(row.id)) : nothing

"""
    training_week_block_refits(refit, rng, panel, groups; block_weeks, draws)

Pass the fitting panel to `refit` once per draw, with a `week_weights` vector
added to each row for use by the training likelihood. Supply only weeks
eligible for fitting, on each location's original daily calendar. The groups
are vectors of neighbouring row indices using a common native week calendar.

The callback can call `unrestricted_training_fit` on the weighted panel and
return `missing` for a failed refit. A draw with no positively weighted weeks
in any one location returns `missing` without calling `refit`, because that
location has no surveillance information for its local parameters.
"""
function training_week_block_refits(refit, rng, panel, groups; block_weeks, draws)
    all(row -> length(row.weeks) == length(row.observations) == length(row.constants), panel) ||
        throw(DimensionMismatch("need an observation and log-mass constant for each fitting week"))
    week_starts = [[Dates.value(row.days[first(week)]) for week in row.weeks] for row in panel]
    return week_block_refits(rng, week_starts, groups; block_weeks, draws) do weights
        any(w -> all(iszero, w), weights) && return missing
        refit([(; row..., week_weights=w) for (row, w) in zip(panel, weights)])
    end
end

function training_week_loglikelihood(row, means, shape, concentration)
    if !hasproperty(row, :week_weights)
        return sum(training_logmass(obs, mean, constant, shape, concentration)
                   for (obs, mean, constant) in zip(row.observations, means, row.constants))
    end
    week_weights = row.week_weights
    score = zero(eltype(means))
    for i in eachindex(week_weights, row.observations, means, row.constants)
        weight = week_weights[i]
        iszero(weight) && continue
        score += weight * training_logmass(row.observations[i], means[i], row.constants[i],
                                          shape, concentration)
    end
    return score
end

# Regional effects can overflow even for coefficients inside CLIMATE_GUARD.
# Check the prepared series here so the optimiser need not evaluate it twice.
valid_training_trial(model, features, nuisance) = true

function training_location_loglikelihood(row, weights, nuisance, japan_offset, shape, concentration;
                                         waning, response=nothing)
    local_weights, features = prepared_features(view(weights, row.weights), row.features, response)
    valid_training_trial(row.features, features, nuisance) || return oftype(first(features), -Inf)
    result = expected_from_features(row, local_weights, nuisance, features, japan_offset;
                                    waning, reject_excess_exits=true)
    # The scalar objective and compressed gradient both reject non-finite scores.
    isnothing(result) && return oftype(first(nuisance), -Inf)
    return training_week_loglikelihood(row, first(result), shape, concentration)
end

function training_scores(panel, fit, japan_offset, waning)
    length(panel) == length(fit.locals) || throw(DimensionMismatch("expected one local vector per row"))
    daily_waning = fitted_waning(fit, waning)
    # This shared parameter can invalidate every location before any renewal
    # simulation. Use the same rejection for scalar and differentiated scores.
    if hasproperty(fit, :log_immunity_days) &&
       !(0 < daily_waning < 1 && isfinite(exp(fit.log_immunity_days)))
        return fill(oftype(daily_waning, -Inf), length(panel))
    end
    response = training_response(fit.weights, first(panel).features)
    function score(i)
        row = panel[i]
        shape = training_location_shape(fit.shape, row)
        training_location_loglikelihood(row, fit.weights, fit.locals[i], japan_offset,
                                        shape, fit.concentration; waning=daily_waning, response)
    end
    return map_location_scores(score, panel, first(panel).features)
end

map_location_scores(score, panel, features) = map(score, eachindex(panel))

rejected_trial(weights) = 1e12 + sum(abs2, weights)

function training_objective(panel, fit, japan_offset; l2_penalty=0, deviation_l2_penalty=0, waning=WANING)
    maximum(abs, fit.weights; init=0) > CLIMATE_GUARD && return rejected_trial(fit.weights)
    scores = training_scores(panel, fit, japan_offset, waning)
    all(isfinite, scores) || return rejected_trial(fit.weights)
    penalty = fit_penalty(fit.weights, first(panel).features, l2_penalty, deviation_l2_penalty)
    if hasproperty(fit, :log_immunity_days)
        penalty += immunity_penalty(fit.log_immunity_days)
    end
    return -foldl(+, scores) + penalty
end

function training_decoder(nweights, nlocations, offset, beta;
                          reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR)
    lower = training_local_lower_bounds(reproduction_number_floor)
    shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
    concentration_bounds = log.(KAPPA_BOUNDS)
    function decode(z)
        locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i), lower) for i in 1:nlocations]
        shape = offset ? exp(bounded(z[nweights + 4nlocations + 1], shape_bounds...)) : nothing
        concentration = beta ? exp(bounded(z[end], concentration_bounds...)) : nothing
        return (; weights=z[1:nweights], locals, shape, concentration)
    end

    return decode
end

function training_starts(panel, nweights, offset, beta; starts, seed,
                         reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR,
                         initial_reproduction_number=1.8, waning=WANING)
    lower = training_local_lower_bounds(reproduction_number_floor)
    initial_log_r = log(initial_reproduction_number)
    if initial_log_r <= first(lower)
        initial_log_r = (first(lower) + first(LOCAL_UPPER)) / 2
    end
    shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
    concentration_bounds = log.(KAPPA_BOUNDS)
    rng = Xoshiro(seed)
    mixed_neural = first(panel).features isa CountryMixedNeuralWeather
    neural = mixed_neural || first(panel).features isa SharedNeuralWeather
    ndeviation = mixed_neural ? nweights ÷ 5 : 0
    return map(1:starts) do i
        # An all-zero neural layer is stationary for all of its weights.
        weights = !neural && i == 1 ? zeros(nweights) : 0.2 .* randn(rng, nweights - ndeviation)
        # Start both countries at the same readout, matching the shared starts.
        mixed_neural && append!(weights, zeros(ndeviation))
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        z = copy(weights)
        response = training_response(weights, first(panel).features)
        for row in panel
            nuisance = [initial_log_r, susceptible, log(history), -5.0]
            means, _ = fit_expected_reports(row, weights, nuisance, offset; response, waning)
            observed = sum(training_is_japan(row) ? obs.cases : obs.positives for obs in row.observations)
            nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
            append!(z, encode_local(nuisance, lower))
        end
        offset && push!(z, unbound(log((15.0, 5.0, 40.0)[mod1(i, 3)]), shape_bounds...))
        beta && push!(z, unbound(log((350.0, 20.0, 5000.0)[mod1(i, 3)]), concentration_bounds...))
        return z
    end
end

training_weight_count(panel) = maximum(row -> maximum(row.weights; init=0), panel)

include("location_gradient.jl")

function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations, seed=SEED,
                                   l2_penalty=0, deviation_l2_penalty=0, waning=WANING,
                                   reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR)
    nweights = training_weight_count(panel)
    offset = japan_law == "nb2_offset" && any(training_is_japan, panel)
    beta = pcr_law == "beta_binomial" && any(!training_is_japan, panel)
    f = location_objective(panel, offset, beta; reproduction_number_floor, l2_penalty, deviation_l2_penalty, waning)
    # Use the same baseline reporting-scale initialization for every waning setting.
    initial = training_starts(panel, nweights, offset, beta; starts, seed, reproduction_number_floor)
    return fit_model(f, f.decode, initial; iterations)
end

function exact_training_mass(obs::JapanObservation, mean, fit)
    return observation_loglikelihood(obs, NB2(mean, something(fit.shape, JAPAN_SHAPE)))
end

function exact_training_mass(obs::USObservation, mean, fit)
    p = conditional_test_positivity(mean, obs.denominator.tests)
    law = fit.concentration === nothing ? BinomialPositivity(p) : BetaBinomialPositivity(p, fit.concentration)
    return observation_loglikelihood(obs, law)
end

function training_location_year_scores(row, masses)
    years = [year(row.days[first(week)] + Day(3)) for week in row.weeks]
    return map(unique(years)) do calendar_year
        indices = findall(==(calendar_year), years)
        (row.id, calendar_year, length(indices), sum(view(masses, indices)))
    end
end

function training_bound_diagnostic(parameter, value, lower, upper, derivative; location=nothing)
    position = (value - lower) / (upper - lower)
    at_lower = position <= BOUND_POSITION_TOLERANCE
    at_upper = position >= 1 - BOUND_POSITION_TOLERANCE
    flagged = at_lower || at_upper
    status = if !flagged
        "interior"
    elseif abs(derivative) <= TRAINING_GRADIENT_TOLERANCE
        "stationary"
    elseif (at_lower && derivative < 0) || (at_upper && derivative > 0)
        "active_bound"
    else
        "saturated_transform"
    end
    result = Dict{String,Any}("parameter" => parameter, "relative_position" => position,
                              "flagged" => flagged, "log_likelihood_derivative" => derivative,
                              "status" => status)
    flagged && (result["bound"] = at_lower ? "lower" : "upper")
    location !== nothing && (result["location_id"] = location)
    return result
end

function training_bound_diagnostics(panel, fit, lower; waning=WANING, japan_shape_fitted=true)
    japan_offset = fit.shape !== nothing
    japan_rows = findall(training_is_japan, panel)
    us_rows = findall(!training_is_japan, panel)
    response = training_response(fit.weights, first(panel).features)
    gradients = map(zip(panel, fit.locals)) do (row, nuisance)
        japan = training_is_japan(row)
        dispersion = japan ? training_location_shape(fit.shape, row) : fit.concentration
        vary_dispersion = dispersion !== nothing && (!japan || japan_shape_fitted)
        point = vary_dispersion ? vcat(nuisance, log(dispersion)) : nuisance
        # Differentiate directly in the decoded coordinates, including log dispersion.
        # The renewal simulation needs only one location's local partials at a time.
        function likelihood(x)
            varied_dispersion = vary_dispersion ? exp(last(x)) : dispersion
            shape = japan ? varied_dispersion : nothing
            concentration = japan ? nothing : varied_dispersion
            return training_location_loglikelihood(row, fit.weights, view(x, 1:4), japan_offset,
                                                   shape, concentration; waning, response)
        end
        ForwardDiff.gradient(likelihood, point)
    end

    diagnostics = [training_bound_diagnostic(LOCAL_BOUND_PARAMETERS[k], nuisance[k], lower[k],
                                             LOCAL_UPPER[k], gradient[k]; location=row.id)
                   for (row, nuisance, gradient) in zip(panel, fit.locals, gradients) for k in 1:4]
    shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
    if japan_shape_fitted && fit.shape isa NamedTuple
        for i in japan_rows
            id = panel[i].id
            shape = training_location_shape(fit.shape, panel[i])
            push!(diagnostics, training_bound_diagnostic("log_japan_nb2_shape", log(shape),
                                                        shape_bounds..., last(gradients[i]); location=id))
        end
    elseif japan_shape_fitted && japan_offset && !isempty(japan_rows)
        derivative = sum(i -> last(gradients[i]), japan_rows)
        push!(diagnostics, training_bound_diagnostic("log_japan_nb2_shape", log(fit.shape),
                                                    shape_bounds..., derivative))
    end
    if fit.concentration !== nothing && !isempty(us_rows)
        derivative = sum(i -> last(gradients[i]), us_rows)
        push!(diagnostics, training_bound_diagnostic("log_pcr_concentration", log(fit.concentration),
                                                    log.(KAPPA_BOUNDS)..., derivative))
    end
    return diagnostics
end

function training_fit_diagnostics(panel, fit, lower; waning, japan_shape_fitted)
    bounds = training_bound_diagnostics(panel, fit, lower; waning, japan_shape_fitted)
    converged = fit.gradient_maximum <= TRAINING_GRADIENT_TOLERANCE &&
                all(d -> d["status"] != "saturated_transform" && isfinite(d["log_likelihood_derivative"]), bounds)
    return Dict("objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
                "converged" => converged, "iterations" => fit.iterations, "bound_diagnostics" => bounds)
end

function write_training_fit(output, panel, fit, runs, record; waning=WANING, by_year=false,
                            reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR,
                            japan_shape_fitted=true)
    lower = training_local_lower_bounds(reproduction_number_floor)
    parameters = Dict{String,Any}("weights" => fit.weights, "locations" => Dict())
    japan_offset = fit.shape !== nothing
    if fit.shape isa NamedTuple
        parameters["japan_nb2_shape_by_location"] = Dict(string(id) => shape for (id, shape) in pairs(fit.shape))
    elseif any(training_is_japan, panel)
        parameters["japan_nb2_shape"] = something(fit.shape, JAPAN_SHAPE)
    end
    fit.concentration !== nothing && (parameters["pcr_concentration"] = fit.concentration)

    response = training_response(fit.weights, first(panel).features)
    location_year_scores = Tuple[]
    total = open(joinpath(output, "locations.csv"), "w") do io
        csv(io, "location_id", "training_weeks", "log_likelihood")
        sum(zip(panel, fit.locals)) do (row, nuisance)
            means, trajectory = fit_expected_reports(row, fit.weights, nuisance, japan_offset; waning, response)
            population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
            dispersion = (; shape=training_location_shape(fit.shape, row), fit.concentration)
            masses = [exact_training_mass(obs, mean, dispersion) for (obs, mean) in zip(row.observations, means)]
            score = sum(masses)
            csv(io, row.id, length(row.weeks), score)
            by_year && append!(location_year_scores, training_location_year_scores(row, masses))
            parameters["locations"][row.id] = Dict(
                "weights" => fit.weights[row.weights], "log_intercept" => nuisance[1],
                "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]),
            )
            return score
        end
    end

    if by_year
        open(joinpath(output, "location_years.csv"), "w") do io
            csv(io, "location_id", "year", "training_weeks", "log_likelihood")
            foreach(row -> csv(io, row...), location_year_scores)
        end
    end
    open(io -> TOML.print(io, parameters; sorted=true), joinpath(output, "parameters.toml"), "w")
    record["reproduction_number_floor"] = reproduction_number_floor
    record["local_lower_bounds"] = lower
    record["bound_position_tolerance"] = BOUND_POSITION_TOLERANCE
    record["bound_derivative_tolerance"] = TRAINING_GRADIENT_TOLERANCE
    diagnose(result) = training_fit_diagnostics(panel, result, lower; waning, japan_shape_fitted)
    record["start_diagnostics"] = [merge(diagnose(result), Dict("start" => i)) for (i, result) in enumerate(runs)]
    record["selected_fit"] = merge(diagnose(fit), Dict(
        "log_likelihood" => total,
        "start_objective_spread" => maximum(r -> r.score, runs) - minimum(r -> r.score, runs),
    ))
    if haskey(record, "l2_penalty")
        record["selected_fit"]["penalty"] = fit_penalty(fit.weights, first(panel).features,
                                                       record["l2_penalty"], get(record, "deviation_l2_penalty", 0))
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
    return total
end

function run_training_fit(observations, weather, output; variant, japan_law, pcr_law, lag, locations,
                          starts=8, iterations=1000, seed=SEED, hidden_units=nothing, l2_penalty=nothing,
                          deviation_l2_penalty=nothing, screen="baseline", history_max=HISTORY_MAX,
                          reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR,
                          configuration=nothing, build_panel=build_pilot_panel, extra_record=NamedTuple())
    variant in TRAINING_VARIANTS || throw(ArgumentError("unknown model variant: $variant"))
    japan_law in JAPAN_LAWS || throw(ArgumentError("unknown Japan observation law: $japan_law"))
    pcr_law in PCR_LAWS || throw(ArgumentError("unknown US PCR observation law: $pcr_law"))
    0 <= lag <= 7 || throw(ArgumentError("lag must be between zero and seven days"))
    !isempty(locations) && all(in(IDS), locations) && allunique(locations) ||
        throw(ArgumentError("locations must be a nonempty, distinct subset of $(join(IDS, ','))"))
    starts > 0 && iterations > 0 || throw(ArgumentError("starts and iterations must be positive"))
    seed >= 0 || throw(ArgumentError("seed must be nonnegative"))
    screen == "baseline" || throw(ArgumentError("training fit requires the baseline screen"))
    history_max == HISTORY_MAX ||
        throw(ArgumentError("history_max must match the active opening cap ($HISTORY_MAX); check RSV_PROFILE_HISTORY_MAX"))
    training_local_lower_bounds(reproduction_number_floor)
    check_neural_settings(variant, hidden_units, l2_penalty, deviation_l2_penalty)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    commit = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
    requested = filter(in(locations), IDS)
    inputs = fit_observations(observations, screen, requested)
    panel, ref = build_panel(inputs, Geo.read_weather(weather), lag, requested)
    panel = training_fit_panel(panel, variant; hidden_units, reference=ref.standardised)
    fit, runs = unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations, seed,
                                          l2_penalty=something(l2_penalty, 0),
                                          deviation_l2_penalty=something(deviation_l2_penalty, 0), reproduction_number_floor)

    record = Dict{String,Any}(
        extra_record..., "commit" => commit, "julia" => string(VERSION), "tracked_changes" => tracked_changes,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
        "variant" => variant, "japan_law" => japan_law, "pcr_law" => pcr_law, "lag_days" => lag,
        "locations" => collect(requested), "screen" => screen, "training_only" => true,
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "synthetic" => false, "seed" => seed, "starts" => starts, "maximum_iterations" => iterations,
        "threads" => Threads.nthreads(), "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "local_upper_bounds" => LOCAL_UPPER,
        "history_max" => HISTORY_MAX, "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
        "pcr_concentration_bounds" => collect(KAPPA_BOUNDS), "pcr_background" => "reported_tests",
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
    )
    if variant in NEURAL_VARIANTS
        record["hidden_units"] = hidden_units
        record["l2_penalty"] = l2_penalty
    end
    if variant == "country_mixed_neural"
        record["deviation_l2_penalty"] = deviation_l2_penalty
    end
    if configuration === nothing
        config_keys = ("variant", "japan_law", "pcr_law", "lag_days", "locations", "screen", "seed",
                       "starts", "maximum_iterations", "history_max", "hidden_units", "l2_penalty",
                       "deviation_l2_penalty")
        record["run_configuration"] = Dict(key => record[key] for key in config_keys if haskey(record, key))
        if reproduction_number_floor != DEFAULT_REPRODUCTION_NUMBER_FLOOR
            record["run_configuration"]["reproduction_number_floor"] = reproduction_number_floor
        end
    else
        record["run_configuration"] = configuration.config
        record["run_configuration_sha256"] = configuration.sha256
    end

    destination = abspath(output)
    parent = mkpath(dirname(destination))
    return mktempdir(parent) do scratch
        result = mkdir(joinpath(scratch, "fit"))
        total = write_training_fit(result, panel, fit, runs, record; reproduction_number_floor)
        mv(result, destination)
        println("Training log likelihood = ", total, ", maximum gradient = ", fit.gradient_maximum)
        selected = (; fit..., converged=record["selected_fit"]["converged"])
        endpoints = [(; run..., converged=diagnostics["converged"])
                     for (run, diagnostics) in zip(runs, record["start_diagnostics"])]
        return selected, endpoints
    end
end

function read_training_fit_configuration(path)
    required = (variant=String, japan_law=String, pcr_law=String, lag_days=Int, locations=Vector,
                starts=Int, maximum_iterations=Int, seed=Int, screen=String, history_max=Real)
    optional = (hidden_units=Int, l2_penalty=Real, deviation_l2_penalty=Real,
                reproduction_number_floor=Real)
    configuration = read_pilot_run_config(path, required; optional)
    all(location -> location isa String, configuration.config["locations"]) ||
        throw(ArgumentError("configuration locations must be strings"))
    training_local_lower_bounds(get(configuration.config, "reproduction_number_floor", DEFAULT_REPRODUCTION_NUMBER_FLOOR))
    return configuration
end

function run_configured_training_fit(observations, weather, output, path; kwargs...)
    configuration = read_training_fit_configuration(path)
    config = configuration.config
    return run_training_fit(observations, weather, output; configuration,
                            variant=config["variant"], japan_law=config["japan_law"], pcr_law=config["pcr_law"],
                            lag=config["lag_days"], locations=config["locations"], starts=config["starts"],
                            iterations=config["maximum_iterations"], seed=config["seed"], screen=config["screen"],
                            history_max=config["history_max"],
                            reproduction_number_floor=get(config, "reproduction_number_floor", DEFAULT_REPRODUCTION_NUMBER_FLOOR),
                            hidden_units=get(config, "hidden_units", nothing),
                            l2_penalty=get(config, "l2_penalty", nothing),
                            deviation_l2_penalty=get(config, "deviation_l2_penalty", nothing), kwargs...)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    input, args = fit_observation_args(ARGS)
    if length(args) == 4 && args[3] == "--config"
        run_configured_training_fit(input, args[1], args[2], args[4])
    else
        length(args) in (7, 8, 9, 11, 12) && args[3] != "--config" ||
            error("usage: pilot_training_fit.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV} WEATHER NEW_OUTPUT --config RUN.toml\n" *
                  "       pilot_training_fit.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV} WEATHER NEW_OUTPUT VARIANT JAPAN_LAW PCR_LAW LAG LOCATIONS [STARTS ITERATIONS [HIDDEN_UNITS L2_PENALTY [DEVIATION_L2_PENALTY]]]")
        run_training_fit(input, args[1:2]...; variant=args[3], japan_law=args[4], pcr_law=args[5],
                         lag=parse(Int, args[6]), locations=split(args[7], ','),
                         starts=length(args) >= 8 ? parse(Int, args[8]) : 8,
                         iterations=length(args) >= 9 ? parse(Int, args[9]) : 1000,
                         hidden_units=length(args) >= 11 ? parse(Int, args[10]) : nothing,
                         l2_penalty=length(args) >= 11 ? parse(Float64, args[11]) : nothing,
                         deviation_l2_penalty=length(args) == 12 ? parse(Float64, args[12]) : nothing)
    end
end
