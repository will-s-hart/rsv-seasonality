#!/usr/bin/env julia
# M7 C1 sensitivity. Fit on 2013–2016 and score only complete 2017 weeks.
include("pilot_tuning_score.jl")
include("pilot_target_calibration.jl")

const C1_FOLDS = ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
const C1_FROZEN = joinpath(ROOT, "configs", "frozen")
const C1_PINS = joinpath(ROOT, "data", "pilots", "m5-blind", "fits")
const C1_LOWER_FLOOR = 0.5
const C1_DISTINCT_GAP = 1.0
const C1_TRAINING_TOLERANCE = 0.01

c1_dispersion(parameters) = (shape=parameters["japan_nb2_shape"],
                             concentration=parameters["pcr_concentration"])

function c1_pin(fold, model)
    directory = joinpath(C1_PINS, fold, model)
    configuration = read_training_fit_configuration(joinpath(C1_FROZEN, "$model-$fold.toml"))
    saved = read_pilot_tuning_fit(directory; expected_config=configuration)
    pins = Dict("run_sha256" => digest(joinpath(directory, "run.toml")),
                "parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
                "configuration_sha256" => configuration.sha256)
    return (; saved..., pins)
end

function c1_local_parameters(parameters)
    history = parameters["daily_prehistory_fraction"]
    opening = parameters["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
    return [parameters["log_intercept"], opening, log(history), log(parameters["reporting_scale"])]
end

function c1_distinct_candidates(candidates)
    kept = eltype(candidates)[]
    for candidate in sort(candidates; by=c -> c.score, rev=true)
        all(c -> c.score - candidate.score > C1_DISTINCT_GAP, kept) && push!(kept, candidate)
    end
    return kept
end

function c1_location_candidates(row, harmonic_pins, anchor)
    # Each pinned harmonic is location-specific. Score the local parameters at
    # the same dispersion so this comparison does not select a dispersion.
    local_row = (; row..., weights=1:4)
    candidates = map(filter(fold -> haskey(harmonic_pins[fold].parameters["locations"], row.id),
                            collect(C1_FOLDS))) do source
        parameters = harmonic_pins[source].parameters["locations"][row.id]
        weights, nuisance = parameters["weights"], c1_local_parameters(parameters)
        score = training_location_loglikelihood(local_row, weights, nuisance, true,
                                                anchor.shape, anchor.concentration; waning=WANING)
        return (; source, weights, nuisance, score)
    end
    return c1_distinct_candidates(candidates)
end

function c1_encode(weights, locals, dispersion, floor)
    lower = training_local_lower_bounds(floor)
    return vcat(weights, reduce(vcat, [encode_local(p, lower) for p in locals]),
                unbound(log(dispersion.shape), log.(JAPAN_SHAPE_BOUNDS)...),
                unbound(log(dispersion.concentration), log.(KAPPA_BOUNDS)...))
end

function c1_warm_starts(combinations, anchor, floor)
    return [c1_encode(reduce(vcat, [c.weights for c in combination]),
                      [c.nuisance for c in combination], anchor, floor) for combination in combinations]
end

function fit_renewal_starts(directory, panel, record, floor, warm, sources; variant, seed,
                            iterations, seeded_starts)
    started_at = now(UTC)
    nweights = training_weight_count(panel)
    decode = training_decoder(nweights, length(panel), true, true; reproduction_number_floor=floor)
    objective(z) = training_objective(panel, decode(z), true)
    initial = training_starts(panel, nweights, true, true; starts=seeded_starts, seed,
                              reproduction_number_floor=floor)
    append!(initial, warm)
    initial_scores = [-objective(z) for z in initial]
    println(record["fold"], "/", basename(directory), " starting ", length(initial), " optimisations")
    flush(stdout)
    fit, runs = fit_model(objective, decode, initial; iterations)
    fit.score >= maximum(initial_scores) - 1e-6 || error("selected fit lost training likelihood from a start")

    fit_record = merge(record, Dict(
        "variant" => variant, "training_only" => true,
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
        "starts" => length(initial), "seeded_starts" => seeded_starts, "seed" => seed,
        "maximum_iterations" => iterations, "warm_start_sources" => sources,
        "initial_log_likelihoods" => initial_scores))
    total = write_training_fit(mkdir(directory), panel, fit, runs, fit_record; reproduction_number_floor=floor)
    isapprox(total, fit.score; atol=1e-6, rtol=0) || error("training likelihood and optimizer disagree")
    println(record["fold"], "/", basename(directory), " training log likelihood = ", total,
            ", maximum gradient = ", fit.gradient_maximum,
            ", converged = ", fit_record["selected_fit"]["converged"])
    flush(stdout)
    return (; fit..., converged=fit_record["selected_fit"]["converged"])
end

function c1_fit(directory, panel, pin, record, floor, warm, sources; seeded_starts)
    variant, seed, iterations = (pin.fit_record[k] for k in ("variant", "seed", "maximum_iterations"))
    return fit_renewal_starts(directory, panel, record, floor, warm, sources;
                              variant, seed, iterations, seeded_starts)
end

c1_models(observations::AbstractVector{<:JapanObservation}, means, dispersion) =
    NB2.(means, dispersion.shape)

c1_models(observations::AbstractVector{<:USObservation}, means, dispersion) =
    BetaBinomialPositivity.(conditional_test_positivity.(means, [o.denominator.tests for o in observations]),
                           dispersion.concentration)

c1_adjust(models::AbstractVector{<:NB2}, log_multiplier) = scale_observation.(models, exp(log_multiplier))
c1_adjust(models::AbstractVector{<:BetaBinomialPositivity}, log_multiplier) =
    scale_beta_binomial_odds.(models, log_multiplier)

function c1_calibrate(config, observations, models)
    log_bounds = Tuple(config["log_bounds"])
    score_atol = config["score_atol"]
    try
        fit = PilotTargetCalibration.fit_multiplier(observations, models; log_bounds, score_atol)
        diagnostics = Dict{String,Any}(string(key) => value for (key, value) in pairs(fit))
        diagnostics["available"] = true
        return diagnostics
    catch failure
        failure isa ArgumentError || rethrow()
        return Dict("available" => false, "failure" => failure.msg)
    end
end

function c1_score!(io, fold, arm, saved, panel, target, anchors, calibration)
    (; fit_record, parameters) = saved
    target_diagnostics = Dict{String,Any}()
    for row in training_fit_panel(panel, fit_record["variant"])
        is_target = row.id == target
        donor = is_target ? only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target),
                                        fit_record["locations"])) : row.id
        prediction = fixed_fit_predictions(row, parameters, fit_record; fitted_location=donor)
        population_balance_error(prediction.trajectory, row.demo) < 1e-10 || error("population balance failed")
        train = findall(r -> r["strict_period"] == "train", row.rows)
        tune = findall(r -> r["strict_period"] == "tune", row.rows)
        length(train) == (Geo.is_japan(row.id) ? 207 : 208) && length(tune) == 52 ||
            error("unexpected training or tuning week count")
        for (label, dispersion) in pairs((; own=c1_dispersion(parameters), anchors...))
            models = c1_models(row.observations, prediction.means, dispersion)
            score = total_loglikelihood(row.observations[tune], models[tune])
            csv(io, fold, arm, row.id, is_target ? "blind" : "retained", label, length(tune), score)
            is_target || continue
            # Fit the reporting multiplier at the dispersion used to score,
            # holding the donor's trajectory fixed at every anchor.
            fit = c1_calibrate(calibration, row.observations[train], models[train])
            target_diagnostics[string(label)] = fit
            calibrated = if fit["available"]
                adjusted = c1_adjust(models[tune], fit["log_multiplier"])
                total_loglikelihood(row.observations[tune], adjusted)
            else
                ""
            end
            csv(io, fold, arm, row.id, "calibrated", label, length(tune), calibrated)
        end
    end
    return target_diagnostics
