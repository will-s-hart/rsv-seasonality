#!/usr/bin/env julia
# Preliminary comparison in the four pilot locations, before M12 model approval.
include("pilot_calendar_regression.jl")

const COMPARATOR_YEARS = 2013:2017
const COMPARATOR_VARIANTS = ("constant", "annual_harmonics", "shared_harmonics", "no_climate", "linear")
const COMPARATOR_START_GRID = ((1.8, 8), (1.2, 4), (2.6, 4))
const COMPARATOR_ITERATIONS = 1000
const CONSTANT_REFIT_YEARS = (2013, 2014, 2016)
const CONSTANT_LOCAL_R_STARTS = (1.02, 1.2, 1.8, 2.6)
const COMPARATOR_SCORE_TOLERANCE = 1e-6
const COMPARATOR_R_FLOOR = 0.5
const COMPARATOR_WANING = 1 / 300
const COMPARATOR_RESTART_LIMITS = (3.0, 1.0, 0.0)
const OPENING_SUSCEPTIBILITY_SHIFTS = (0.0, 0.005, 0.01, 0.025, 0.05, 0.1, 0.2, 0.4)
const OPENING_LOG_PREHISTORY_SHIFTS = (0.0, 0.125, 0.25, 0.5, 1.0, 2.0, 4.0, 8.0)
const OPENING_TRAINING_LOG_LOSS = 2.0

function comparator_fold(row, withheld_year)
    held = findall(week -> year(row.days[first(week)] + Day(3)) == withheld_year, row.weeks)
    kept = setdiff(eachindex(row.weeks), held)
    isempty(held) && error("No weeks for $(row.id) in $withheld_year")
    return (; kept, held)
end

function comparator_training_row(row, kept)
    # Retain the daily inputs and original indices. Neither starts nor the likelihood see
    # the withheld observations, even when the withheld block is at the start.
    return (; row..., rows=row.rows[kept], weeks=row.weeks[kept],
            observations=row.observations[kept], constants=row.constants[kept])
end

function comparator_start_diagnostics(runs)
    return [Dict("start" => index, "objective" => -run.score, "iterations" => run.iterations,
                 "gradient_maximum" => run.gradient_maximum) for (index, run) in enumerate(runs)]
end

function comparator_calendar_fit(panel, splits)
    predictions = map((true, false)) do japan
        indices = findall(row -> Geo.is_japan(row.id) == japan, panel)
        training = [calendar_training_row(panel[i], splits[i].kept) for i in indices]
        (; fit, runs, natural_gradient) = optimize_calendar_country(training, japan ? 15.0 : 350.0)
        dispersion = fit.dispersion
        bound = training_bound_diagnostic("log_dispersion", log(dispersion),
                                          log.(CALENDAR_DISPERSION_BOUNDS)..., last(natural_gradient))
        converged = all(isfinite, natural_gradient) &&
                    max(fit.gradient_maximum, maximum(abs, natural_gradient[1:end-1])) <= CALENDAR_GRADIENT_LIMIT &&
                    bound["status"] != "saturated_transform"
        diagnosed = Dict("objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
                         "converged" => converged, "bound_diagnostics" => [bound],
                         "start_diagnostics" => comparator_start_diagnostics(runs),
                         "dispersion" => dispersion, "natural_gradient_maximum" => maximum(abs, natural_gradient),
                         "coefficients" => Dict(panel[i].id => collect(weights)
                                                for (i, weights) in zip(indices, eachcol(fit.coefficients))))
        country_predictions = map(zip(indices, eachcol(fit.coefficients))) do (i, weights)
            return i => comparator_calendar_predictions(panel[i], weights, dispersion, converged)
        end
        checked = sum(sum(p.logmasses[splits[i].kept]) for (i, p) in country_predictions)
        isapprox(checked, fit.score; atol=1e-6, rtol=0) ||
            error("Calendar fitting likelihood and exact score disagree")
        return (; country_predictions, diagnosed)
    end
    by_index = Dict(Iterators.flatten(p.country_predictions for p in predictions))
    fits = Dict("Japan" => predictions[1].diagnosed, "US" => predictions[2].diagnosed)
    return (; predictions=[by_index[i] for i in eachindex(panel)], fits)
