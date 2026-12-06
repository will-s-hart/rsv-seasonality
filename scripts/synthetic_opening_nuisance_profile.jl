#!/usr/bin/env julia
# Fit native opening states with local transmission and reporting parameters.
include("synthetic_two_country.jl")
using TOML

const PROFILE_SEEDS = 20261205:20261210
const PROFILE_SCALES = 0.625:0.0625:2.0
const SUSCEPTIBLE_GRID = 0.2:0.1:0.9
const PREHISTORY_GRID = (1e-6, 1e-5, 1e-4, 1e-3, 5e-3)
const INTERCEPT_GRID = range(log(1.2), log(2.7); length=25)
const REPORTING_BOUNDS = (0.1, 20.0)
const STATE_RULES = ("reference", "native_fixed", "native_fit")

function complete_weeks(weeks, first_date, last_date)
    return findall(w -> first_date <= DATES[first(w)] && DATES[last(w)] <= last_date, weeks)
end

function simulation_window(inputs, start, weeks)
    days = start:maximum(last, weeks)
    demography = Demography(inputs.demography.population[start:(last(days) + 1)],
                            inputs.demography.births[days])
    relative_weeks = [(first(w) - start + 1):(last(w) - start + 1) for w in weeks]
    return (; demography, relative_weeks, response=inputs.response[days])
end

function profile_means(location, window, state, intercept, climate_scale)
    trajectory = simulate_renewal(MODEL, intercept .+ climate_scale .* window.response,
                                  window.demography, state; waning=1 - exp(-1 / TRUE_WANING_DAYS),
                                  importation=importation(location))
    return expected_weekly_reports(trajectory, REPORTING_DELAY[location.country], window.relative_weeks;
                                   ascertainment=location.ascertainment)
end

# Derivatives with respect to the log of a positive reporting multiplier.
# Each fixed-dynamics likelihood is concave in this coordinate.
reporting_derivative(obs::JapanObservation, mean, _) =
    JAPAN_DISPERSION * (obs.cases - mean) / (JAPAN_DISPERSION + mean)
reporting_derivative(obs::USObservation, mean, background) =
    obs.positives - obs.denominator.tests * mean / (mean + background)

function fitted_reporting(observations, means, background)
    lower, upper = REPORTING_BOUNDS
    slope(multiplier) = sum(reporting_derivative(obs, multiplier * mean, other)
                            for (obs, mean, other) in zip(observations, means, background))
    slope(lower) <= 0 && return lower
    slope(upper) >= 0 && return upper
    for _ in 1:26
        middle = (lower + upper) / 2
        if slope(middle) > 0
            lower = middle
        else
            upper = middle
        end
    end
    return (lower + upper) / 2
end

function relative_score(obs::JapanObservation, mean, _)
    ratio = mean / JAPAN_DISPERSION
    return obs.cases * log(ratio) - (JAPAN_DISPERSION + obs.cases) * log1p(ratio)
end

function relative_score(obs::USObservation, mean, background)
    odds = mean / background
    return obs.positives * log(odds) - obs.denominator.tests * log1p(odds)
end

exact_score(obs::JapanObservation, mean, _) = observation_loglikelihood(obs, NB2(mean, JAPAN_DISPERSION))
exact_score(obs::USObservation, mean, background) =
    observation_loglikelihood(obs, BinomialPositivity(conditional_test_positivity(mean, background)))

function observation_background(inputs, indices)
    return inputs.location.country == :us ? inputs.other_tests[indices] : zeros(length(indices))
end

function state_candidate(population, susceptible, prehistory)
    initial = InitialState(susceptible * population, fill(prehistory * population, PREHISTORY_DAYS))
    return (; initial, susceptible, prehistory)
end

function state_options(inputs, first_day, rule)
    population = inputs.demography.population[first_day]
    if rule == "native_fit"
        return [state_candidate(population, susceptible, prehistory)
                for susceptible in SUSCEPTIBLE_GRID for prehistory in PREHISTORY_GRID]
    end
    # The synthetic long-reference and generic native start use the same
    # fractions. Only the long reference starts at the generating date.
    return [state_candidate(population, 0.45, 1e-5)]
end

function fit_location_nuisance(location, window, states, observations, background, scale)
    function at_intercept(state, intercept)
        means = profile_means(location, window, state.initial, intercept, scale)
        reporting = fitted_reporting(observations, means, background)
        score = sum(relative_score(obs, reporting * mean, other)
                    for (obs, mean, other) in zip(observations, means, background))
        return (; state, intercept, reporting, score)
    end

    grid_fits = [argmax(fit -> fit.score, (at_intercept(state, x) for x in INTERCEPT_GRID))
                 for state in states]
    sort!(grid_fits; by=fit -> fit.score, rev=true)
    refined = map(first(grid_fits, 3)) do candidate
        index = findfirst(==(candidate.intercept), INTERCEPT_GRID)
        lo = INTERCEPT_GRID[max(firstindex(INTERCEPT_GRID), index - 1)]
        hi = INTERCEPT_GRID[min(lastindex(INTERCEPT_GRID), index + 1)]
        intercept, _ = golden_section_max(x -> at_intercept(candidate.state, x).score, lo, hi; tolerance=1e-4)
        fit = at_intercept(candidate.state, intercept)
        return fit.score >= candidate.score ? fit : candidate
    end
    return argmax(fit -> fit.score, refined)
end

