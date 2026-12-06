#!/usr/bin/env julia
# Compare nearby US readouts with the same coefficient sum in the pooling fixture.
include("synthetic_climate_pooling.jl")

const PCR_READOUTS = ((-0.25, 0.0), (-0.125, -0.125), (0.0, -0.25))
const PCR_FAMILIES = (("binomial", nothing), ("beta_binomial_350", 350.0))
const PCR_TRAIN = complete_weeks(:us, TRAIN_START, TRAIN_END)
const PCR_TUNE = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))


function pcr_readout_score(data, probabilities, concentration, log_multiplier)
    multiplier = exp(log_multiplier)
    return sum(zip(data, probabilities)) do (observation, probability)
        scaled = multiplier * probability / (1 - probability + multiplier * probability)
        model = isnothing(concentration) ? BinomialPositivity(scaled) :
                BetaBinomialPositivity(scaled, concentration)
        observation_loglikelihood(observation, model)
    end
end

function pcr_readout_fits(data, probabilities, concentration)
    training_data = view(data, PCR_TRAIN)
    training_probabilities = view(probabilities, PCR_TRAIN)
    tuning_data = view(data, PCR_TUNE)
    tuning_probabilities = view(probabilities, PCR_TUNE)
    training(log_multiplier) = pcr_readout_score(training_data, training_probabilities,
                                                concentration, log_multiplier)
    log_multiplier, _ = grid_golden_max(training, -log(2), log(2))
    return map((("fixed", 0.0), ("calibrated", log_multiplier))) do (calibration, log_scale)
        tuning = pcr_readout_score(tuning_data, tuning_probabilities, concentration, log_scale)
        return (calibration, exp(log_scale), training(log_scale), tuning)
    end
end

function pcr_readout_sensitivity(seeds; results_root=joinpath(dirname(@__DIR__), "results"))
    fits = []
    weekly = []
    for seed in seeds
        panel = synthetic_pooling_panel(seed)
        for row in panel
            location = row.location
            location.country == :us || continue
            for (a, b) in PCR_READOUTS
                daily_response = readout(row.features, a, b)
                inputs = pooling_inputs(location, daily_response)
                probabilities = [model.p for model in weekly_models(inputs; truth_parameters(location)...)]
                for (family, concentration) in PCR_FAMILIES
                    for fit in pcr_readout_fits(row.data, probabilities, concentration)
                        push!(fits, (seed, location.id, a, b, family, fit...,
                                     length(PCR_TRAIN), length(PCR_TUNE)))
                    end
                end
                for (period, selection) in (("train", PCR_TRAIN), ("tune", PCR_TUNE)), week in selection
                    observation = row.data[week]
                    days = WEEKS[:us][week]
                    push!(weekly, (seed, location.id, a, b, period, DATES[last(days)],
                                   observation.positives, observation.denominator.tests,
                                   probabilities[week]))
                end
            end
        end
    end
    output = joinpath(results_root, "synthetic-pcr-readout-sensitivity")
    mkpath(output)
    write_csv(joinpath(output, "fits.csv"),
              ["seed", "location", "temperature_weight", "joint_weight", "family", "calibration",
               "odds_multiplier", "training_loglikelihood", "tuning_loglikelihood", "training_weeks",
               "tuning_weeks"], fits)
    write_csv(joinpath(output, "weekly.csv"),
              ["seed", "location", "temperature_weight", "joint_weight", "period", "week_end",
               "detections", "tests", "probability"], weekly)
    open(joinpath(output, "run.toml"), "w") do io
        println(io, "script = \"scripts/synthetic_pcr_readout_sensitivity.jl\"")
        println(io, "synthetic = true")
        println(io, "commit = \"$(git_commit())\"")
        println(io, "tracked_changes = $(git_dirty())")
        println(io, "julia = \"$(VERSION)\"")
        println(io, "seeds = $(collect(seeds))")
        println(io, "beta_binomial_concentration = 350")
        println(io, "odds_multiplier_bounds = [0.5, 2.0]")
    end
    return output
end

if abspath(PROGRAM_FILE) == @__FILE__
    seeds = isempty(ARGS) ? (20261202:20261213) : parse.(Int, ARGS)
    println("wrote ", pcr_readout_sensitivity(seeds))
end
