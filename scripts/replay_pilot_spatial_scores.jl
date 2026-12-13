#!/usr/bin/env julia
# Run with the pinned producer's environments/pilot-profile project.
using Dates, SHA, Statistics, TOML

length(ARGS) == 7 ||
    error("usage: replay_pilot_spatial_scores.jl PRODUCER PANEL WEATHER GAPS RUN_DIRECTORY RUN_SHA GAPS_SHA")
producer, bundle, weather, gapfile, directory, run_sha, gaps_sha = ARGS
sha(path) = bytes2hex(open(sha256, path))
record = joinpath(directory, "run.toml")
sha(record) == run_sha || error("Run digest mismatch")
run_record = TOML.parsefile(record)
run_record["target"] == "none" && run_record["training_only"] === true &&
    run_record["synthetic"] === false && run_record["lag_days"] == 0 &&
    run_record["screen"] == "baseline" && run_record["design"] == "mixed" &&
    run_record["japan_site_adjustment"] == "none" && run_record["pcr_background"] == "reported_tests" ||
    error("Expected the four-location mixed, lag-zero training profile with unadjusted reporting")
sha(producer) == run_record["script_sha256"] || error("Producer script digest mismatch")
producer_root = dirname(dirname(abspath(producer)))
environment = joinpath(producer_root, "environments", "pilot-profile")
normpath(Base.active_project()) == joinpath(environment, "Project.toml") ||
    error("Run with the producer's pilot-profile project")
sha(joinpath(environment, "Manifest.toml")) == run_record["environment_sha256"] ||
    error("Producer environment digest mismatch")
for (name, pin) in run_record["source_sha256"]
    sha(joinpath(producer_root, "src", name)) == pin || error("Producer source digest mismatch for $name")
end
sha(weather) == run_record["weather_sha256"] || error("Weather digest mismatch")
sha(gapfile) == gaps_sha || error("Spatial gap digest mismatch")
sha(joinpath(bundle, "weekly.csv")) == run_record["weekly_sha256"] || error("Panel digest mismatch")
for (id, pin) in run_record["demography_sha256"]
    sha(joinpath(bundle, "demography", "$id.csv")) == pin || error("Demography digest mismatch for $id")
end

include(abspath(producer))

function verified_table(name)
    path = joinpath(directory, name)
    sha(path) == run_record["output_sha256"][name] || error("Run member digest mismatch for $name")
    return plain_csv(read(path, String))
end

panel, _, exported = load_panel(bundle, weather, "baseline", 0)
bytes2hex(sha256(exported)) == run_record["output_sha256"]["training-observations.csv"] ||
    error("Rebuilt training rows disagree with the producing record")
profiles, parameters = verified_table("profiles.csv"), verified_table("parameters.csv")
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
    point = only(filter(row -> (row["path"], row["index"], row["law"]) == ("weak", "3", law), profiles))
    weights = [parse(Float64, point[field]) for field in ("temperature", "japan_joint", "us_joint")]
    locals = map(panel) do row
        localfit = only(filter(r -> (r["path"], r["index"], r["law"], r["location_id"]) ==
                                      ("weak", "3", law, row.id), parameters))
        [parse(Float64, localfit["log_intercept"]),
         parse(Float64, localfit["susceptible_share_of_uninfected"]),
         log(parse(Float64, localfit["daily_history_fraction"])),
         log(parse(Float64, localfit["reporting_scale"]))]
    end
    concentration = parse(Float64, point["concentration"])
    fit = (; weights, locals, concentration=isinf(concentration) ? nothing : concentration)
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