end

function c1_fold(fold, directory, demography, exports, weather, harmonic_pins, linear_pin, record)
    pin = harmonic_pins[fold]
    screen, lag, locations = (pin.fit_record[key] for key in ("screen", "lag_days", "locations"))
    pin.fit_record["history_max"] == HISTORY_MAX || error("C1 needs the frozen opening prehistory cap")
    inputs = fit_observations(RetainedObservationFiles(demography, joinpath(exports, fold, "training.csv"), nothing),
                              screen, locations)
    check_tuning_training_input(pin.fit_record, inputs.digests)
    panel, ref = build_pilot_panel(inputs, weather, lag, locations)
    harmonic = training_fit_panel(panel, "no_climate")
    anchor = c1_dispersion(harmonic_pins["temporal"].parameters)
    candidates = [c1_location_candidates(row, harmonic_pins, anchor) for row in harmonic]
    combinations = vec(collect(Iterators.product(candidates...)))
    sources = [join((c.source for c in combination), "+") for combination in combinations]
    fold_record = merge(record, inputs.digests, Dict(
        "fold" => fold, "locations" => locations, "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "harmonic_candidates" => Dict(row.id => [Dict("source" => c.source, "log_likelihood" => c.score)
                                                for c in local_candidates]
                                      for (row, local_candidates) in zip(harmonic, candidates)),
        "candidate_score_gap" => C1_DISTINCT_GAP, "lower_floor_training_tolerance" => C1_TRAINING_TOLERANCE))
    mkdir(directory)
    floor = DEFAULT_REPRODUCTION_NUMBER_FLOOR
    warm = c1_warm_starts(combinations, anchor, floor)
    first_fit = c1_fit(joinpath(directory, "harmonic-1.05"), harmonic, pin, fold_record, floor, warm,
                       sources; seeded_starts=0)
    warm = c1_warm_starts(combinations, anchor, C1_LOWER_FLOOR)
    push!(warm, c1_encode(first_fit.weights, first_fit.locals, first_fit, C1_LOWER_FLOOR))
    second_fit = c1_fit(joinpath(directory, "harmonic-0.5"), harmonic, pin, fold_record, C1_LOWER_FLOOR,
                        warm, [sources; "harmonic-1.05 endpoint"]; seeded_starts=24)
    second_fit.score >= first_fit.score - C1_TRAINING_TOLERANCE ||
        error("$fold lower-floor fit lost more than 0.01 training log units")
    arms = ["harmonic-1.05", "harmonic-0.5"]
    if fold == "temporal"
        check_tuning_training_input(linear_pin.fit_record, inputs.digests)
        p = linear_pin.parameters
        warm = [c1_encode(p["weights"], [c1_local_parameters(p["locations"][id]) for id in locations],
                          c1_dispersion(p), C1_LOWER_FLOOR)]
        c1_fit(joinpath(directory, "linear-0.5"), training_fit_panel(panel, "linear"), linear_pin,
               fold_record, C1_LOWER_FLOOR, warm, ["pinned temporal linear"]; seeded_starts=8)
        push!(arms, "linear-0.5")
    end

    # The temporal export supplies all targets for scoring, after the fold
    # fits are fixed. The retained training observations must match exactly.
    scoring = fit_observations(RetainedObservationFiles(demography, joinpath(exports, "temporal", "training.csv"),
                               joinpath(exports, "temporal", "tuning.csv")), screen, IDS; tuning=true)
    filter(r -> r["strict_period"] == "train" && r["location_id"] in locations, scoring.rows) == inputs.rows ||
        error("retained training rows differ from scoring input")
    tuning_panel, _ = build_pilot_panel(scoring, weather, lag, IDS; tuning=true, ref)
    target = fold == "temporal" ? "none" : only(setdiff(IDS, locations))
    calibration = if target == "none"
        nothing
    else
        config = read_pilot_run_config(joinpath(C1_FROZEN, "calibration-$(fold[6:end]).toml"),
                                      (target=String, screen=String, log_bounds=Vector, score_atol=Real))
        config.config["target"] == target && config.config["screen"] == screen ||
            error("calibration target or screen differs from the fold")
        fold_record["calibration_configuration"] = config.config
        fold_record["calibration_configuration_sha256"] = config.sha256
        config.config
    end
    anchors = (common_harmonic=anchor, common_linear=c1_dispersion(linear_pin.parameters))
    diagnostics = Dict{String,Any}()
    open(joinpath(directory, "scores.csv"), "w") do io
        csv(io, "fold", "arm", "location_id", "mode", "dispersion", "weeks", "log_score")
        for arm in arms
            saved = read_pilot_tuning_fit(joinpath(directory, arm))
            diagnostics[arm] = c1_score!(io, fold, arm, saved, tuning_panel, target, anchors, calibration)
        end
        if fold == "temporal"
            c1_score!(io, fold, "pinned-harmonic", pin, tuning_panel, target, anchors, calibration)
            c1_score!(io, fold, "pinned-linear", linear_pin, tuning_panel, target, anchors, calibration)
        end
    end
    fold_record["target"] = target
    fold_record["target_calibration"] = diagnostics
    fold_record["tuning_bounds"] = string.([first(TUNING_PERIOD), last(TUNING_PERIOD)])
    fold_record["scoring_observation_digests"] = scoring.digests
    fold_record["scoring_demography_sha256"] = Dict(row.id => row.demography_sha256 for row in tuning_panel)
    fold_record["pinned_temporal_harmonic_dispersion"] = Dict(string(k) => v for (k, v) in pairs(anchor))
    fold_record["pinned_temporal_linear_dispersion"] =
        Dict(string(k) => v for (k, v) in pairs(anchors.common_linear))
    fold_record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, fold_record; sorted=true), joinpath(directory, "run.toml"), "w")
