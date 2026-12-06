#!/usr/bin/env julia
#
# Rehearse the held-location observation comparison with fixed synthetic
# trajectories, one scale per location, and paired blind and calibrated scores.
#
# From the repository root, run
#   julia --startup-file=no --project=. scripts/synthetic_target_observation_calibration.jl
#
# Tables go to results/synthetic-target-observation-calibration/.

include("synthetic_two_country.jl")

const CALIBRATION_SEEDS = 20261205:20261216
const EVALUATION_START, EVALUATION_END = Date(2018, 1, 1), Date(2019, 12, 31)
const BLIND_SIGNAL_FRACTION = 0.5

function contained_weeks(weeks, start, stop)
    return findall(weeks) do week
        start <= DATES[first(week)] && DATES[last(week)] <= stop
    end
end

scaled_model(model::NB2, scale) = NB2(scale * model.mu, model.phi)
function scaled_model(model::BinomialPositivity, scale)
    p = conditional_test_positivity(scale * model.p, 1 - model.p)
    return BinomialPositivity(p)
end

function log_scale_score(obs::JapanObservation, model::NB2, scale)
    mean = scale * model.mu
    return (obs.cases - mean) / (1 + mean / model.phi)
end

function log_scale_score(obs::USObservation, model::BinomialPositivity, scale)
    p = scaled_model(model, scale).p
    return obs.positives - obs.denominator.tests * p
end

# The selected synthetic weeks are all observed and have positive model means.
# Both scores decrease in log scale, so bisection finds the unique interior fit
# when the two endpoint scores bracket zero.
function calibration_fit(observations, models, train)
    function score(log_scale)
        scale = exp(log_scale)
        return sum(w -> log_scale_score(observations[w], models[w], scale), train)
    end
    lower, upper = -4.0, 4.0
    score(lower) > 0 > score(upper) ||
        error("the synthetic calibration fit is outside the diagnostic bracket")
    while upper - lower > 1e-10
        mid = (lower + upper) / 2
        if score(mid) > 0
            lower = mid
        else
            upper = mid
        end
    end
    return exp((lower + upper) / 2)
end

function shifted_observation(rng, obs::JapanObservation, blind_model::NB2)
    return JapanObservation(sample_reports(rng, blind_model), obs.sites)
end

function shifted_observation(rng, obs::USObservation, blind_model::BinomialPositivity)
    detections = sample_positives(rng, obs.denominator.tests, blind_model)
    return USObservation(obs.method, detections, obs.denominator)
end

function observation_models(input)
    means = expected_means(input; truth_parameters(input.location)...)
    if input.location.country == :japan
        return [NB2(BLIND_SIGNAL_FRACTION * mean, JAPAN_DISPERSION) for mean in means]
    end
    return [BinomialPositivity(conditional_test_positivity(BLIND_SIGNAL_FRACTION * mean, other))
            for (mean, other) in zip(means, input.other_tests)]
end

weekly_fields(obs::JapanObservation, model::NB2) =
    (obs.cases, "", model.mu, model.phi)
weekly_fields(obs::USObservation, model::BinomialPositivity) =
    (obs.positives, obs.denominator.tests, model.p, "")

function run_seed!(summary, detail, seed)
    rng = Xoshiro(seed)
    weather = [synthetic_weather(rng, location) for location in LOCATIONS]
    raw = [placeholder_response.(w.temperature, w.humidity) for w in weather]
    train_days = model_day(TRAIN_START):model_day(TRAIN_END)
    center = sum(sum(r[train_days]) for r in raw) / (length(raw) * length(train_days))
    for (location, response) in zip(LOCATIONS, raw)
        background = location.country == :us ? other_tests(location) : Float64[]
        input = LocationInputs(location, response .- center, demography(location),
                               initial_state(location), background)
        weeks = WEEKS[location.country]
        train = contained_weeks(weeks, TRAIN_START, TRAIN_END)
        evaluation = contained_weeks(weeks, EVALUATION_START, EVALUATION_END)
        models = observation_models(input)
        constant = simulate_data(rng, input)
        shifted = copy(constant)
        for w in evaluation
            shifted[w] = shifted_observation(rng, constant[w], models[w])
        end

        fits = map((constant, shifted)) do data
            calibration_fit(data, models, train)
        end
        fits[1] == fits[2] || error("evaluation outcomes changed the calibration fit")
        for (scenario, observations, scale) in
            zip(("constant", "evaluation_shift"), (constant, shifted), fits)
            blind_score = sum(observation_loglikelihood(observations[w], models[w])
                              for w in evaluation)
            calibrated_score = sum(observation_loglikelihood(observations[w],
                                   scaled_model(models[w], scale)) for w in evaluation)
            push!(summary, (seed, location.id, scenario, length(train), length(evaluation),
                            scale, blind_score, calibrated_score,
                            (calibrated_score - blind_score) / length(evaluation)))

            for (period, selected) in (("train", train), ("evaluation", evaluation)), w in selected
                week_start, week_end = DATES[first(weeks[w])], DATES[last(weeks[w])]
                push!(detail, (seed, location.id, scenario, period, week_start, week_end,
                               weekly_fields(observations[w], models[w])...))
            end
        end
    end
end

function calibration_main()
    started = now(UTC)
    commit, tracked_changes = git_commit(), git_dirty()
    output = joinpath(dirname(@__DIR__), "results", "synthetic-target-observation-calibration")
    mkpath(output)
    summary, detail = [], []
    for seed in CALIBRATION_SEEDS
        run_seed!(summary, detail, seed)
    end
    write_csv(joinpath(output, "summary.csv"),
              ["seed", "location_id", "scenario", "calibration_weeks", "evaluation_weeks",
               "estimated_multiplier", "blind_score", "calibrated_score",
               "calibrated_minus_blind_per_week"], summary)
    write_csv(joinpath(output, "weekly_replay.csv"),
              ["seed", "location_id", "scenario", "period", "week_start", "week_end",
               "observed_count", "reported_tests", "blind_mean_or_probability", "nb2_shape"], detail)
    open(joinpath(output, "run.toml"), "w") do io
        println(io, "script = \"scripts/synthetic_target_observation_calibration.jl\"")
        println(io, "commit = \"$(commit)\"")
        println(io, "tracked_changes_at_start = $(tracked_changes)")
        println(io, "julia = \"$(VERSION)\"")
        println(io, "seeds = [", join(CALIBRATION_SEEDS, ", "), "]")
        println(io, "started_utc = ", Dates.format(started, "yyyy-mm-ddTHH:MM:SS"), "Z")
        println(io, "finished_utc = ", Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS"), "Z")
        println(io, "blind_signal_fraction = $(BLIND_SIGNAL_FRACTION)")
        println(io, "synthetic = true")
    end
    println("wrote ", output)
end

if abspath(PROGRAM_FILE) == @__FILE__
    calibration_main()
end
