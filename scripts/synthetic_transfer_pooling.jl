#!/usr/bin/env julia
# M4 sensitivity on constructed weather and observations through 2017 only.
include("synthetic_linear_promotion.jl")
include("pilot_target_calibration.jl")

const TRANSFER_MODELS = ("harmonic", "linear", "shared", "mixed", "donor")
const FOLD_NAMES = Dict(zip(IDS, ("hokkaido", "okinawa", "hhs1", "hhs5")))
const TEACHER = [-1.2 -0.35 -1.1  0.24
                  0.45 1.0  -1.6  0.20
                 -0.3  0.8  -0.3 -0.10
                  0.9 -0.6   0.15 -0.08]
const COUNTRY_SHIFT = [0.055, -0.05, 0.04, 0.03]

function transfer_draw(scenario, draw)
    scenario in ("shared", "mixed") && draw in 1:99 || throw(ArgumentError("invalid scenario or draw"))
    weather_seed = 2026121801  # repeat observation draws on a fixed weather history
    observation_seed = 2026121800 + draw + (scenario == "shared" ? 100 : 200)
    fixture = linear_fixture(weather_seed)
    shift = scenario == "shared" ? zero(COUNTRY_SHIFT) : COUNTRY_SHIFT
    weights = vcat(vec(TEACHER), shift)
    teacher = training_fit_panel(fixture.panel, "country_mixed_neural";
                                 hidden_units=4, reference=fixture.reference)
    generated = map(enumerate(teacher)) do (i, row)
        location = Illustration.LOCATIONS[i]
        scale = location.ascertainment / (Geo.is_japan(row.id) ? SYNTHETIC_SITES[i] : 1)
        nuisance = [location.intercept, 0.45, log(1e-5), log(scale)]
        means, trajectory = fit_expected_reports(row, weights, nuisance, true)
        @assert population_balance_error(trajectory, row.demo) < 1e-10
        forcing = weather_contribution(row, "country_mixed_neural", weights, eachindex(row.days))
        design = map(row.weeks, row.observations, means) do week, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(week)], exposure, expected)
        end
        (; forcing, design, means)
    end
    design = reduce(vcat, getproperty.(generated, :design))
    sample = only(draw_pilot_recovery_observations(observation_seed, design;
                  japan_shape=15, pcr_concentration=350, replicates=1))
    panel = map(fixture.panel) do row
        observations = [w.observation for w in sample if w.location_id == row.id]
        (; row..., observations, constants=synthetic_mass_constant.(observations))
    end
    return (; panel, generated, weather_seed, observation_seed, weights)
end

# Re-standardising the fixture cancels its original affine transformation.
# All networks, including the donor-only network, use this same three-site reference.
function transfer_fold(panel, target)
    ids = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), ids))
    pool = reduce(hcat, [r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)]
                         for r in panel if r.id in ids])
    centre = mean(pool; dims=2)
    scale = std(pool; dims=2, corrected=false)
    rows = map(panel) do row
        z = (row.standardised_weather .- centre) ./ scale
        (; row..., standardised_weather=z, features=z)
    end
    retained = filter(row -> row.id in ids, rows)
    return (; donor, retained, target=only(filter(row -> row.id == target, rows)),
            reference=(pool .- centre) ./ scale)
end

function transfer_settings(target, model)
    model in TRANSFER_MODELS || throw(ArgumentError("unknown transfer model"))
    name = FOLD_NAMES[target]
    base = model == "harmonic" ? "harmonic" : "linear"
    path = joinpath(ROOT, "configs", "frozen", "$base-hold-$name.toml")
    config = read_training_fit_configuration(path)
    c = config.config
    @assert c["locations"] == collect(Geo.retained_locations(target))
    @assert c["variant"] == (base == "linear" ? "linear" : "no_climate")
    @assert c["history_max"] == HISTORY_MAX == 0.02 && c["lag_days"] == 0 && c["screen"] == "baseline"
    @assert c["japan_law"] == "nb2_offset" && c["pcr_law"] == "beta_binomial"
    variant = model == "mixed" ? "country_mixed_neural" :
              model in ("shared", "donor") ? "shared_neural" : c["variant"]
    width = variant in NEURAL_VARIANTS ? 4 : nothing
    return (; config, variant, width, l2=isnothing(width) ? 0.0 : 0.1, deviation=model == "mixed" ? 0.4 : 0.0)
