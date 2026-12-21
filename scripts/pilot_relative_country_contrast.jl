#!/usr/bin/env julia
include("pilot_shared_response_agreement.jl")

const RELATIVE_COUNTRY_CELLS = "cells.csv" => "2e05a173fea19cf0260ec3871de1435cb5d0efb5f7422d9db176a401d926f91b"
const RELATIVE_COUNTRY_MIN_DAYS = (1, 10)

function relative_country_agreement(cells)
    n = length(cells)
    n >= 2 || throw(ArgumentError("Expected at least two eligible cells"))
    concordant = discordant = tied = 0
    squared_difference = zero(first(cells).neural_ratio - first(cells).fixed_ratio)
    for i in 1:(n - 1), j in (i + 1):n
        neural_change = cells[j].neural_ratio - cells[i].neural_ratio
        fixed_change = cells[j].fixed_ratio - cells[i].fixed_ratio
        if iszero(neural_change) || iszero(fixed_change)
            tied += 1
        elseif sign(neural_change) == sign(fixed_change)
            concordant += 1
        else
            discordant += 1
        end
        squared_difference += abs2(neural_change - fixed_change)
    end
    direction_pairs = concordant + discordant
    pairs = direction_pairs + tied
    concordance = iszero(direction_pairs) ? missing : concordant / direction_pairs
    return (; cells=n, pairs, direction_pairs, concordant, discordant, tied,
            concordance, pairwise_rms_difference=sqrt(squared_difference / pairs))
end

function run_relative_country_contrast(contrast_dir, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    cells = [(; min_days=min(parse(Int, japan), parse(Int, us)),
              fixed_ratio=parse(Float64, fixed), neural_ratio=parse(Float64, neural))
             for (_, _, japan, us, fixed, neural) in agreement_rows(contrast_dir, RELATIVE_COUNTRY_CELLS...)]
    summary = map(RELATIVE_COUNTRY_MIN_DAYS) do threshold
        (; min_country_days=threshold,
           relative_country_agreement(filter(cell -> cell.min_days >= threshold, cells))...)
    end
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "source_pr" => 556,
        "input_sha256" => Dict(RELATIVE_COUNTRY_CELLS),
        "locations" => collect(LOCATIONS), "training_bounds" => string.([first(REFERENCE), last(REFERENCE)]),
        "variants" => ["fixed_mixed", "country_mixed_neural"],
        "lag_days" => 0, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "screen" => "baseline",
        "weather_bin_widths_c_g_kg" => [2, 1], "minimum_days_per_country" => collect(RELATIVE_COUNTRY_MIN_DAYS),
        "contrast" => "between-cell change in the fitted Japan-minus-US log weather multiplier",
        "weighting" => "one equal weight per unordered pair of distinct eligible cells",
        "tie_rule" => "exact equality of saved cell means in either fit; exclude from concordance, include in RMS",
        "started_at_utc" => started_at,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "relative-country-contrast"))
        open(joinpath(result, "agreement.csv"), "w") do io
            csv(io, keys(first(summary))...)
            foreach(row -> csv(io, values(row)...), summary)
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return summary
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_relative_country_contrast.jl CONTRAST_DIR NEW_OUTPUT_DIR")
    run_relative_country_contrast(ARGS...)
end
