#!/usr/bin/env julia
# Run with the pinned producer's environments/pilot-profile project.
using Dates, Statistics
include("pilot_profile_replay_inputs.jl")

length(ARGS) == 7 ||
    error("usage: replay_pilot_spatial_scores.jl PRODUCER PANEL WEATHER GAPS RUN_DIRECTORY RUN_SHA GAPS_SHA")
producer, bundle, weather, gapfile, directory, run_sha, gaps_sha = ARGS
profile_sha(gapfile) == gaps_sha || error("Spatial gap digest mismatch")
run_record = pinned_profile_record(producer, bundle, weather, directory, run_sha)
include(abspath(producer))

panel = replay_profile_panel(bundle, weather, run_record)
profiles = verified_profile_table(directory, run_record, "profiles.csv")
parameters = verified_profile_table(directory, run_record, "parameters.csv")
gaps = Dict{Tuple{String,Date},Tuple{Float64,Float64}}()
for row in plain_csv(read(gapfile, String))
    key = (row["location_id"], Date(row["date"]))
    row["target"] == "none" && !haskey(gaps, key) || error("Invalid target or repeated spatial gap")
    gap = (parse(Float64, row["delta_x"]), parse(Float64, row["delta_z"]))
    all(isfinite, gap) || error("Nonfinite spatial gap")
    gaps[key] = gap
end
expected = Set((row.id, day) for row in panel for day in row.days)
keys(gaps) == expected || error("Spatial dates disagree with training propagation dates")
changes = map(panel) do row
    reduce(hcat, [collect(gaps[(row.id, day)]) for day in row.days])
end
weighted = map(panel, changes) do row, change
    merge(row, (; features=row.features + change))
end
centered = map(panel, changes) do row, change
    merge(row, (; features=row.features + (change .- mean(change; dims=2))))
end

csv(stdout, "law", "weather", "location_id", "week_start", "week_end", "denominator",
    "count", "expected_reports", "log_mass")
for law in ("binomial", "beta_binomial")
    point, fit = saved_weak_origin(panel, profiles, parameters, law)
    for (name, variant) in (("regional", panel), ("weighted", weighted), ("centered", centered))
        rows = exact_contributions(variant, fit)
        if name == "regional"
            score = sum(row.mass for row in rows)
            abs(score - parse(Float64, point["exact_loglikelihood"])) < 1e-8 ||
                error("Regional score differs from the saved fit for $law")
        end
        for row in rows
            week = row.week
            csv(stdout, law, name, row.id, week["week_start"], week["week_end"],
                week["denominator"], week["count"], row.mean, row.mass)
        end
    end
end
