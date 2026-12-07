#!/usr/bin/env julia
# Run from the repository root with --project=. and an optional synthetic seed.
include("synthetic_climate_pooling.jl")
using LinearAlgebra: svd
using TOML

# The US block of the separate design has two columns. A location intercept
# can absorb each column's mean. Include every day that drove a scored week.
function us_readout_design(panel, training)
    last_day = last(WEEKS[:us][last(training)])
    blocks = map(panel) do row
        features = hcat(row.features.temperature[1:last_day], row.features.joint[1:last_day])
        features .- sum(features; dims=1) ./ last_day
    end
    decomposition = svd(reduce(vcat, blocks))
    direction = decomposition.V[:, end]
    direction[1] > 0 && (direction = -direction)
    return (; direction, singular_values=decomposition.S, days_per_location=last_day)
end

function us_profile_candidates(direction)
    a, b = true_weights(:us)
    candidates = [(path="weak", displacement=k/40, a=a+k/40*direction[1], b=b+k/40*direction[2])
                  for k in -10:10]
    # The two exact coarse-grid alternatives need not lie on the singular vector.
    # Here positive distance along (-1, 1)/sqrt(2) decreases the first weight.
    for delta in (-0.125, 0.125)
        push!(candidates, (path="same_sum", displacement=sqrt(2)*delta, a=a-delta, b=b+delta))
    end
    return candidates
end

function fit_us_readout_profile(seed; results_root=joinpath(dirname(@__DIR__), "results"))
    # Generate all four locations in the original RNG order before selecting the US.
    panel = filter(row -> row.location.country == :us, synthetic_pooling_panel(seed))
    training = complete_weeks(:us, TRAIN_START, TRAIN_END)
    tuning = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))
    tuning_days = model_day(Date(2017, 1, 1)):model_day(Date(2017, 12, 31))
    design = us_readout_design(panel, training)
    candidates = us_profile_candidates(design.direction)
    output = joinpath(results_root, "synthetic-us-readout-profile", "seed-$seed")
    mkpath(output)

    summaries = []
    open(joinpath(output, "weekly.csv"), "w") do io
        println(io, "path,displacement,temperature_weight,joint_weight,location,split,week_index,week_start,week_end,positives,tests,probability,loglikelihood")
        for c in candidates
            scores = Dict(:train => 0.0, :tune => 0.0)
            squared_error = 0.0
            for row in panel
                response = readout(row.features, c.a, c.b)
                inputs = pooling_inputs(row.location, response)
                models = weekly_models(inputs; truth_parameters(row.location)...)
                squared_error += sum(abs2, response[tuning_days] .- row.truth[tuning_days])
                for (split, weeks) in ((:train, training), (:tune, tuning)), w in weeks
                    interval = WEEKS[:us][w]
                    obs = row.data[w]
                    ll = observation_loglikelihood(obs, models[w])
                    scores[split] += ll
                    # Julia's default float strings round-trip, including the PCR probabilities.
                    println(io, join((c.path, c.displacement, c.a, c.b, row.location.id, split, w,
                                      DATES[first(interval)], DATES[last(interval)], obs.positives,
                                      obs.denominator.tests, models[w].p, ll), ','))
                end
            end
            rmse = sqrt(squared_error / (length(panel) * length(tuning_days)))
            push!(summaries, (c.path, c.displacement, c.a, c.b, scores[:train], scores[:tune], rmse))
        end
    end
    open(joinpath(output, "profile.csv"), "w") do io
        println(io, "path,displacement,temperature_weight,joint_weight,training_loglikelihood,tuning_loglikelihood,tuning_daily_response_rmse")
        foreach(row -> println(io, join(row, ',')), summaries)
    end

    locations = Dict()
    for row in panel
        location = row.location
        opening = initial_state(location)
        locations[location.id] = Dict("intercept" => location.intercept,
            "ascertainment" => location.ascertainment, "mean_weekly_other_tests" => location.other_tests,
            "importation" => importation(location), "opening_susceptible" => opening.susceptible,
            "prehistory" => opening.prehistory)
    end
    record = Dict("synthetic" => true, "script" => "scripts/synthetic_us_readout_profile.jl",
                  "seed" => seed, "commit" => git_commit(), "tracked_changes" => git_dirty(),
                  "julia" => string(VERSION), "model_start" => MODEL_START,
                  "design_end" => DATES[design.days_per_location],
                  "design_days_per_location" => design.days_per_location,
                  "weak_unit_direction" => design.direction, "singular_values" => design.singular_values,
                  "coefficient_order" => ["temperature_weight", "joint_weight"],
                  "training_location_weeks" => length(panel)*length(training),
                  "tuning_location_weeks" => length(panel)*length(tuning),
                  "nuisance_fit" => "fixed generating values", "observation_family" => "binomial",
                  "waning_days" => TRUE_WANING_DAYS,
                  "climate_scale" => TRUE_CLIMATE_SCALE, "other_test_scale" => 1.0,
                  "locations" => locations)
    open(io -> TOML.print(io, record), joinpath(output, "run.toml"), "w")
    return output
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) <= 1 || error("usage: synthetic_us_readout_profile.jl [integer-seed]")
    println("wrote ", fit_us_readout_profile(isempty(ARGS) ? 20261206 : parse(Int, only(ARGS))))
end