end

function transfer_fit(fold, model)
    settings = transfer_settings(fold.target.id, model)
    (; config, variant, width, l2, deviation) = settings
    c = config.config
    rows = model == "donor" ? filter(r -> r.id == fold.donor, fold.retained) : fold.retained
    training = training_fit_panel(recovery_training_row.(rows), variant;
                                  hidden_units=width, reference=fold.reference)
    fit, runs = unrestricted_training_fit(training, c["japan_law"], c["pcr_law"];
        starts=c["starts"], iterations=c["maximum_iterations"], seed=c["seed"],
        l2_penalty=l2, deviation_l2_penalty=deviation)
    full = training_fit_panel(rows, variant; hidden_units=width, reference=fold.reference)
    scores = recovery_scores(full, fit, variant)
    penalty = fit_penalty(fit.weights, first(training).features, l2, deviation)
    @assert isapprox(sum(s.training_log_likelihood for s in scores) - penalty, fit.score; atol=1e-6, rtol=0)
    donor_index = only(findall(r -> r.id == fold.donor, full))
    donor = full[donor_index]
    diagnostics = Dict("model" => model, "variant" => variant, "training_locations" => [r.id for r in rows],
        "base_configuration" => c, "base_sha256" => config.sha256, "hidden_units" => something(width, 0),
        "l2" => l2, "deviation_l2" => deviation, "objective" => -fit.score,
        "gradient_maximum" => fit.gradient_maximum, "weights" => fit.weights, "locals" => fit.locals,
        "training_weeks" => sum(s.training_weeks for s in scores),
        "starts" => [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum,
                          "iterations" => r.iterations) for r in runs])
    return (; settings, diagnostics, fit, donor, nuisance=fit.locals[donor_index],
            donor_score=scores[donor_index].tuning_log_score)
end

function target_predictions(fold, result)
    (; settings, fit, donor, nuisance) = result
    @assert donor.id == fold.donor && donor.days == fold.target.days
    # The same-country donor and target have identical native calendars. Reuse
    # the donor's harmonic coefficient indices, or the shared or signed readout.
    target = fold.target
    features = if settings.variant == "no_climate"
        donor.features
    elseif settings.variant == "linear"
        target.standardised_weather
    else
        shared = SharedNeuralWeather(target.standardised_weather, fold.reference)
        settings.variant == "country_mixed_neural" ?
            CountryMixedNeuralWeather(shared, Geo.is_japan(target.id) ? 1 : -1) : shared
    end
    row = (; target..., features, weights=donor.weights)
    means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
    @assert population_balance_error(trajectory, row.demo) < 1e-10
    coefficients, matrix = model_features(fit.weights[row.weights], features)
    forcing = matrix' * coefficients
    if Geo.is_japan(row.id)
        models = NB2.(means, fit.shape)
    else
        tests = [o.denominator.tests for o in row.observations]
        models = BetaBinomialPositivity.(conditional_test_positivity.(means, tests), fit.concentration)
    end
    return (; models, means, forcing)
end

function target_scores(target, models, calibration)
    train = findall(r -> r["strict_period"] == "train", target.rows)
    tune = findall(r -> r["strict_period"] == "tune", target.rows)
    @assert length(train) == (Geo.is_japan(target.id) ? 207 : 208) && length(tune) == 52
    obs = target.observations
    blind = total_loglikelihood(obs[tune], models[tune])
    log_bounds = Tuple(calibration["log_bounds"])
    score_atol = calibration["score_atol"]
    fitted = try
        PilotTargetCalibration.fit_multiplier(obs[train], models[train]; log_bounds, score_atol)
    catch err
        # No eligible calibration for an NB2 root outside the open bracket.
        err isa ArgumentError && Geo.is_japan(target.id) &&
            err.msg == "the calibration score root lies outside the open log-scale bounds" || rethrow()
        return (; blind, calibrated=missing, log_multiplier=missing, gap=missing)
    end
    log_multiplier = fitted.log_multiplier
    adjusted = Geo.is_japan(target.id) ? scale_observation.(models, exp(log_multiplier)) :
               scale_beta_binomial_odds.(models, log_multiplier)
    @assert isapprox(fitted.log_likelihood, total_loglikelihood(obs[train], adjusted[train]); atol=score_atol, rtol=0)
    @assert fitted.log_likelihood + score_atol >= total_loglikelihood(obs[train], models[train])
    gap = hasproperty(fitted, :log_likelihood_upper_bound) ?
        fitted.log_likelihood_upper_bound - fitted.log_likelihood : 0.0
    @assert 0 <= gap <= score_atol
    return (; blind, calibrated=total_loglikelihood(obs[tune], adjusted[tune]), log_multiplier, gap)
