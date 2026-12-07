#!/usr/bin/env julia
# Compare sampled change-point fits using the common score and profile search.
include("compare_synthetic_generation_scores.jl")

function stepped_target(input, seed, index, epoch)
    rng = Xoshiro(seed + 100_000 * index)
    offsets = reporting_offsets(input, epoch)
    means = expected_means(input; truth_parameters(input.location)...) .* offsets.rsv_multiplier
    if input.location.country == :japan
        return (; rsv=[sample_reports(rng, NB2(mean, JAPAN_DISPERSION)) for mean in means],
                other=Float64[])
    end
    observations = [(sample_poisson(rng, mean), sample_poisson(rng, background))
                    for (mean, background) in zip(means, offsets.other)]
    return (; rsv=first.(observations), other=last.(observations))
end

function fit_observation_cases(seed)
    inputs, _ = synthetic_location_inputs(Xoshiro(seed))
    offsets = Dict(epoch => [reporting_offsets(input, epoch) for input in inputs]
                   for epoch in (:none, :japan, :us))
    baseline = [sample_target(input, seed, index) for (index, input) in enumerate(inputs)]
    scale, fits = fit_expected_panel(inputs, baseline, offsets[:none], MODEL; loss=count_loss)
    summaries = [("baseline", "matched", scale, sum(fit.score for fit in fits), 0.0)]
    rows = [(seed, "baseline", "matched", input.location.id, fit.intercept,
             fit.log_rate, fit.score) for (input, fit) in zip(inputs, fits)]
    for (scenario, epoch) in (("japan_reporting_step", :japan), ("us_testing_step", :us))
        targets = [input.location.country == epoch ? stepped_target(input, seed, index, epoch) :
                   baseline[index] for (index, input) in enumerate(inputs)]
        known_scale, known = fit_expected_panel(inputs, targets, offsets[epoch], MODEL; loss=count_loss)
        known_score = sum(fit.score for fit in known)
        ignored_scale, ignored = fit_expected_panel(inputs, targets, offsets[:none], MODEL; loss=count_loss)
        for (label, selected, fitted) in (
            ("known_step", known_scale, known), ("ignored_step", ignored_scale, ignored),
        )
            score = sum(fit.score for fit in fitted)
            push!(summaries, (scenario, label, selected, score, known_score - score))
            for (input, fit) in zip(inputs, fitted)
                push!(rows, (seed, scenario, label, input.location.id, fit.intercept, fit.log_rate, fit.score))
            end
        end
    end
    return [(seed, row...) for row in summaries], rows
end

function observation_sensitivity_main(args)
    seeds = if isempty(args)
        COMPARISON_SEEDS
    elseif length(args) == 2 && first(args) == "--seed"
        (parse(Int, args[2]),)
    else
        throw(ArgumentError("usage: synthetic_observation_sensitivity.jl [--seed N]"))
    end
    results = map(fit_observation_cases, seeds)
    summary = reduce(vcat, first.(results))
    fits = reduce(vcat, last.(results))
    run_name = length(seeds) == 1 ? "seed-$(first(seeds))" : "two-seeds"
    output = joinpath(dirname(@__DIR__), "results", "synthetic-observation-sensitivity", run_name)
    mkpath(output)
    write_csv(joinpath(output, "fits.csv"),
              ["seed", "scenario", "fit", "climate_scale", "score_without_constants", "loss_from_known"], summary)
    write_csv(joinpath(output, "locations.csv"),
              ["seed", "scenario", "fit", "location", "intercept", "log_ascertainment",
               "score_without_constants"], fits)
    open(joinpath(output, "run.toml"), "w") do io
        TOML.print(io, Dict("commit" => git_commit(), "tracked_changes" => git_dirty(),
                            "julia_version" => string(VERSION), "synthetic" => true,
                            "seeds" => collect(seeds), "epoch_start" => string(EPOCH_START),
                            "epoch_multiplier" => EPOCH_MULTIPLIER))
    end
    println("Wrote $(length(summary)) sampled comparisons to $(output)")
end

if abspath(PROGRAM_FILE) == @__FILE__
    observation_sensitivity_main(ARGS)
end
