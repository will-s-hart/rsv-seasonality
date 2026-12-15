#!/usr/bin/env julia
# Run with --project=environments/pilot-profile on the synthetic recovery refits.
include("pilot_recovery_null_refit.jl")

const RECOVERY_GRID = ((2, 0.1), (2, 1.0), (4, 1.0), (4, 0.1))
const RECOVERY_NULL_SCENARIOS = ("harmonic-null", "japan-reporting-shift")

function recovery_grid_gains(gains)
    # Rows are locations in IDS order, columns are settings in RECOVERY_GRID order.
    local_maxima = vec(maximum(gains; dims=2))
    japan = Geo.is_japan.(IDS)
    japan_best = maximum(gains[collect(japan), :]; dims=1)
    us_best = maximum(gains[collect(.!japan), :]; dims=1)
    # A single setting must clear both country thresholds.
    both_countries = maximum(min.(japan_best, us_best))
    overall, index = findmax(gains)
    return (; overall, both_countries, local_maxima, index)
end

function recovery_grid_scores(directory, replicate, variants)
    rows = plain_csv(read(joinpath(directory, "locations.csv"), String))
    selected = filter(row -> parse(Int, row["replicate"]) == replicate, rows)
    keys_expected = Set((variant, id) for variant in variants for id in IDS)
    pairs = [(row["variant"], row["location_id"]) for row in selected]
    length(pairs) == length(keys_expected) && Set(pairs) == keys_expected ||
        error("Expected one score per variant and location for replicate $replicate in $directory")
    all(row -> parse(Int, row["tuning_weeks"]) == 52, selected) ||
        error("Expected 52 complete synthetic tuning weeks per location")
    scores = Dict(key => parse(Float64, row["tuning_log_score"]) for (key, row) in zip(pairs, selected))
    converged = Dict(variant => all(row -> parse(Bool, row["training_converged"]),
                                   filter(row -> row["variant"] == variant, selected)) for variant in variants)
    return (; scores, converged)
end

function synthetic_grid_summary(io, simple_directory, grid_directory, replicates)
    csv(io, "scenario", "replicate", "simple_converged", "passing_neural_settings",
        "max_location_gain", "same_setting_both_countries_gain", "max_gain_location",
        "max_gain_width", "max_gain_l2", "converged_settings_max_location_gain",
        "converged_settings_both_countries_gain", ("gain_$id" for id in IDS)...,
        ("winner_$id" for id in IDS)...)
    for scenario in RECOVERY_NULL_SCENARIOS, replicate in replicates
        key = joinpath(scenario, "replicate-$replicate")
        grid_dirs = [joinpath(grid_directory, key, "width-$width-l2-$penalty")
                     for (width, penalty) in RECOVERY_GRID]
        all(directory -> isfile(joinpath(directory, "run.toml")), grid_dirs) || continue

        simple_dir = joinpath(simple_directory, key)
        simple_record = TOML.parsefile(joinpath(simple_dir, "run.toml"))
        simple = recovery_grid_scores(simple_dir, replicate, NULL_REFIT_VARIANTS)
        simple_scores = [simple.scores[(variant, id)] for id in IDS, variant in NULL_REFIT_VARIANTS]
        best_simple = vec(maximum(simple_scores; dims=2))
        grid = map(zip(grid_dirs, RECOVERY_GRID)) do (directory, (width, penalty))
            record = TOML.parsefile(joinpath(directory, "run.toml"))
            record["synthetic"] && simple_record["synthetic"] &&
                record["scenario_weeks_sha256"] == simple_record["scenario_weeks_sha256"] &&
                record["hidden_units"] == width && record["l2_penalty"] == penalty ||
                error("Grid and simple forecasts disagree on the scenario or settings for $key")
            recovery_grid_scores(directory, replicate, ("shared_neural",))
        end
        neural_scores = [fit.scores[("shared_neural", id)] for id in IDS, fit in grid]
        gains = neural_scores .- best_simple
        summary = recovery_grid_gains(gains)
        location, configuration = Tuple(summary.index)
        simple_converged = all(values(simple.converged))
        eligible = [fit.converged["shared_neural"] for fit in grid]
        screened = if simple_converged && any(eligible)
            recovery_grid_gains(gains[:, eligible])
        else
            (; overall=missing, both_countries=missing)
        end
        variants = (NULL_REFIT_VARIANTS..., "shared_neural")
        winners = map(eachindex(IDS)) do row
            scores = (simple_scores[row, :]..., maximum(neural_scores[row, :]))
            score, candidate = findmax(scores)
            count(==(score), scores) == 1 ? variants[candidate] : "tie"
        end
        csv(io, scenario, replicate, simple_converged, count(eligible), summary.overall,
            summary.both_countries, IDS[location], RECOVERY_GRID[configuration]...,
            screened.overall, screened.both_countries, summary.local_maxima..., winners...)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 || error("usage: pilot_recovery_grid_summary.jl SIMPLE_REFITS GRID_REFITS FIRST_REPLICATE LAST_REPLICATE")
    first_replicate, last_replicate = parse.(Int, ARGS[3:4])
    1 <= first_replicate <= last_replicate || error("Invalid replicate range")
    synthetic_grid_summary(stdout, ARGS[1], ARGS[2], first_replicate:last_replicate)
end
