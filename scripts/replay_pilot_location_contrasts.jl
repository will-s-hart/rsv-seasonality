#!/usr/bin/env julia
# Run with the pinned producer's environments/pilot-profile project.
using LinearAlgebra, Statistics
include("pilot_profile_replay_inputs.jl")

length(ARGS) == 7 || error("usage: replay_pilot_location_contrasts.jl PRODUCER PANEL WEATHER DIRECTIONS RUN_DIRECTORY RUN_SHA DIRECTIONS_SHA")
producer, bundle, weather, direction_file, directory, run_sha, direction_sha = ARGS
profile_sha(direction_file) == direction_sha || error("Direction receipt digest mismatch")
run_record = pinned_profile_record(producer, bundle, weather, directory, run_sha)
include(abspath(producer))

function contrast_steps(panel, directions)
    locations = [row.id for row in panel]
    blocks = [permutedims(row.features) for row in panel]
    centers = [vec(mean(block; dims=1)) for block in blocks]
    centered = [block .- center' for (block, center) in zip(blocks, centers)]
    total_days = sum(block -> size(block, 1), blocks)
    expected = Set((locations[a], locations[b], axis) for (a, b) in ((1, 2), (3, 4)) for axis in (1, 2))
    steps = map(directions) do record
        first, second = record["first_location"], record["second_location"]
        axis = parse(Int, record["direction"])
        key = (first, second, axis)
        key in expected || error("Unexpected or duplicate location contrast")
        delete!(expected, key)
        record["supported"] == "true" && record["lag_days"] == "0" &&
            parse(Int, record["location_days"]) == total_days || error("Direction support does not match the training panel")
        a, b = (findfirst(==(id), locations) for id in (first, second))
        common = vcat(centered[a], centered[b])
        difference = vcat(-centered[a], centered[b]) / 2
        vector = [parse(Float64, record[key]) for key in ("temperature_component", "joint_component")]
        step = parse(Float64, record["step_for_0.010_rms"])
        step > 0 && isapprox(norm(vector), 1; atol=1e-12) || error("Invalid contrast vector or scale")
        projected = -(common \ (difference * (step * vector)))
        changes = (projected - step * vector / 2, projected + step * vector / 2)
        rms = norm(vcat(centered[a] * changes[1], centered[b] * changes[2])) / sqrt(total_days)
        isapprox(rms, 0.01; atol=1e-12) || error("Direction does not give the stated daily RMS")
        return (; a, b, axis, centers=(centers[a], centers[b]), changes, rms)
    end
    isempty(expected) || error("Direction receipt does not cover all four location contrasts")
    return steps
end

function perturbed_location(row, fit, index, center, change)
    nuisance = copy(fit.locals[index])
    nuisance[1] -= dot(center, change)
    weights = copy(fit.weights)
    weights[Geo.is_japan(row.id) ? [1, 2] : [1, 3]] += change
    maximum(abs, weights) <= CLIMATE_GUARD || error("Perturbed weight lies outside the profile guard")
    return exact_contributions([row], merge(fit, (; weights, locals=[nuisance])))
end

function write_weekly_contrast(law, first, second, axis, signed_rms, rows)
    for row in rows
        week = row.week
        csv(stdout, law, first, second, axis, signed_rms, row.id, week["week_start"], week["week_end"],
            week["denominator"], week["count"], row.mean, row.mass)
    end
end

panel = replay_profile_panel(bundle, weather, run_record)
profiles = verified_profile_table(directory, run_record, "profiles.csv")
parameters = verified_profile_table(directory, run_record, "parameters.csv")
steps = contrast_steps(panel, plain_csv(read(direction_file, String)))

csv(stdout, "law", "first_location", "second_location", "axis", "signed_daily_rms", "location_id",
    "week_start", "week_end", "denominator", "count", "expected_reports", "log_mass")
for law in ("binomial", "beta_binomial")
    point, fit = saved_weak_origin(panel, profiles, parameters, law)
    base = exact_contributions(panel, fit)
    abs(sum(row.mass for row in base) - parse(Float64, point["exact_loglikelihood"])) < 1e-8 ||
        error("Baseline score differs from the saved fit for $law")
    write_weekly_contrast(law, "", "", 0, 0.0, base)
    for step in steps, scale in (-1.0, -0.1, 0.1, 1.0)
        a, b = step.a, step.b
        left = perturbed_location(panel[a], fit, a, step.centers[1], scale * step.changes[1])
        right = perturbed_location(panel[b], fit, b, step.centers[2], scale * step.changes[2])
        write_weekly_contrast(law, panel[a].id, panel[b].id, step.axis, scale * step.rms, vcat(left, right))
    end
end