end

function comparator_calendar_predictions(row, weights, dispersion, converged)
    predictors = [dot(weights, calendar_basis(Date(item["week_start"]))) for item in row.rows]
    means = comparator_calendar_expectation.(row.observations, predictors)
    logmasses = calendar_logmass.(row.observations, predictors, dispersion)
    return (; means, logmasses, converged)
end

comparator_calendar_expectation(obs::JapanObservation, predictor) = calendar_mean(obs, predictor)
comparator_calendar_expectation(obs::USObservation, predictor) = obs.denominator.tests * logistic(predictor)

comparator_renewal_expectation(obs::JapanObservation, mean) = mean
comparator_renewal_expectation(obs::USObservation, mean) =
    obs.denominator.tests * conditional_test_positivity(mean, obs.denominator.tests)

function comparator_unsaturate(fit, diagnostics, limit)
    start = copy(fit.z)
    for (k, bound) in enumerate(diagnostics["bound_diagnostics"])
        if bound["status"] == "saturated_transform"
            # The bounded parameters follow the weights in decoder order.
            index = length(fit.weights) + k
            start[index] = clamp(start[index], -limit, limit)
        end
    end
    return start
end

function comparator_renewal_fit(panel, splits, variant, parent_fit=nothing; starts=nothing)
    model = training_fit_panel(panel, variant)
    training = [comparator_training_row(row, split.kept) for (row, split) in zip(model, splits)]
    nweights = training_weight_count(training)
    floor = COMPARATOR_R_FLOOR
    decode = training_decoder(nweights, length(training), true, true; reproduction_number_floor=floor)
    f(z) = training_objective(training, decode(z), true; waning=COMPARATOR_WANING)
    if starts === nothing
        starts = reduce(vcat, map(COMPARATOR_START_GRID) do (initial_reproduction_number, count)
            training_starts(training, nweights, true, true; starts=count, seed=SEED,
                            reproduction_number_floor=floor, initial_reproduction_number)
        end)
    end
    if parent_fit !== nothing
        # This nested start comes from the same fold, whose observations were also masked.
        weights = variant == "no_climate" ? vec(vcat(reshape(parent_fit.weights, 2, :),
                                                     zeros(2, length(training)))) : zeros(nweights)
        push!(starts, vcat(weights, parent_fit.z[length(parent_fit.weights)+1:end]))
    end
    fit, runs = fit_model(f, decode, starts; iterations=COMPARATOR_ITERATIONS)
    parent_fit !== nothing && fit.score < -f(last(starts)) - 1e-6 &&
        error("$variant lost likelihood relative to the nested renewal model")
    lower = training_local_lower_bounds(floor)
    diagnose(endpoint) = training_fit_diagnostics(training, endpoint, lower;
                                                  waning=COMPARATOR_WANING, japan_shape_fitted=true)
    diagnostics = diagnose(fit)
    retries = 0
    for limit in COMPARATOR_RESTART_LIMITS
        start = comparator_unsaturate(fit, diagnostics, limit)
        start == fit.z && break
        candidate, _ = fit_model(f, decode, [start]; iterations=COMPARATOR_ITERATIONS)
        push!(runs, candidate)
        retries += 1
        if candidate.score >= fit.score - 1e-6
            fit = candidate
            diagnostics = diagnose(fit)
        end
    end

    # The optimizer rejects large raw seasonal or weather coefficients with a guard.
    # Check that guard as well as the transformed bounds on nuisance parameters and dispersion.
    score_at(weights) =
        -training_objective(training, merge(fit, (; weights)), true; waning=COMPARATOR_WANING)
    derivatives = isempty(fit.weights) ? fit.weights : ForwardDiff.gradient(score_at, fit.weights)
    weight_bounds = [training_bound_diagnostic("weight_$k", weight, -CLIMATE_GUARD, CLIMATE_GUARD,
                                               derivatives[k]) for (k, weight) in enumerate(fit.weights)]
    append!(diagnostics["bound_diagnostics"], weight_bounds)
    converged = diagnostics["converged"] &&
                all(bound -> !bound["flagged"] && isfinite(bound["log_likelihood_derivative"]), weight_bounds)
    diagnostics["converged"] = converged
    diagnostics["start_diagnostics"] = comparator_start_diagnostics(runs)
    diagnostics["saturated_transform_restarts"] = retries
    diagnostics["weights"] = fit.weights
    diagnostics["japan_nb2_shape"] = fit.shape
    diagnostics["pcr_concentration"] = fit.concentration
    parameters = diagnostics["locations"] = Dict{String,Any}()
    predictions = map(zip(model, fit.locals)) do (row, nuisance)
        parameters[row.id] = Dict{String,Any}("baseline_reproduction_number" => exp(nuisance[1]),
                                  "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                                  "daily_prehistory_fraction" => exp(nuisance[3]),
                                  "reporting_scale" => exp(nuisance[4]))
        if !isempty(row.weights)
            reproduction = exp.(nuisance[1] .+ row.features' * fit.weights[row.weights])
            parameters[row.id]["reproduction_number_range"] = collect(extrema(reproduction))
        end
        comparator_renewal_predictions(row, fit, nuisance, converged)
    end
    checked = comparator_training_score(predictions, splits)
    isapprox(checked, fit.score; atol=1e-6, rtol=0) ||
        error("Renewal fitting likelihood and exact score disagree")
    return (; fit, predictions, fits=diagnostics)
end

function comparator_renewal_predictions(row, fit, nuisance, converged)
    reports, trajectory = fit_expected_reports(row, fit.weights, nuisance, true; waning=COMPARATOR_WANING)
    population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
    means = comparator_renewal_expectation.(row.observations, reports)
    logmasses = [exact_training_mass(obs, report, fit) for (obs, report) in zip(row.observations, reports)]
    return (; means, logmasses, converged)
end

comparator_training_score(predictions, splits) =
    sum(sum(p.logmasses[split.kept]) for (p, split) in zip(predictions, splits))

comparator_observation(obs::JapanObservation) = (obs.cases, obs.sites.network_sites)
comparator_observation(obs::USObservation) = (obs.positives, obs.denominator.tests)

function comparator_saved_local(parameters)
    history = parameters["daily_prehistory_fraction"]
    remaining = 1 - history * mean_delay(MODEL.recovery)
    lower = training_local_lower_bounds(COMPARATOR_R_FLOOR)
    return [log(parameters["baseline_reproduction_number"]),
            clamp(parameters["opening_susceptible_fraction"] / remaining, lower[2], LOCAL_UPPER[2]),
            clamp(log(history), lower[3], LOCAL_UPPER[3]), log(parameters["reporting_scale"])]
end

function comparator_opening_grid(value, shifts, lower, upper)
    return sort!(unique([lower, upper,
                         (clamp(value + sign * shift, lower, upper) for shift in shifts for sign in (-1, 1))...]))
end

function comparator_opening_candidates(training, fit, nuisance, lower)
    likelihood(local_state) = training_location_loglikelihood(training, fit.weights, local_state,
                                                               true, fit.shape, fit.concentration;
                                                               waning=COMPARATOR_WANING)
    reference = likelihood(nuisance)
    fractions = comparator_opening_grid(nuisance[2], OPENING_SUSCEPTIBILITY_SHIFTS, lower[2], LOCAL_UPPER[2])
    histories = comparator_opening_grid(nuisance[3], OPENING_LOG_PREHISTORY_SHIFTS, lower[3], LOCAL_UPPER[3])
    grid = map(Iterators.product(fractions, histories)) do (fraction, history)
        state = [nuisance[1], fraction, history, nuisance[4]]
        return (; state, training_delta=likelihood(state) - reference)
    end
    candidates = filter(candidate -> candidate.training_delta >= -OPENING_TRAINING_LOG_LOSS, grid)
    return (; reference, candidates)
end

function write_comparator_opening_candidates(io, panel, source)
    csv(io, "variant", "omitted_year", "location_id", "fitted_state", "opening_susceptible_fraction",
        "daily_prehistory_fraction", "training_log_score_difference", "omitted_log_score",
        "observed_peak", "predicted_peak", "predicted_peak_week")
    lower = training_local_lower_bounds(COMPARATOR_R_FLOOR)
    for variant in COMPARATOR_VARIANTS
        model = training_fit_panel(panel, variant)
        for y in COMPARATOR_YEARS
            saved = source["folds"][string(y)][variant]
            fit = (weights=Float64.(saved["weights"]), shape=saved["japan_nb2_shape"],
                   concentration=saved["pcr_concentration"])
            reconstructed = 0.0
            for row in model
                nuisance = comparator_saved_local(saved["locations"][row.id])
                split = comparator_fold(row, y)
                training = comparator_training_row(row, split.kept)
                omitted = comparator_training_row(row, split.held)
                reference, candidates = comparator_opening_candidates(training, fit, nuisance, lower)
                reconstructed += reference
                counts, exposures = zip(comparator_observation.(omitted.observations)...)
                observed_peak = maximum(counts ./ exposures)
                for (state, training_delta) in candidates
                    reports, _ = fit_expected_reports(omitted, fit.weights, state, true; waning=COMPARATOR_WANING)
                    means = comparator_renewal_expectation.(omitted.observations, reports)
                    score = sum(exact_training_mass(obs, report, fit) for (obs, report) in zip(omitted.observations, reports))
                    peak, i = findmax(means ./ exposures)
                    csv(io, variant, y, row.id, state == nuisance, opening_susceptible_fraction(state),
                        exp(state[3]), training_delta, score, observed_peak, peak, omitted.rows[i]["week_start"])
                end
            end
            isapprox(reconstructed, -saved["objective"]; atol=1e-6, rtol=0) ||
                error("Reconstructed $variant training likelihood for $y disagrees with the saved fit")
        end
    end
end

function run_comparator_opening_sensitivity(files::RetainedObservationFiles, weather_path, source_path, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    source = TOML.parsefile(source_path)
    inputs = fit_observations(files, "baseline", IDS; tuning=true)
    panel, _ = build_pilot_panel(inputs, Geo.read_weather(weather_path), 0, IDS; tuning=true)
    digests = Dict(inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
                   "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel))
    all(get(source, key, nothing) == value for (key, value) in digests) ||
        error("Sensitivity inputs do not match the comparator run")
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        digests..., "source_run_sha256" => digest(source_path), "source_commit" => source["commit"],
        "susceptible_share_of_noninfected_shifts" => collect(OPENING_SUSCEPTIBILITY_SHIFTS),
        "log_prehistory_shifts" => collect(OPENING_LOG_PREHISTORY_SHIFTS),
        "opening_parameter_bounds" => [training_local_lower_bounds(COMPARATOR_R_FLOOR)[2:3], LOCAL_UPPER[2:3]],
        "training_log_loss" => OPENING_TRAINING_LOG_LOSS,
        "rule" => "Vary the two opening state parameters at one location, holding all other parameters fixed. The grid includes the fitted values and bounds. Retain by training likelihood before scoring the omitted weeks.",
    )
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "opening_sensitivity"))
        open(io -> write_comparator_opening_candidates(io, panel, source), joinpath(result, "candidates.csv"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

function write_comparator_scores(scores, weekly, panel, variant, omitted_year, splits, predictions)
    for (row, split, p) in zip(panel, splits, predictions)
        weeks = length(split.held)
        score = p.converged ? sum(p.logmasses[split.held]) : ""
        csv(scores, variant, omitted_year, row.id, weeks, p.converged, score)
        for i in split.held
            count, denominator = comparator_observation(row.observations[i])
            csv(weekly, variant, omitted_year, row.id, row.rows[i]["week_start"],
                p.converged, count, denominator, p.means[i])
        end
    end
end

function write_comparator_fold_comparison(io, years, splits, fitted)
    csv(io, "variant", "omitted_year", "source_omitted_year", "location_id",
        "target_training_log_mass", "other_fit_training_log_mass")
    # This is a diagnostic after fitting. A different fold's endpoint has seen the target
    # outcomes, so we never use it to choose an endpoint for the target fold.
    for (variant, predictions) in pairs(fitted), y in years, other in years
        y == other && continue
        for (i, id) in enumerate(IDS)
            target, source = predictions[y][i], predictions[other][i]
            kept = splits[y][i].kept
            csv(io, variant, y, other, id, sum(target.logmasses[kept]), sum(source.logmasses[kept]))
        end
    end
end

function comparator_saved_constant(model, saved)
    isempty(saved["weights"]) || error("Expected a saved constant-transmission fit")
    locals = [comparator_saved_local(saved["locations"][row.id]) for row in model]
    return (; weights=similar(first(locals), 0), shape=saved["japan_nb2_shape"],
            concentration=saved["pcr_concentration"], locals)
end

function comparator_constant_start(training, original, lower)
    results = map(zip(training, original.locals)) do (row, nuisance)
        decode(z) = (; local_parameters=decode_local(z, lower))
        f(z) = -training_location_loglikelihood(row, original.weights, decode(z).local_parameters,
                                               true, original.shape, original.concentration;
                                               waning=COMPARATOR_WANING)
        reference, candidates = comparator_opening_candidates(row, original, nuisance, lower)
        grid_best = argmax(candidate -> candidate.training_delta, candidates)
        starts = [encode_local(nuisance, lower), encode_local(grid_best.state, lower)]
        for initial_reproduction_number in CONSTANT_LOCAL_R_STARTS
            # The first three starts span the distinct opening states in training_starts.
            for z in training_starts([row], 0, true, true; starts=3, seed=SEED,
                                     reproduction_number_floor=COMPARATOR_R_FLOOR, initial_reproduction_number)
                push!(starts, z[1:4])
            end
        end
        fit, runs = fit_model(f, decode, starts; iterations=COMPARATOR_ITERATIONS)
        # Keep the best of these three feasible points even if the optimizer loses likelihood.
        point = argmin(f, (fit.z, starts[1], starts[2]))
        diagnostics = Dict("original_log_likelihood" => reference,
                           "opening_grid_gain" => grid_best.training_delta,
                           "selected_log_likelihood" => -f(point),
                           "start_diagnostics" => comparator_start_diagnostics(runs))
        return (; point, diagnostics)
    end
    dispersion = [unbound(log(original.shape), log.(JAPAN_SHAPE_BOUNDS)...),
                  unbound(log(original.concentration), log.(KAPPA_BOUNDS)...)]
    original_point = vcat(reduce(vcat, [encode_local(nuisance, lower) for nuisance in original.locals]), dispersion)
    assembled_point = vcat(reduce(vcat, [result.point for result in results]), dispersion)
    diagnostics = Dict(row.id => result.diagnostics for (row, result) in zip(training, results))
    return (; starts=[original_point, assembled_point], diagnostics)
end

function comparator_constant_training_score(training, saved)
    fit = comparator_saved_constant(training, saved)
    return sum(zip(training, fit.locals)) do (row, nuisance)
        prediction = comparator_renewal_predictions(row, fit, nuisance, saved["converged"])
        sum(prediction.logmasses)
    end
end

function comparator_saved_calendar(panel, splits, saved)
    predictions = map(panel) do row
        country = saved[Geo.is_japan(row.id) ? "Japan" : "US"]
        comparator_calendar_predictions(row, country["coefficients"][row.id],
                                        country["dispersion"], country["converged"])
    end
    for (country, japan) in (("Japan", true), ("US", false))
        indices = findall(row -> Geo.is_japan(row.id) == japan, panel)
        score = comparator_training_score(predictions[indices], splits[indices])
        isapprox(score, -saved[country]["objective"]; atol=COMPARATOR_SCORE_TOLERANCE, rtol=0) ||
            error("Reconstructed calendar training likelihood for $country disagrees with the saved fit")
    end
    return predictions
end

function write_constant_refit_rows(scores, weekly, panel, y, splits, original, refit, calendar, resolved)
    for (row, split, old, new, base) in zip(panel, splits, original, refit, calendar)
        baseline = sum(base.logmasses[split.held])
        original_delta = sum(old.logmasses[split.held]) - baseline
        delta = new.converged && base.converged ? sum(new.logmasses[split.held]) - baseline : ""
        csv(scores, y, row.id, length(split.held), base.converged ? baseline : "",
            old.converged && base.converged ? original_delta : "", delta, new.converged, resolved)
        for i in eachindex(row.weeks)
            count, denominator = comparator_observation(row.observations[i])
            csv(weekly, y, row.id, row.rows[i]["week_start"], i in split.held,
                count, denominator, base.means[i], old.means[i], new.means[i])
        end
    end
end

function comparator_refit_constant_year(panel, model, y, source)
    lower = training_local_lower_bounds(COMPARATOR_R_FLOOR)
    splits = [comparator_fold(row, y) for row in model]
    training = [comparator_training_row(row, split.kept) for (row, split) in zip(model, splits)]
    saved = source["folds"][string(y)]
    original = comparator_saved_constant(model, saved["constant"])
    starts, local_diagnostics = comparator_constant_start(training, original, lower)
    refit = comparator_renewal_fit(panel, splits, "constant"; starts)
    original_predictions = [comparator_renewal_predictions(row, original, nuisance, saved["constant"]["converged"])
                            for (row, nuisance) in zip(model, original.locals)]
    original_score = comparator_training_score(original_predictions, splits)
    isapprox(original_score, -saved["constant"]["objective"]; rtol=0, atol=COMPARATOR_SCORE_TOLERANCE) ||
        error("Reconstructed constant training likelihood for $y disagrees with the saved fit")

    # These endpoints may have seen the target year. Evaluate them only after fitting.
    other_scores = Dict(string(other) => comparator_constant_training_score(training,
                        source["folds"][string(other)]["constant"]) for other in COMPARATOR_YEARS if other != y)
    opening_gains = Dict(map(zip(training, refit.fit.locals)) do (row, nuisance)
        candidates = comparator_opening_candidates(row, refit.fit, nuisance, lower).candidates
        row.id => maximum(candidate.training_delta for candidate in candidates)
    end)
    best_checked = max(original_score, maximum(values(other_scores)))
    resolved = refit.fits["converged"] &&
               refit.fit.score + COMPARATOR_SCORE_TOLERANCE >= best_checked &&
               maximum(values(opening_gains)) <= COMPARATOR_SCORE_TOLERANCE
    diagnostics = refit.fits
    diagnostics["local_searches"] = local_diagnostics
    diagnostics["original_log_likelihood"] = original_score
    diagnostics["other_estimate_training_log_likelihoods"] = other_scores
    diagnostics["refit_opening_grid_gains"] = opening_gains
    diagnostics["training_check_passed"] = resolved

    calendar = comparator_saved_calendar(panel, splits, saved["calendar_regression"])
    return (; splits, original_predictions, refit_predictions=refit.predictions, calendar, diagnostics, resolved)
end

function run_constant_comparator_refits(files::RetainedObservationFiles, weather_path, source_path, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    source = TOML.parsefile(source_path)
    inputs = fit_observations(files, "baseline", IDS; tuning=true)
    panel, _ = build_pilot_panel(inputs, Geo.read_weather(weather_path), 0, IDS; tuning=true)
    lower = training_local_lower_bounds(COMPARATOR_R_FLOOR)
    settings = Dict(inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
                    "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
                    "locations" => collect(IDS), "screen" => "baseline", "lag_days" => 0,
                    "daily_waning" => COMPARATOR_WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
                    "prehistory_days" => HISTORY_DAYS, "local_lower_bounds" => lower, "local_upper_bounds" => LOCAL_UPPER,
                    "japan_law" => "NB2 with site exposure", "pcr_law" => "beta binomial conditional on reported tests",
                    "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
                    "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
                    "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass)
    all(get(source, key, nothing) == value for (key, value) in settings) ||
        error("Inputs or model settings do not match the comparator run")
    record = Dict{String,Any}(
        settings..., "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_run_sha256" => digest(source_path), "source_commit" => source["commit"],
        "variant" => "constant", "held_years" => collect(CONSTANT_REFIT_YEARS),
        "fold_rule" => "Native week midpoint year; all other retained weeks fitted jointly",
        "original_comparison_years" => collect(COMPARATOR_YEARS),
        "joint_start_rule" => "Original estimate and estimates independently searched by location at original dispersion",
        "local_initial_reproduction_numbers" => collect(CONSTANT_LOCAL_R_STARTS),
        "susceptible_share_of_noninfected_shifts" => collect(OPENING_SUSCEPTIBILITY_SHIFTS),
        "log_prehistory_shifts" => collect(OPENING_LOG_PREHISTORY_SHIFTS),
        "renewal_iteration_limit" => COMPARATOR_ITERATIONS, "seed" => SEED, "threads" => Threads.nthreads(),
        "saturated_transform_restart_limits" => collect(COMPARATOR_RESTART_LIMITS),
        "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE, "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
        "training_log_likelihood_tolerance" => COMPARATOR_SCORE_TOLERANCE,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
    )
    fit_records = record["folds"] = Dict{String,Any}()
    model = training_fit_panel(panel, "constant")
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "constant_refits"))
        open(joinpath(result, "scores.csv"), "w") do scores
            open(joinpath(result, "weekly.csv"), "w") do weekly
                csv(scores, "omitted_year", "location_id", "weeks", "calendar_log_score",
                    "original_minus_calendar", "refit_minus_calendar", "refit_converged", "training_check_passed")
                csv(weekly, "omitted_year", "location_id", "week_start", "omitted",
                    "count", "denominator", "calendar_count", "original_count", "refit_count")
                for y in CONSTANT_REFIT_YEARS
                    comparison = comparator_refit_constant_year(panel, model, y, source)
                    fit_records[string(y)] = comparison.diagnostics
                    write_constant_refit_rows(scores, weekly, panel, y, comparison.splits,
                                              comparison.original_predictions, comparison.refit_predictions,
                                              comparison.calendar, comparison.resolved)
                    gain = -comparison.diagnostics["objective"] - comparison.diagnostics["original_log_likelihood"]
                    println(y, " training log likelihood gain=", gain,
                            " training check passed=", comparison.resolved)
                    flush(stdout)
                end
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

function run_simple_comparator_cv(files::RetainedObservationFiles, weather_path, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    inputs = fit_observations(files, "baseline", IDS; tuning=true)
    panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather_path), 0, IDS; tuning=true)
    years = COMPARATOR_YEARS
    splits = Dict(y => [comparator_fold(row, y) for row in panel] for y in years)
    all(sum(length(splits[y][i].held) for y in years) == length(panel[i].weeks) for i in eachindex(panel)) ||
        error("Fold years must partition the eligible weeks")
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale), "lag_days" => 0,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "locations" => collect(IDS), "screen" => "baseline", "held_years" => collect(years),
        "fold_rule" => "Native week midpoint year; all other retained weeks fitted jointly",
        "japan_law" => "NB2 with site exposure", "pcr_law" => "beta binomial conditional on reported tests",
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "daily_waning" => COMPARATOR_WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "local_lower_bounds" => training_local_lower_bounds(COMPARATOR_R_FLOOR),
        "local_upper_bounds" => LOCAL_UPPER, "coefficient_guard" => CLIMATE_GUARD,
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "harmonic_origin" => string(SEASONAL_ORIGIN), "harmonic_period_days" => SEASONAL_PERIOD_DAYS,
        "renewal_start_grid" => [Dict("initial_reproduction_number" => reproduction, "starts" => count)
                                 for (reproduction, count) in COMPARATOR_START_GRID],
        "renewal_iteration_limit" => COMPARATOR_ITERATIONS,
        "saturated_transform_restart_limits" => collect(COMPARATOR_RESTART_LIMITS),
        "calendar_starts" => CALENDAR_STARTS, "calendar_jitter" => CALENDAR_JITTER,
        "calendar_iteration_limit" => CALENDAR_ITERATIONS,
        "calendar_initial_dispersion" => Dict("Japan" => 15.0, "US" => 350.0),
        "calendar_dispersion_bounds" => collect(CALENDAR_DISPERSION_BOUNDS),
        "calendar_phase" => "(day of year of the week midpoint - 0.5) / days in the midpoint year",
        "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE, "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
        "seed" => SEED, "threads" => Threads.nthreads(),
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
    )
    fit_records = record["folds"] = Dict{String,Any}()
    fitted = Dict(variant => Dict{Int,Any}() for variant in ("calendar_regression", COMPARATOR_VARIANTS...))
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "comparator"))
        open(joinpath(result, "scores.csv"), "w") do scores
            open(joinpath(result, "weekly.csv"), "w") do weekly
                csv(scores, "variant", "omitted_year", "location_id", "weeks", "converged", "log_score")
                csv(weekly, "variant", "omitted_year", "location_id", "week_start",
                    "converged", "count", "denominator", "predicted_count")
                for y in years
                    fold_records = fit_records[string(y)] = Dict{String,Any}()
                    calendar = comparator_calendar_fit(panel, splits[y])
                    fitted["calendar_regression"][y] = calendar.predictions
                    fold_records["calendar_regression"] = calendar.fits
                    write_comparator_scores(scores, weekly, panel, "calendar_regression", y, splits[y], calendar.predictions)
                    constant = annual = nothing
                    for variant in COMPARATOR_VARIANTS
                        parent = variant == "no_climate" ? annual : constant
                        arm = comparator_renewal_fit(panel, splits[y], variant, parent)
                        variant == "constant" && (constant = arm.fit)
                        variant == "annual_harmonics" && (annual = arm.fit)
                        fitted[variant][y] = arm.predictions
                        fold_records[variant] = arm.fits
                        write_comparator_scores(scores, weekly, panel, variant, y, splits[y], arm.predictions)
                        println(y, " ", variant, " converged=", arm.fits["converged"],
                                " restarts=", arm.fits["saturated_transform_restarts"],
                                " max gradient=", arm.fits["gradient_maximum"])
                        flush(stdout)
                    end
                end
            end
        end
        open(io -> write_comparator_fold_comparison(io, years, splits, fitted),
             joinpath(result, "fold_comparison.csv"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    mode = isempty(ARGS) ? "" : first(ARGS)
    replay = mode in ("--opening-sensitivity", "--constant-refits")
    files, args = fit_observation_args(replay ? ARGS[2:end] : ARGS; tuning=true)
    files isa RetainedObservationFiles && length(args) == (replay ? 3 : 2) ||
        error("usage: m12_simple_comparator_cv.jl [--opening-sensitivity | --constant-refits] --retained-observations DEMOGRAPHY TRAINING_CSV 2017_CSV WEATHER [SOURCE_RUN_TOML] NEW_OUTPUT")
    BLAS.set_num_threads(1)
    if mode == "--opening-sensitivity"
        run_comparator_opening_sensitivity(files, args...)
    elseif mode == "--constant-refits"
        run_constant_comparator_refits(files, args...)
    else
        run_simple_comparator_cv(files, args...)
    end
end