function synthetic_fixture(seed)
    rng = Xoshiro(seed)
    responses = map(LOCATIONS) do location
        weather = synthetic_weather(rng, location)
        placeholder_response.(weather.temperature, weather.humidity)
    end
    train_days = model_day(TRAIN_START):model_day(TRAIN_END)
    center = sum(sum(response[train_days]) for response in responses) / (length(responses) * length(train_days))
    inputs = [LocationInputs(location, response .- center, demography(location), initial_state(location),
                             location.country == :us ? other_tests(location) : Float64[])
              for (location, response) in zip(LOCATIONS, responses)]
    return inputs, [simulate_data(rng, input) for input in inputs]
end

function fit_seed(seed)
    inputs, observations = synthetic_fixture(seed)
    week_ranges = [WEEKS[input.location.country] for input in inputs]
    train = [complete_weeks(weeks, TRAIN_START, TRAIN_END) for weeks in week_ranges]
    evaluation = [complete_weeks(weeks, Date(2018, 1, 1), Date(2019, 12, 31)) for weeks in week_ranges]
    profile_rows, fitted_rows, prediction_rows = Tuple[], Tuple[], Tuple[]
    for rule in STATE_RULES
        starts = rule == "reference" ? fill(1, length(inputs)) : first.(first.(week_ranges))
        windows = [simulation_window(input, start, weeks[indices])
                   for (input, start, weeks, indices) in zip(inputs, starts, week_ranges, train)]
        states = [state_options(input, start, rule) for (input, start) in zip(inputs, starts)]
        train_observations = [obs[indices] for (obs, indices) in zip(observations, train)]
        train_background = [observation_background(input, indices) for (input, indices) in zip(inputs, train)]
        profiles = map(PROFILE_SCALES) do scale
            fits = [fit_location_nuisance(input.location, window, candidates, obs, other, scale)
                    for (input, window, candidates, obs, other) in
                    zip(inputs, windows, states, train_observations, train_background)]
            score = sum(fit.score for fit in fits)
            push!(profile_rows, (seed, rule, scale, score))
            return (; scale, fits, score)
        end
        best = argmax(profile -> profile.score, profiles)
        for (input, start, weeks, obs, indices, held, fit) in
            zip(inputs, starts, week_ranges, observations, train, evaluation, best.fits)
            location = input.location
            window = simulation_window(input, start, weeks)
            means = profile_means(location, window, fit.state.initial, fit.intercept, best.scale)
            other = observation_background(input, eachindex(weeks))
            train_score = sum(exact_score(obs[w], fit.reporting * means[w], other[w]) for w in indices)
            eval_score = sum(exact_score(obs[w], fit.reporting * means[w], other[w]) for w in held)
            push!(fitted_rows, (seed, rule, location.id, best.scale, DATES[start], fit.state.susceptible,
                                fit.state.prehistory, fit.intercept, fit.reporting, length(indices),
                                train_score, length(held), eval_score))
            for (period, selected) in (("train", indices), ("evaluation", held)), w in selected
                count = obs[w] isa JapanObservation ? obs[w].cases : obs[w].positives
                tests = obs[w] isa JapanObservation ? "" : obs[w].denominator.tests
                push!(prediction_rows, (seed, rule, location.id, period, DATES[first(weeks[w])],
                                        DATES[last(weeks[w])], count, tests, means[w], other[w], fit.reporting))
            end
        end
    end
    return (; profile_rows, fitted_rows, prediction_rows)
end

function main_opening_nuisance(args)
    length(args) <= 1 || error("Usage: synthetic_opening_nuisance_profile.jl [seed]")
    seeds = isempty(args) ? collect(PROFILE_SEEDS) : [parse(Int, only(args))]
    name = isempty(args) ? "six-replicates" : "seed-$(only(seeds))"
    output = joinpath(dirname(@__DIR__), "results", "synthetic-opening-nuisance-profile", name)
    run = Dict("commit" => git_commit(), "tracked_changes_at_start" => git_dirty(), "julia" => string(VERSION),
               "started_utc" => now(UTC), "seeds" => seeds, "threads" => Threads.nthreads(), "synthetic" => true,
               "climate_scales" => collect(PROFILE_SCALES), "intercepts" => collect(INTERCEPT_GRID),
               "reporting_bounds" => collect(REPORTING_BOUNDS), "susceptible_grid" => collect(SUSCEPTIBLE_GRID),
               "prehistory_grid" => collect(PREHISTORY_GRID))
    runs = Vector{NamedTuple}(undef, length(seeds))
    Threads.@threads for index in eachindex(seeds)
        runs[index] = fit_seed(seeds[index])
        println("finished synthetic seed ", seeds[index])
    end
    mkpath(output)
    write_csv(joinpath(output, "training_profiles.csv"),
              ["seed", "state_rule", "climate_scale", "relative_training_log_score"],
              vcat([result.profile_rows for result in runs]...))
    write_csv(joinpath(output, "selected_fits.csv"),
              ["seed", "state_rule", "location", "climate_scale", "opening_date", "susceptible_fraction",
               "prehistory_daily_fraction", "intercept", "reporting_multiplier", "train_weeks", "train_log_score",
               "evaluation_weeks", "evaluation_log_score"], vcat([result.fitted_rows for result in runs]...))
    write_csv(joinpath(output, "prediction_replay.csv"),
              ["seed", "state_rule", "location", "period", "week_start", "week_end", "count", "reported_tests",
               "expected_rsv_before_scale", "expected_background", "reporting_multiplier"],
              vcat([result.prediction_rows for result in runs]...))
    run["finished_utc"] = now(UTC)
    open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
    println("wrote ", output)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main_opening_nuisance(ARGS)
end
