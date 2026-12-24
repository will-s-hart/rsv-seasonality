#!/usr/bin/env julia
using Dates, Printf, Random, Statistics, TOML

module BlockScoreInputs
include("pilot_evaluation_score.jl")
end
using .BlockScoreInputs: SCORE_KEY_HEADER, SCORE_TARGETS, read_score_input,
                         read_scoring_weeks, score_digest, score_week_key

const BLOCK_RESAMPLING_PAIRS = (
    (name="Primary", baseline="predictions/temporal/harmonic", comparison="predictions/temporal/linear"),
    (name="Common harmonic dispersion",
     baseline="predictions/temporal-common-dispersion/baseline-dispersion/baseline",
     comparison="predictions/temporal-common-dispersion/baseline-dispersion/comparison"),
    (name="Common linear dispersion",
     baseline="predictions/temporal-common-dispersion/comparison-dispersion/baseline",
     comparison="predictions/temporal-common-dispersion/comparison-dispersion/comparison"),
)
const BLOCK_RESAMPLING_LOCATIONS = (
    ("JP-01", "Hokkaido", 104), ("JP-47", "Okinawa", 104),
    ("hhs1", "HHS Region 1", 103), ("hhs5", "HHS Region 5", 103),
)
const BLOCK_RESAMPLING_SEED = 20261209
const BLOCK_RESAMPLES = 10_000

function read_block_scores(directory, role, pins, prediction)
    run_bytes = read(joinpath(directory, "run.toml"))
    record = TOML.parse(String(copy(run_bytes)))
    record["synthetic"] === false && record["target"] == "none" &&
        record["screen"] == "baseline" && record["role"] == role &&
        record["prediction_run_sha256"] == pins["$prediction/run.toml"] &&
        record["prediction_sha256"] == pins["$prediction/distributions.csv"] ||
        error("Expected the frozen M5 temporal scores for $prediction")

    score_pin = record["evaluation_scores_sha256"]
    score_bytes = read_score_input(joinpath(directory, "weekly-scores.csv"), score_pin)
    scores = read_scoring_weeks(score_bytes, "$SCORE_KEY_HEADER,log_mass", prediction) do fields
        target, id, start, stop, log_mass = fields
        target == "none" || error("Expected the four-location temporal fold")
        key = score_week_key(id, start, stop, SCORE_TARGETS[target])
        mass = parse(Float64, log_mass)
        isfinite(mass) && mass <= 0 || error("Invalid log mass for $key in $prediction")
        return key, mass
    end
    inputs = Dict("weekly_scores_sha256" => score_pin, "scorer_record_sha256" => score_digest(run_bytes),
                  "scorer_commit" => record["commit"], "prediction" => prediction,
                  "observations_sha256" => record["evaluation_observations_sha256"])
    return (; scores, inputs)
end

function summarize_block_differences(weeks, differences, draws)
    annual = map((2018, 2019)) do calendar_year
        sum(difference for ((_, start, _), difference) in zip(weeks, differences)
            if year(start + Day(3)) == calendar_year)
    end
    blocks = [sum(block) for block in Iterators.partition(differences, 13)]
    total = sum(differences)
    resampled = [sum(blocks[index] for index in draw) for draw in eachcol(draws)]
    resampling = quantile(resampled, (0.025, 0.975))
    leave_one_out = extrema(total - sum(block) for block in Iterators.partition(differences, 26))
    return (; total, annual, resampling, leave_one_out)
end

includes_zero(range) = first(range) <= 0 <= last(range)
display_range(range) = @sprintf("[%+.2f, %+.2f]", range...)

function write_block_resampling_table(io, rows)
    println(io, "| Pair | Location | Weeks | Total | 2018 | 2019 | Block-resampling range | Leave-one-block-out range | Range includes zero |")
    println(io, "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |")
    for (; pair, location, n, total, annual, resampling, leave_one_out) in rows
        zero_ranges = String[]
        includes_zero(resampling) && push!(zero_ranges, "block resampling")
        includes_zero(leave_one_out) && push!(zero_ranges, "leave one out")
        zero = isempty(zero_ranges) ? "neither" : join(zero_ranges, " and ")
        @printf(io, "| %s | %s | %d | %+.2f | %+.2f | %+.2f | %s | %s | %s |\n",
                pair, location, n, total, annual..., display_range(resampling), display_range(leave_one_out), zero)
    end
    println(io, "\nTwo seasons per location. These ranges describe sensitivity to weeks within 2018–2019, hold the fitted parameters fixed, and do not measure variation between seasons.")
