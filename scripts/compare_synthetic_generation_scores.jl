# Replay the generation-interval cases of PRs #46 and #48 with a common search.
# julia --startup-file=no --project=. scripts/compare_synthetic_generation_scores.jl
include("synthetic_reporting_generation.jl")
using TOML

const COMPARISON_SEEDS = (20261130, 20261202)
const GENERATION_VARIANTS = (
    ("baseline", MODEL),
    ("short_5_5", SHORT_GENERATION_MODEL),
    ("long_8_5", LONG_GENERATION_MODEL),
    ("short_5", RenewalModel(discretize_delay(erlang_cdf(8, 5.0), 28; first_lag=1), RECOVERY)),
    ("long_9", RenewalModel(discretize_delay(erlang_cdf(8, 9.0), 28; first_lag=1), RECOVERY)),
)

# Terms that depend on prediction from the two log masses, with signs reversed.
# A single loss accepts real expected targets and sampled targets, including observed zeros.
function count_loss(::Val{:japan}, predictions, target, other)
    return sum(zip(predictions, target.rsv)) do (mean, count)
        (count + JAPAN_DISPERSION) * log(mean + JAPAN_DISPERSION) - count * log(mean)
    end
end

function count_loss(::Val{:us}, predictions, target, other)
    return sum(zip(predictions, other, target.rsv, target.other)) do (mean, background, positive, negative)
        p = conditional_test_positivity(mean, background)
        -positive * log(p) - negative * log1p(-p)
    end
end

function sample_target(input, seed, index)
    rows = simulate_data(Xoshiro(seed + 100_000 * index), input)
    if input.location.country == :japan
        return (; rsv=getproperty.(rows, :cases), other=Float64[])
    end
    return (; rsv=getproperty.(rows, :positives),
            other=[row.denominator.tests - row.positives for row in rows])
end

function compare_generation_scores()
    results = Tuple[]
    for seed in COMPARISON_SEEDS
        inputs, _ = synthetic_location_inputs(Xoshiro(seed))
        offsets = [reporting_offsets(input, :none) for input in inputs]
        expected = [(; rsv=expected_means(i; truth_parameters(i.location)...), other=i.other_tests)
                    for i in inputs]
        sampled = [sample_target(input, seed, index) for (index, input) in enumerate(inputs)]
        for (score_type, targets) in (("expected", expected), ("sampled", sampled))
            baseline = 0.0
            for (variant, model) in GENERATION_VARIANTS
                scale, fits = fit_expected_panel(inputs, targets, offsets, model; loss=count_loss)
                score = sum(fit.score for fit in fits)
                variant == "baseline" && (baseline = score)
                push!(results, (seed, score_type, variant, mean_delay(model.generation), scale, baseline - score))
            end
        end
    end

    output = joinpath(dirname(@__DIR__), "results", "synthetic-generation-score-comparison")
    mkpath(output)
    write_csv(joinpath(output, "comparison.csv"),
              ["seed", "score_type", "kernel", "mean_generation_days", "climate_scale",
               "score_loss_from_matched_kernel"], results)
    open(joinpath(output, "run.toml"), "w") do io
        TOML.print(io, Dict("commit" => git_commit(), "tracked_changes" => git_dirty(),
                            "julia_version" => string(VERSION), "synthetic" => true,
                            "seeds" => collect(COMPARISON_SEEDS)))
    end
    println("Wrote $(length(results)) comparisons to $(output)")
end

if abspath(PROGRAM_FILE) == @__FILE__
    compare_generation_scores()
end