end

function run_c1_refits(demography, exports, weather_path, output, folds=C1_FOLDS)
    ispath(output) && throw(ArgumentError("choose a new C1 output directory"))
    !isempty(folds) && all(in(C1_FOLDS), folds) && allunique(folds) ||
        throw(ArgumentError("supply distinct C1 folds"))
    started_at = now(UTC)
    harmonic_pins = Dict(fold => c1_pin(fold, "harmonic") for fold in C1_FOLDS)
    linear_pin = c1_pin("temporal", "linear")
    weather = Geo.read_weather(weather_path)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "started_at_utc" => started_at, "synthetic" => false, "sensitivity" => "M7 C1",
        "pinned_harmonics" => Dict(fold => pin.pins for (fold, pin) in harmonic_pins),
        "pinned_linear" => linear_pin.pins, "weather_sha256" => Geo.REGIONAL_SHA)
    for key in ("daily_waning", "daily_importation_fraction", "history_max", "lag_days", "japan_law",
                "pcr_law", "screen", "training_bounds", "generation_mass", "recovery_mass", "japan_delay_mass",
                "us_delay_mass", "prehistory_days", "optimizer", "gradient_tolerance", "local_upper_bounds",
                "japan_shape_bounds", "pcr_concentration_bounds", "pcr_background")
        record[key] = harmonic_pins["temporal"].fit_record[key]
    end
    record["threads"] = Threads.nthreads()
    record["harmonic_origin"] = string(SEASONAL_ORIGIN)
    record["harmonic_period_days"] = SEASONAL_PERIOD_DAYS
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "refits"))
        for fold in folds
            c1_fold(fold, joinpath(result, fold), demography, exports, weather, harmonic_pins, linear_pin, record)
        end
        record["folds"] = collect(folds)
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) >= 4 ||
        error("usage: pilot_c1_harmonic_refits.jl DEMOGRAPHY OBSERVATION_EXPORTS WEATHER NEW_OUTPUT [FOLD ...]")
    BLAS.set_num_threads(1)
    run_c1_refits(ARGS[1:4]..., length(ARGS) == 4 ? C1_FOLDS : ARGS[5:end])
end