end

function transfer_run(output, scenario, draw, target)
    dest = joinpath(output, "$scenario-$draw", target)
    ispath(dest) && error("choose a fresh fold directory")
    started = now(UTC)
    sample = transfer_draw(scenario, draw)
    fold = transfer_fold(sample.panel, target)
    truth = sample.generated[only(findall(==(target), IDS))]
    calibration_path = joinpath(ROOT, "configs", "frozen", "calibration-$(FOLD_NAMES[target]).toml")
    calibration = TOML.parsefile(calibration_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    tune = findall(w -> w["strict_period"] == "tune", fold.target.rows)
    days = reduce(vcat, fold.target.weeks[tune])
    results = map(TRANSFER_MODELS) do model
        result = transfer_fit(fold, model)
        pred = target_predictions(fold, result)
        scores = target_scores(fold.target, pred.models, calibration)
        rmse = centered_response_rmse(pred.forcing[days], truth.forcing[days])
        weekly_rmse = centered_response_rmse(log.(pred.means[tune]), log.(truth.means[tune]))
        gradient = result.fit.gradient_maximum
        starts = sort([r["objective"] for r in result.diagnostics["starts"]])
        dispersion = Geo.is_japan(target) ? result.fit.shape : result.fit.concentration
        row = (; scenario, draw, target, donor=fold.donor, model, gradient, spread=starts[3]-starts[1],
                passed=gradient <= NULL_REFIT_GRADIENT, dispersion, donor_score=result.donor_score,
                scores..., rmse, weekly_rmse)
        println(now(UTC), " ", (scenario, draw, target, model), " ", (gradient, scores.blind, scores.calibrated, rmse))
        flush(stdout)
        (; row, diagnostics=result.diagnostics)
    end
    mkpath(dest)
    file = joinpath(dest, "scores.csv")
    open(file, "w") do io
        csv(io, keys(first(results).row)...)
        foreach(r -> csv(io, values(r.row)...), results)
    end
    archived = !ispath(joinpath(ROOT, ".git"))
    record = Dict("synthetic" => true, "scenario" => scenario, "draw" => draw, "target" => target,
        "donor" => fold.donor, "commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "scripts_sha256" => Dict(f => digest(joinpath(@__DIR__, f)) for f in
            (basename(@__FILE__), "synthetic_linear_promotion.jl", "synthetic_two_country.jl",
             "pilot_recovery_observations.jl", "pilot_training_fit.jl", "pilot_training_profile.jl",
             "pilot_target_calibration.jl")), "scores_sha256" => digest(file),
        "weather_seed" => sample.weather_seed, "observation_seed" => sample.observation_seed,
        "teacher_weights" => sample.weights, "teacher_shape" => 15, "teacher_concentration" => 350,
        "sites" => collect(SYNTHETIC_SITES), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "tuning_weeks" => length(tune), "forcing_days" => length(days), "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "calibration" => calibration, "calibration_sha256" => digest(calibration_path),
        "fits" => [r.diagnostics for r in results], "started_at_utc" => started, "finished_at_utc" => now(UTC))
    open(io -> TOML.print(io, record; sorted=true), joinpath(dest, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 || error("usage: synthetic_transfer_pooling.jl OUTPUT SCENARIO DRAW TARGET")
    BLAS.set_num_threads(1)
    transfer_run(ARGS[1], ARGS[2], parse(Int, ARGS[3]), ARGS[4])
end
