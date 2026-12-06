#!/usr/bin/env julia
#
# Compare climate-scale recovery under four opening-state rules on the same
# sampled synthetic observations. Run from the repository root with
#   julia --startup-file=no --project=. scripts/synthetic_opening_state_profile.jl

include("synthetic_two_country.jl")
using TOML

const OPENING_SEEDS = 20261205:20261210
const CLIMATE_SCALES = 0.75:0.0625:1.25
const SUSCEPTIBLE_FRACTIONS = 0.2:0.1:0.9
const DAILY_INFECTION_FRACTIONS = (1e-6, 1e-5, 1e-4, 1e-3, 5e-3)
const OPENINGS = ("reference", "native_fixed", "native_fit", "fixed_182_day_runin")

function contained(weeks, first_date, last_date)
    return findall(w -> first_date <= DATES[first(w)] && DATES[last(w)] <= last_date, weeks)
end

function weekly_means(inputs, scale, state, first_day, weeks)
    last_day = maximum(last, weeks)
    times = first_day:last_day
    proposed = Demography(inputs.demography.population[first_day:(last_day + 1)],
                          inputs.demography.births[times])
    location = inputs.location
    trajectory = simulate_renewal(MODEL, location.intercept .+ scale .* inputs.response[times],
                                  proposed, state; waning=1 - exp(-1 / TRUE_WANING_DAYS),
                                  importation=importation(location))
    local_weeks = [(first(w) - first_day + 1):(last(w) - first_day + 1) for w in weeks]
    return expected_weekly_reports(trajectory, REPORTING_DELAY[location.country], local_weeks;
                                   ascertainment=location.ascertainment)
end

# These log masses omit only terms independent of the observation mean.
# Reuse the package likelihoods at the selected predictions to report scores.
function relative_logmass(obs::JapanObservation, mean, _)
    ratio = mean / JAPAN_DISPERSION
    return obs.cases * log(ratio) - (JAPAN_DISPERSION + obs.cases) * log1p(ratio)
end

function relative_logmass(obs::USObservation, mean, background)
    odds = mean / background
    return obs.positives * log(odds) - obs.denominator.tests * log1p(odds)
end

observation_score(obs::JapanObservation, mean, _) =
    observation_loglikelihood(obs, NB2(mean, JAPAN_DISPERSION))
observation_score(obs::USObservation, mean, background) =
    observation_loglikelihood(obs, BinomialPositivity(conditional_test_positivity(mean, background)))

function background_means(inputs, indices)
    return inputs.location.country == :us ? inputs.other_tests[indices] : zeros(length(indices))
end

function opening_state(inputs, first_day, susceptible, previous_incidence)
    population = inputs.demography.population[first_day]
    return InitialState(susceptible * population, fill(previous_incidence * population, PREHISTORY_DAYS))
end

function profile_location(inputs, observations, indices, scale, opening)
    native = WEEKS[inputs.location.country]
    first_native = first(first(native))
    first_day = opening == "reference" ? 1 :
                opening == "fixed_182_day_runin" ? first_native - 182 : first_native
    weeks, background = native[indices], background_means(inputs, indices)
    evaluate(s, h) = sum(relative_logmass(obs, mean, other) for (obs, mean, other) in
                         zip(observations,
                             weekly_means(inputs, scale, opening_state(inputs, first_day, s, h),
                                          first_day, weeks),
                             background))
    if opening != "native_fit"
        return (; first_day, susceptible=0.45, previous_incidence=1e-5, score=evaluate(0.45, 1e-5))
    end

    best = (; first_day, susceptible=NaN, previous_incidence=NaN, score=-Inf)
    for susceptible in SUSCEPTIBLE_FRACTIONS, previous_incidence in DAILY_INFECTION_FRACTIONS
        score = evaluate(susceptible, previous_incidence)
        if score > best.score
            best = (; first_day, susceptible, previous_incidence, score)
        end
    end
    return best
end

function verify_relative_scores(data, means, background)
    for i in eachindex(data)
        obs, mean, other = data[i], means[i], background[i]
        full_change = observation_score(obs, 1.2 * mean, other) - observation_score(obs, mean, other)
        relative_change = relative_logmass(obs, 1.2 * mean, other) - relative_logmass(obs, mean, other)
        isapprox(full_change, relative_change; atol=1e-8, rtol=1e-8) ||
            error("relative likelihood differs from the package observation likelihood")
    end
