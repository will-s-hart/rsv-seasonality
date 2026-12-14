using SHA, TOML

profile_sha(path) = bytes2hex(open(sha256, path))

function pinned_profile_record(producer, bundle, weather, directory, run_sha)
    record = joinpath(directory, "run.toml")
    profile_sha(record) == run_sha || error("Run digest mismatch")
    run_record = TOML.parsefile(record)
    run_record["target"] == "none" && run_record["training_only"] === true &&
        run_record["synthetic"] === false && run_record["lag_days"] == 0 &&
        run_record["screen"] == "baseline" && run_record["design"] == "mixed" &&
        run_record["japan_site_adjustment"] == "none" && run_record["pcr_background"] == "reported_tests" ||
        error("Expected the four-location mixed, lag-zero training profile with unadjusted reporting")
    profile_sha(producer) == run_record["script_sha256"] || error("Producer script digest mismatch")
    producer_root = dirname(dirname(abspath(producer)))
    environment = joinpath(producer_root, "environments", "pilot-profile")
    normpath(Base.active_project()) == joinpath(environment, "Project.toml") ||
        error("Run with the producer's pilot-profile project")
    profile_sha(joinpath(environment, "Manifest.toml")) == run_record["environment_sha256"] ||
        error("Producer environment digest mismatch")
    for (name, pin) in run_record["source_sha256"]
        profile_sha(joinpath(producer_root, "src", name)) == pin || error("Producer source digest mismatch for $name")
    end
    profile_sha(weather) == run_record["weather_sha256"] || error("Weather digest mismatch")
    profile_sha(joinpath(bundle, "weekly.csv")) == run_record["weekly_sha256"] || error("Panel digest mismatch")
    for (id, pin) in run_record["demography_sha256"]
        profile_sha(joinpath(bundle, "demography", "$id.csv")) == pin || error("Demography digest mismatch for $id")
    end
    return run_record
end

function verified_profile_table(directory, run_record, name)
    path = joinpath(directory, name)
    profile_sha(path) == run_record["output_sha256"][name] || error("Run member digest mismatch for $name")
    return plain_csv(read(path, String))
end

function replay_profile_panel(bundle, weather, run_record)
    panel, _, exported = load_panel(bundle, weather, "baseline", 0)
    bytes2hex(sha256(exported)) == run_record["output_sha256"]["training-observations.csv"] ||
        error("Rebuilt training rows disagree with the producing record")
    return panel
end

function saved_weak_origin(panel, profiles, parameters, law)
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
    return point, fit
end
