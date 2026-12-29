#!/usr/bin/env julia
# M7 C2(a), fit on 2013–2016 and score on the 2017 tuning weeks.
include("pilot_tuning_score.jl")

const CALENDAR_DISPERSION_BOUNDS = (0.05, 1e6)
const CALENDAR_STARTS = 8
const CALENDAR_JITTER = 0.2
const CALENDAR_ITERATIONS = 1000
const CALENDAR_GRADIENT_LIMIT = 1e-4
const C2_TEMPORAL_FITS = joinpath(ROOT, "data", "pilots", "m5-blind", "fits", "temporal")

function calendar_basis(week_start)
    midpoint = week_start + Day(3)
    phase = (dayofyear(midpoint) - 0.5) / daysinyear(midpoint)
    return (1.0, sinpi(2phase), cospi(2phase), sinpi(4phase), cospi(4phase))
end

function calendar_training_row(row, selected=findall(r -> r["strict_period"] == "train", row.rows))
    basis = [calendar_basis(Date(row.rows[i]["week_start"])) for i in selected]
    return (; row.id, basis, observations=row.observations[selected], constants=row.constants[selected])
end

calendar_intercept(observations::AbstractVector{JapanObservation}) =
    log(sum(obs -> obs.cases, observations) / sum(obs -> obs.sites.network_sites, observations))

function calendar_intercept(observations::AbstractVector{USObservation})
    successes = sum(obs -> obs.positives, observations)
    failures = sum(obs -> obs.denominator.tests - obs.positives, observations)
    return log(successes / failures)
end

function calendar_initial_points(panel, initial_dispersion)
    first_coefficients = zeros(5length(panel))
    for (i, row) in enumerate(panel)
        first_coefficients[5i - 4] = calendar_intercept(row.observations)
    end
    all(isfinite, first_coefficients) || error("calendar regression needs finite empirical intercepts")
    dispersion = unbound(log(initial_dispersion), log.(CALENDAR_DISPERSION_BOUNDS)...)
    rng = Xoshiro(SEED)
    return map(1:CALENDAR_STARTS) do i
        coefficients = i == 1 ? first_coefficients :
                       first_coefficients + CALENDAR_JITTER * randn(rng, length(first_coefficients))
        return [coefficients; dispersion]
    end
end

calendar_mean(obs::JapanObservation, predictor) = exp(predictor + log(obs.sites.network_sites))

function calendar_fit_mass(obs::JapanObservation, predictor, constant, dispersion)
    return training_logmass(obs, calendar_mean(obs, predictor), constant, dispersion, nothing)
end

function calendar_fit_mass(obs::USObservation, predictor, constant, dispersion)
    alpha = dispersion * logistic(predictor)
    beta = dispersion * logistic(-predictor)
    (alpha > 0 && beta > 0) || return oftype(predictor, -Inf)
    return constant + logbeta(alpha + obs.positives, beta + obs.denominator.tests - obs.positives) -
           logbeta(alpha, beta)
end

calendar_logmass(obs::JapanObservation, predictor, dispersion) =
    observation_loglikelihood(obs, NB2(calendar_mean(obs, predictor), dispersion))
calendar_logmass(obs::USObservation, predictor, dispersion) =
    observation_loglikelihood(obs, BetaBinomialPositivity(logistic(predictor), dispersion))

function calendar_coefficients(z)
    return reshape(view(z, firstindex(z):lastindex(z)-1), 5, :)
end

function calendar_objective(panel, coefficients, dispersion)
    return -sum(zip(panel, eachcol(coefficients))) do (row, weights)
        sum(calendar_fit_mass(obs, dot(weights, basis), constant, dispersion)
            for (obs, basis, constant) in zip(row.observations, row.basis, row.constants))
    end
end

function optimize_calendar_country(panel, initial_dispersion)
    starts = calendar_initial_points(panel, initial_dispersion)
    bounds = log.(CALENDAR_DISPERSION_BOUNDS)
    decode(z) = (coefficients=calendar_coefficients(z), dispersion=exp(bounded(z[end], bounds...)))
    function objective(z)
        candidate = decode(z)
        return calendar_objective(panel, candidate.coefficients, candidate.dispersion)
    end
    fit, runs = fit_model(objective, decode, starts; iterations=CALENDAR_ITERATIONS)

    # Also check the gradient before bounding the log dispersion.
    unbounded(z) = calendar_objective(panel, calendar_coefficients(z), exp(z[end]))
    natural_z = [vec(fit.coefficients); log(fit.dispersion)]
    natural_gradient = ForwardDiff.gradient(unbounded, natural_z)
    return (; fit, runs, natural_gradient)
end