end

function run_opening_seed!(fit_rows, profile_rows, weekly_rows, seed)
    rng = Xoshiro(seed)
    raw = map(LOCATIONS) do location
        weather = synthetic_weather(rng, location)
        placeholder_response.(weather.temperature, weather.humidity)
    end
    train_days = model_day(TRAIN_START):model_day(TRAIN_END)
    center = sum(sum(response[train_days]) for response in raw) / (length(raw) * length(train_days))
    inputs = [LocationInputs(loc, response .- center, demography(loc), initial_state(loc),
                             loc.country == :us ? other_tests(loc) : Float64[])
              for (loc, response) in zip(LOCATIONS, raw)]
    observations = [simulate_data(rng, input) for input in inputs]
    training = [contained(WEEKS[i.location.country], TRAIN_START, TRAIN_END) for i in inputs]
    for opening in OPENINGS
        candidates = map(CLIMATE_SCALES) do scale
            fits = [profile_location(i, data[train], train, scale, opening)
                    for (i, data, train) in zip(inputs, observations, training)]
            score = sum(fit.score for fit in fits)
            push!(profile_rows, (seed, opening, scale, score))
            return (; scale, fits, score)
        end
        best = argmax(candidate -> candidate.score, candidates)
        for (input, data, fit, train) in zip(inputs, observations, best.fits, training)
            location = input.location
            weeks = WEEKS[location.country]
            tuning = contained(weeks, Date(2017, 1, 1), Date(2017, 12, 31))
            evaluation = contained(weeks, Date(2018, 1, 1), Date(2019, 12, 31))
            predicted = weekly_means(input, best.scale,
                                     opening_state(input, fit.first_day, fit.susceptible, fit.previous_incidence),
                                     fit.first_day, weeks)
            background = background_means(input, eachindex(weeks))
            verify_relative_scores(data, predicted, background)
            for (period, indices) in (("train", train), ("tune", tuning), ("evaluation", evaluation))
                scores = [observation_score(data[w], predicted[w], background[w]) for w in indices]
                push!(fit_rows, (seed, opening, location.id, best.scale, fit.susceptible,
                                 fit.previous_incidence, period, length(indices), sum(scores)))
                for w in indices
                    obs = data[w]
                    count, tests = obs isa JapanObservation ? (obs.cases, "") :
                                   (obs.positives, obs.denominator.tests)
                    push!(weekly_rows, (seed, opening, location.id, period, DATES[first(weeks[w])],
                                        DATES[last(weeks[w])], count, tests, predicted[w], background[w]))
                end
            end
        end
    end
end

function opening_profile_main()
    output = joinpath(dirname(@__DIR__), "results", "synthetic-opening-state-profile")
    mkpath(output)
    run = Dict("commit" => git_commit(), "tracked_changes_at_start" => git_dirty(), "julia" => string(VERSION),
               "started_utc" => now(UTC),
               "seeds" => collect(OPENING_SEEDS), "climate_scales" => collect(CLIMATE_SCALES),
               "susceptible_fractions" => collect(SUSCEPTIBLE_FRACTIONS),
               "daily_infection_fractions" => collect(DAILY_INFECTION_FRACTIONS), "synthetic" => true)
    fit_rows, profile_rows, weekly_rows = [], [], []
    for seed in OPENING_SEEDS
        run_opening_seed!(fit_rows, profile_rows, weekly_rows, seed)
    end
    write_csv(joinpath(output, "fitted_scores.csv"),
              ["seed", "opening", "location", "climate_scale", "opening_susceptible_fraction",
               "prehistory_infections_per_resident_per_day", "period", "weeks", "log_score"], fit_rows)
    write_csv(joinpath(output, "training_profiles.csv"),
              ["seed", "opening", "climate_scale", "relative_training_loglikelihood"], profile_rows)
    write_csv(joinpath(output, "weekly_replay.csv"),
              ["seed", "opening", "location", "period", "week_start", "week_end", "count",
               "reported_tests", "expected_rsv", "expected_background"], weekly_rows)
    run["finished_utc"] = now(UTC)
    open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
    println("wrote ", output)
end

if abspath(PROGRAM_FILE) == @__FILE__
    opening_profile_main()
end
