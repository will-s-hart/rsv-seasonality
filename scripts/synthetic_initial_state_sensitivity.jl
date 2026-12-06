# Compare opening states on the existing synthetic Japan and US calendars.
# julia --startup-file=no --project=. scripts/synthetic_initial_state_sensitivity.jl
include("synthetic_two_country.jl")
using TOML

const SENSITIVITY_SEEDS = (20261130, 20261201, 20261202, 20261203, 20261204, 20261205)
const OPENING_FRACTIONS = (0.30, 0.45, 0.60)
const PREHISTORY_FRACTIONS = (1e-6, 1e-5, 1e-4)
const WARMUP_DAYS = (182, 365, 730)
const RETAINED_WEEK_BLOCKS = (1:13, 14:26, 27:52, 53:104)

function simulate_window(location, response, demographics, days, state)
    window_demography = Demography(demographics.population[first(days):(last(days) + 1)],
                                   demographics.births[days])
    return simulate_renewal(MODEL, location.intercept .+ TRUE_CLIMATE_SCALE .* response[days],
                            window_demography, state; waning=-expm1(-1 / TRUE_WANING_DAYS),
                            importation=importation(location))
end

function weekly_signal(trajectory, location, weeks, start, background)
    local_weeks = [(first(week) - start + 1):(last(week) - start + 1) for week in weeks]
    means = expected_weekly_reports(trajectory, REPORTING_DELAY[location.country], local_weeks;
                                    ascertainment=location.ascertainment)
    return location.country == :japan ? means : conditional_test_positivity.(means, background)
end

function record_opening_sensitivity!(rows, seed, location, response)
    native_weeks = WEEKS[location.country]
    opening_day = first(first(native_weeks))
    retained = findall(week -> TRAIN_START <= DATES[first(week)] && DATES[last(week)] <= TRAIN_END,
                       native_weeks)[1:104]
    weeks = native_weeks[retained]
    end_day = last(last(weeks))
    background = location.country == :us ? other_tests(location)[retained] : nothing
    demographics = demography(location)

    reference = simulate_window(location, response, demographics, 1:end_day, initial_state(location))
    truth = weekly_signal(reference, location, weeks, 1, background)
    history_end = reference.prehistory_days + opening_day - 1
    history = reference.infection_history[(history_end - PREHISTORY_DAYS + 1):history_end]
    exact_state = InitialState(reference.susceptible[opening_day], history)
    exact = simulate_window(location, response, demographics, opening_day:end_day, exact_state)
    @assert all(isapprox.(weekly_signal(exact, location, weeks, opening_day, background), truth;
                          rtol=1e-10)) "Recorded state did not replay the reference trajectory"

    scenarios = [(0, susceptible, prehistory) for susceptible in OPENING_FRACTIONS
                 for prehistory in PREHISTORY_FRACTIONS]
    append!(scenarios, [(days, 0.45, 1e-5) for days in WARMUP_DAYS])
    reference_peak = argmax(view(truth, 1:52))
    for (warmup_days, susceptible_fraction, prehistory_fraction) in scenarios
        start = opening_day - warmup_days
        population = demographics.population[start]
        state = InitialState(susceptible_fraction * population,
                             fill(prehistory_fraction * population, PREHISTORY_DAYS))
        simulated = simulate_window(location, response, demographics, start:end_day, state)
        signal = weekly_signal(simulated, location, weeks, start, background)
        peak = argmax(view(signal, 1:52))
        for block in RETAINED_WEEK_BLOCKS
            absolute_error = sum(abs.(signal[block] .- truth[block]))
            mean_error = absolute_error / length(block)
            relative_error = absolute_error / sum(truth[block])
            push!(rows, (seed, location.id, location.country, warmup_days, susceptible_fraction,
                         prehistory_fraction, first(block), last(block), mean_error, relative_error,
                         reference_peak, peak))
        end
    end
    return nothing
end

function run_initial_state_sensitivity()
    rows = []
    train_days = model_day(TRAIN_START):model_day(TRAIN_END)
    for seed in SENSITIVITY_SEEDS
        rng = Xoshiro(seed)
        responses = map(LOCATIONS) do location
            weather = synthetic_weather(rng, location)
            placeholder_response.(weather.temperature, weather.humidity)
        end
        center = sum(sum(response[train_days]) for response in responses) /
                 (length(responses) * length(train_days))
        for (location, response) in zip(LOCATIONS, responses)
            record_opening_sensitivity!(rows, seed, location, response .- center)
        end
    end

    output = joinpath(dirname(@__DIR__), "results", "synthetic-initial-state-sensitivity")
    mkpath(output)
    write_csv(joinpath(output, "opening_state_sensitivity.csv"),
              ["seed", "location", "country", "warmup_days", "susceptible_fraction_at_start",
               "prehistory_fraction_per_day", "first_retained_week", "last_retained_week",
               "mean_absolute_error", "relative_absolute_error", "reference_peak_retained_week",
               "scenario_peak_retained_week"], rows)
    open(joinpath(output, "run.toml"), "w") do io
        TOML.print(io, Dict("commit" => git_commit(), "tracked_changes" => git_dirty(),
                            "julia_version" => string(VERSION), "synthetic" => true,
                            "seeds" => collect(SENSITIVITY_SEEDS),
                            "reference_start" => string(MODEL_START),
                            "true_waning_days" => TRUE_WANING_DAYS,
                            "prehistory_days" => PREHISTORY_DAYS))
    end
    println("Wrote $(length(rows)) comparisons to $(output)")
end

if abspath(PROGRAM_FILE) == @__FILE__
    run_initial_state_sensitivity()
end
