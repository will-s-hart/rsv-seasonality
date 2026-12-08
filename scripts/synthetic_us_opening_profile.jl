#!/usr/bin/env julia
# Refit the US opening state on the published synthetic weak-direction grid.
length(ARGS) >= 2 || error("usage: synthetic_us_opening_profile.jl READOUT_CHECKOUT OPENING_CHECKOUT [seed ...]")
const READOUT_CHECKOUT = abspath(ARGS[1])
const OPENING_CHECKOUT = abspath(ARGS[2])
include(joinpath(READOUT_CHECKOUT, "scripts", "synthetic_us_readout_profile.jl"))

module OpeningFunctions
    include(joinpath(Main.OPENING_CHECKOUT, "scripts", "synthetic_opening_nuisance_profile.jl"))
end
const Opening = OpeningFunctions

function fit_readout(seed, output)
    panel = filter(row -> row.location.country == :us, synthetic_pooling_panel(seed))
    training = complete_weeks(:us, TRAIN_START, TRAIN_END)
    tuning = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))
    tuning_dates = model_day(Date(2017, 1, 1)):model_day(Date(2017, 12, 31))
    selected = vcat(training, tuning)
    candidates = us_profile_candidates(us_readout_design(panel, training).direction)
    weeks = WEEKS[:us]
    fits, weekly = Tuple[], Tuple[]
    for c in candidates, row in panel
        response = readout(row.features, c.a, c.b)
        inputs = pooling_inputs(row.location, response)
        error = sqrt(sum(abs2, response[tuning_dates] .- row.truth[tuning_dates]) / length(tuning_dates))
        observations = row.data[training]
        background = inputs.other_tests[training]
        for rule in ("reference_fixed", "reference", "native_fixed", "native_fit")
            start = startswith(rule, "reference") ? 1 : first(first(weeks))
            train_window = Opening.simulation_window(inputs, start, weeks[training])
            window = Opening.simulation_window(inputs, start, weeks[selected])
            states = Opening.state_options(inputs, start, rule)
            fit = if rule == "reference_fixed"
                (; state=only(states), intercept=row.location.intercept, reporting=1.0)
            else
                Opening.fit_location_nuisance(row.location, train_window, states, observations, background, TRUE_CLIMATE_SCALE)
            end
            means = Opening.profile_means(row.location, window, fit.state.initial, fit.intercept, TRUE_CLIMATE_SCALE)
            loglikelihoods = Float64[]
            for (local_index, week) in enumerate(selected)
                observed = row.data[week]
                background_week = inputs.other_tests[week]
                probability = conditional_test_positivity(fit.reporting * means[local_index], background_week)
                loglikelihood = observation_loglikelihood(observed, BinomialPositivity(probability))
                push!(loglikelihoods, loglikelihood)
                phase = local_index <= length(training) ? "train" : "tune"
                push!(weekly, (seed, c.path, c.displacement, row.location.id, rule, phase,
                               DATES[first(weeks[week])], DATES[last(weeks[week])], observed.positives,
                               observed.denominator.tests, probability))
            end
            push!(fits, (seed, c.path, c.displacement, c.a, c.b, row.location.id, rule, DATES[start],
                         fit.state.susceptible, fit.state.prehistory, fit.intercept, fit.reporting,
                         sum(loglikelihoods[1:length(training)]), sum(loglikelihoods[(length(training)+1):end]), error))
        end
    end
    write_csv(joinpath(output, "fits-$seed.csv"),
              ["seed", "path", "displacement", "temperature_weight", "joint_weight", "location", "opening_rule",
               "opening_date", "susceptible_fraction", "prehistory_daily_fraction", "intercept", "reporting_multiplier",
               "training_loglikelihood", "tuning_loglikelihood", "tuning_daily_rmse"], fits)
    write_csv(joinpath(output, "weekly-$seed.csv"),
              ["seed", "path", "displacement", "location", "opening_rule", "split", "week_start", "week_end",
               "positives", "tests", "probability"], weekly)
    println("completed ", seed)
end

seeds = length(ARGS) == 2 ? collect(20261202:20261213) : unique(parse.(Int, ARGS[3:end]))
repository = dirname(@__DIR__)
output = joinpath(repository, "results", "synthetic-us-opening-profile")
mkpath(output)
Threads.@threads for seed in seeds
    fit_readout(seed, output)
end
checkout_commit(checkout) = readchomp(`git -C $checkout rev-parse HEAD`)
has_tracked_changes(checkout) = !isempty(readchomp(`git -C $checkout status --porcelain --untracked-files=no`))
record = Dict(
    "synthetic" => true,
    "julia" => string(VERSION),
    "seeds" => seeds,
    "commit" => checkout_commit(repository),
    "tracked_changes" => has_tracked_changes(repository),
    "readout_commit" => checkout_commit(READOUT_CHECKOUT),
    "opening_fit_commit" => checkout_commit(OPENING_CHECKOUT),
    "readout_tracked_changes" => has_tracked_changes(READOUT_CHECKOUT),
    "opening_fit_tracked_changes" => has_tracked_changes(OPENING_CHECKOUT),
    "susceptible_grid" => collect(Opening.SUSCEPTIBLE_GRID),
    "prehistory_grid" => collect(Opening.PREHISTORY_GRID),
    "intercept_grid" => collect(Opening.INTERCEPT_GRID),
    "reporting_bounds" => collect(Opening.REPORTING_BOUNDS),
)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
