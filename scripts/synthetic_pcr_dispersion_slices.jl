#!/usr/bin/env julia
# Calibrate fixed-parameter climate likelihood slices under two PCR count laws.
include("synthetic_two_country.jl")
using TOML

const PCR_SLICE_SEED = 20261205
const PCR_SLICE_REPLICATES = 60
const PCR_CONCENTRATION = 350.0
const PCR_SCALE_GRID = 0.75:0.0025:1.25
const COARSE_STRIDE = 10
const NOMINAL_LR_CUTOFF = 3.841458820694124
const PCR_FAMILIES = ("binomial", "beta_binomial")

function pcr_fixture()
    rng = Xoshiro(PCR_SLICE_SEED)
    locations = filter(location -> location.country == :us, LOCATIONS)
    raw = [begin
        weather = synthetic_weather(rng, location)
        placeholder_response.(weather.temperature, weather.humidity)
    end for location in locations]
    training_days = model_day(TRAIN_START):model_day(TRAIN_END)
    center = sum(sum(response[training_days]) for response in raw) / (length(raw) * length(training_days))
    inputs = [LocationInputs(location, response .- center, demography(location),
                             initial_state(location), other_tests(location))
              for (location, response) in zip(locations, raw)]
    weeks = WEEKS[:us]
    selected = findall(w -> TRAIN_START <= DATES[first(w)] && DATES[last(w)] <= TRAIN_END, weeks)
    week_keys = [(input.location.id, DATES[first(weeks[w])], DATES[last(weeks[w])])
                 for input in inputs for w in selected]
    background = [input.other_tests[w] for input in inputs for w in selected]
    means_at(scale) = reduce(vcat, [expected_means(input; intercept=input.location.intercept, climate_scale=scale,
                                                   waning_days=TRUE_WANING_DAYS,
                                                   ascertainment=input.location.ascertainment)[selected]
                                    for input in inputs])
    means = map(means_at, PCR_SCALE_GRID)
    truth = findfirst(==(TRUE_CLIMATE_SCALE), PCR_SCALE_GRID)
    trials = round.(Int, means[truth] .+ background)
    probabilities = [conditional_test_positivity.(values, background) for values in means]
    return (; week_keys, trials, probabilities, truth)
end

pcr_model(family, probability) = family == "binomial" ? BinomialPositivity(probability) :
                                 BetaBinomialPositivity(probability, PCR_CONCENTRATION)

function draw_pcr(rng, trials, models)
    return [USObservation(PCR, sample_positives(rng, n, model), ReportedTests(PCR, n))
            for (n, model) in zip(trials, models)]
end

function max_slice(observations, models, truth)
    coarse = firstindex(PCR_SCALE_GRID):COARSE_STRIDE:lastindex(PCR_SCALE_GRID)
    coarse_scores = [total_loglikelihood(observations, models[i]) for i in coarse]
    center = coarse[argmax(coarse_scores)]
    left = max(firstindex(PCR_SCALE_GRID), center - COARSE_STRIDE)
    right = min(lastindex(PCR_SCALE_GRID), center + COARSE_STRIDE)
    fine = left:right
    fine_scores = [total_loglikelihood(observations, models[i]) for i in fine]
    selected = argmax(fine_scores)
    fitted_score = fine_scores[selected]
    truth_score = total_loglikelihood(observations, models[truth])
    return PCR_SCALE_GRID[fine[selected]], fitted_score, truth_score
end

function pcr_slice_main(args)
    length(args) <= 1 || error("Usage: synthetic_pcr_dispersion_slices.jl [replicates_per_family]")
    replicates = isempty(args) ? PCR_SLICE_REPLICATES : parse(Int, only(args))
    replicates > 0 || error("replicates must be positive")
    folder = joinpath(dirname(@__DIR__), "results", "synthetic-pcr-dispersion-slices", "replicates-$replicates")
    run = Dict("commit" => git_commit(), "tracked_changes_at_start" => git_dirty(), "julia" => string(VERSION),
               "started_utc" => now(UTC), "seed" => PCR_SLICE_SEED,
               "replicates_per_family" => replicates, "concentration" => PCR_CONCENTRATION,
               "climate_scales" => collect(PCR_SCALE_GRID), "nominal_likelihood_ratio_cutoff" => NOMINAL_LR_CUTOFF,
               "synthetic" => true)
    fixture = pcr_fixture()
    fitted_models = [[pcr_model.(Ref(family), probabilities) for probabilities in fixture.probabilities]
                     for family in PCR_FAMILIES]
    summaries = Vector{Vector{Tuple}}(undef, replicates)
    sampled_rows = Vector{Vector{Tuple}}(undef, replicates)
    Threads.@threads for draw in 1:replicates
        results, outcomes = Tuple[], Tuple[]
        for (source, generating_grid) in zip(PCR_FAMILIES, fitted_models)
            rng = Xoshiro(PCR_SLICE_SEED + draw + (source == "binomial" ? 0 : 1_000_000))
            observations = draw_pcr(rng, fixture.trials, generating_grid[fixture.truth])
            for (family, models) in zip(PCR_FAMILIES, fitted_models)
                scale, best, truth = max_slice(observations, models, fixture.truth)
                lr = 2 * (best - truth)
                push!(results, (source, draw, family, scale, best, truth, lr, lr <= NOMINAL_LR_CUTOFF))
            end
            for ((location, first_day, last_day), row) in zip(fixture.week_keys, observations)
                push!(outcomes, (source, draw, location, first_day, last_day, row.positives, row.denominator.tests))
            end
        end
        summaries[draw], sampled_rows[draw] = results, outcomes
    end
    mkpath(folder)
    write_csv(joinpath(folder, "fit_summaries.csv"),
              ["generating_family", "draw", "fitted_family", "climate_scale", "best_loglikelihood",
               "truth_loglikelihood", "likelihood_ratio_at_truth", "truth_in_nominal_95_slice"],
              reduce(vcat, summaries))
    write_csv(joinpath(folder, "synthetic_counts.csv"),
              ["generating_family", "draw", "location", "week_start", "week_end", "positives", "tests"],
              reduce(vcat, sampled_rows))
    probability_rows = [(scale, location, first_day, last_day, p)
                        for (scale, probabilities) in zip(PCR_SCALE_GRID, fixture.probabilities)
                        for ((location, first_day, last_day), p) in zip(fixture.week_keys, probabilities)]
    write_csv(joinpath(folder, "fixed_probabilities.csv"),
              ["climate_scale", "location", "week_start", "week_end", "probability"], probability_rows)
    run["finished_utc"] = now(UTC)
    open(io -> TOML.print(io, run; sorted=true), joinpath(folder, "run.toml"), "w")
    println("wrote ", folder)
end

if abspath(PROGRAM_FILE) == @__FILE__
    pcr_slice_main(ARGS)
end