end

function run_block_resampling(primary_dir, common_harmonic_dir, common_linear_dir, output)
    start = now(UTC)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    root = dirname(@__DIR__)
    pin_bytes = read(joinpath(root, "data", "pilots", "m5-blind", "SHA256SUMS"))
    pins = Dict(path => digest for (digest, path) in split.(eachline(IOBuffer(pin_bytes))))

    # Each column draws eight 13-week block indices independently with replacement.
    # Reuse the draws for each location and pair.
    draws = rand(Xoshiro(BLOCK_RESAMPLING_SEED), 1:8, 8, BLOCK_RESAMPLES)
    inputs = Dict()
    rows = NamedTuple[]
    reference = nothing
    for (pair, directory) in zip(BLOCK_RESAMPLING_PAIRS, (primary_dir, common_harmonic_dir, common_linear_dir))
        baseline = read_block_scores(joinpath(directory, "baseline"), "baseline", pins, pair.baseline)
        comparison = read_block_scores(joinpath(directory, "comparison"), "comparison", pins, pair.comparison)
        isnothing(reference) && (reference = baseline)
        support = keys(reference.scores)
        support == keys(baseline.scores) == keys(comparison.scores) ||
            error("The three frozen pairs must use the same native weeks")
        reference.inputs["observations_sha256"] == baseline.inputs["observations_sha256"] ==
            comparison.inputs["observations_sha256"] || error("The score runs use different observations")
        inputs[pair.name] = Dict("baseline" => baseline.inputs, "comparison" => comparison.inputs)
        for (id, location, n) in BLOCK_RESAMPLING_LOCATIONS
            weeks = sort!([key for key in support if first(key) == id])
            length(weeks) == n || error("Expected $n frozen scored weeks at $location")
            differences = [comparison.scores[key] - baseline.scores[key] for key in weeks]
            summary = summarize_block_differences(weeks, differences, draws)
            push!(rows, (; pair=pair.name, location, n, summary...))
        end
    end

    project = Base.active_project()
    manifest = joinpath(dirname(project), "Manifest.toml")
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => score_digest(read(@__FILE__)),
        "environment_project_sha256" => score_digest(read(project)),
        "prediction_pins_sha256" => score_digest(pin_bytes), "inputs" => inputs,
        "started_at_utc" => start, "synthetic" => false, "refit" => false, "rescore" => false,
        "training_years" => collect(2013:2016), "held_out_years" => [2018, 2019],
        "locations" => [id for (id, _, _) in BLOCK_RESAMPLING_LOCATIONS],
        "screen" => "baseline", "lag_days" => 0, "year_assignment" => "native week midpoint",
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR conditional on tests",
        "contrast" => "linear weather minus harmonics", "seed" => BLOCK_RESAMPLING_SEED,
        "rng" => "Xoshiro", "resamples" => BLOCK_RESAMPLES, "resampling_block_weeks" => 13,
        "blocks_drawn_with_replacement" => 8, "percentiles" => [2.5, 97.5],
        "leave_one_out_block_weeks" => 26,
    )
    if isfile(manifest)
        record["environment_manifest_sha256"] = score_digest(read(manifest))
    else
        record["environment_manifest"] = "absent"
    end
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "resampling"))
        open(io -> write_block_resampling_table(io, rows), joinpath(result, "table.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 || error(
        "usage: julia --startup-file=no --project=. scripts/pilot_held_out_block_resampling.jl " *
        "PRIMARY_SCORE_DIR COMMON_HARMONIC_SCORE_DIR COMMON_LINEAR_SCORE_DIR NEW_OUTPUT_DIR")
    run_block_resampling(ARGS...)
end