function fit_calendar_country(panel, initial_dispersion)
    (; fit, runs, natural_gradient) = optimize_calendar_country(panel, initial_dispersion)
    raw_gradient_maximum = maximum(abs, natural_gradient)
    max(fit.gradient_maximum, raw_gradient_maximum) <= CALENDAR_GRADIENT_LIMIT ||
        error("calendar regression failed its gradient cutoff for $(join(getproperty.(panel, :id), ", "))")
    scores = Dict(row.id => sum(calendar_logmass(obs, dot(weights, basis), fit.dispersion)
                                for (obs, basis) in zip(row.observations, row.basis))
                  for (row, weights) in zip(panel, eachcol(fit.coefficients)))
    isapprox(sum(values(scores)), fit.score; atol=1e-6, rtol=0) ||
        error("calendar regression training likelihood disagrees with the exact mass")
    diagnostics = [Dict("start" => i, "objective" => -run.score, "gradient_maximum" => run.gradient_maximum,
                        "iterations" => run.iterations, "converged" => run.gradient_maximum <= CALENDAR_GRADIENT_LIMIT)
                   for (i, run) in enumerate(runs)]
    record = Dict("dispersion" => fit.dispersion, "initial_dispersion" => initial_dispersion,
                  "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
                  "raw_gradient_maximum" => raw_gradient_maximum, "start_diagnostics" => diagnostics,
                  "training_log_likelihood" => scores,
                  "training_weeks" => Dict(row.id => length(row.observations) for row in panel),
                  "coefficients" => Dict(row.id => collect(weights)
                                         for (row, weights) in zip(panel, eachcol(fit.coefficients))))
    return record
end

pinned_calendar_dispersion(parameters) =
    (shape=parameters["japan_nb2_shape"], concentration=parameters["pcr_concentration"])

function write_calendar_comparison(io, loaded, country_fits, common)
    csv(io, "location_id", "dispersion_setting", "tuning_weeks", "calendar_log_score",
        "linear_log_score", "linear_minus_calendar", "weakens_claim")
    for row in loaded.panel
        japan = Geo.is_japan(row.id)
        fit = japan ? country_fits.japan : country_fits.us
        coefficients = fit["coefficients"][row.id]
        predicted = fixed_fit_predictions(row, loaded.parameters, loaded.fit_record)
        population_balance_error(predicted.trajectory, row.demo) < 1e-10 || error("Population balance failed")
        selected = findall(r -> r["strict_period"] == "tune", row.rows)
        length(selected) == 52 || error("expected 52 complete tuning weeks for $(row.id)")
        effects = [dot(coefficients, calendar_basis(Date(row.rows[i]["week_start"]))) for i in selected]
        for (setting, linear_dispersion) in pairs(common)
            calendar_dispersion = setting == :own ? fit["dispersion"] :
                                  japan ? linear_dispersion.shape : linear_dispersion.concentration
            calendar = sum(calendar_logmass(row.observations[i], predictor, calendar_dispersion)
                           for (i, predictor) in zip(selected, effects))
            linear = sum(exact_training_mass(row.observations[i], predicted.means[i], linear_dispersion)
                         for i in selected)
            gain = linear - calendar
            weakens = gain <= (setting == :own ? 6.14 : 0)
            csv(io, row.id, setting, length(selected), calendar, linear, gain, weakens)
        end
    end
end

function run_calendar_regression(files::RetainedObservationFiles, weather, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    linear_dir = joinpath(C2_TEMPORAL_FITS, "linear")
    harmonic_dir = joinpath(C2_TEMPORAL_FITS, "harmonic")
    loaded = load_pilot_tuning_fit(files, weather, linear_dir)
    harmonic = read_pilot_tuning_fit(harmonic_dir)
    linear_dispersion = pinned_calendar_dispersion(loaded.parameters)
    common = (own=linear_dispersion,
              common_harmonic=pinned_calendar_dispersion(harmonic.parameters),
              common_linear=linear_dispersion)
    training = calendar_training_row.(loaded.panel)
    country_fits = (japan=fit_calendar_country(filter(row -> Geo.is_japan(row.id), training), 15.0),
                    us=fit_calendar_country(filter(row -> !Geo.is_japan(row.id), training), 350.0))
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "calendar"))
        open(io -> write_calendar_comparison(io, loaded, country_fits, common),
             joinpath(result, "locations.csv"), "w")

        record = Dict{String,Any}(
            "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            loaded.observation_digests..., "weather_sha256" => loaded.fit_record["weather_sha256"],
            "demography_sha256" => loaded.fit_record["demography_sha256"],
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC), "synthetic" => false,
            "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
            "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "variant" => "calendar_regression", "screen" => "baseline", "locations" => collect(IDS),
            "phase" => "(day of year of the week midpoint - 0.5) / days in the midpoint year",
            "coefficient_order" => ["intercept", "annual_sine", "annual_cosine", "semiannual_sine", "semiannual_cosine"],
            "japan_law" => "nb2_log_sentinel_offset", "pcr_law" => "beta_binomial_logit",
            "dispersion_bounds" => collect(CALENDAR_DISPERSION_BOUNDS),
            "seed" => SEED, "starts_per_country" => CALENDAR_STARTS, "start_jitter_sd" => CALENDAR_JITTER,
            "maximum_iterations" => CALENDAR_ITERATIONS, "gradient_tolerance" => CALENDAR_GRADIENT_LIMIT,
            "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
            "threads" => Threads.nthreads(), "fits" => Dict(string(k) => v for (k, v) in pairs(country_fits)),
            "common_dispersion" => Dict(string(k) => Dict(string(name) => value for (name, value) in pairs(d))
                                        for (k, d) in pairs(common) if k != :own),
            "linear_pin" => Dict(name => digest(joinpath(linear_dir, name)) for name in ("parameters.toml", "run.toml")),
            "harmonic_pin" => Dict(name => digest(joinpath(harmonic_dir, name)) for name in ("parameters.toml", "run.toml")),
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    input, args = fit_observation_args(ARGS; tuning=true)
    input isa RetainedObservationFiles && length(args) == 2 ||
        error("usage: pilot_calendar_regression.jl --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV WEATHER NEW_OUTPUT")
    run_calendar_regression(input, args...)
end
