# Read one synthetic draw from m12_simulation_panel.jl. The parent directory
# shares daily truth across draws, but weekly means depend on reporting.
using .M9FittingInputs.M9BundleFormat: read_table

function recovery_inputs(directory)
    directory = realpath(directory)
    parent = dirname(directory)
    manifest = TOML.parsefile(joinpath(directory, "manifest.toml"))
    manifest["data_kind"] == "synthetic" || error("recovery requires a synthetic bundle")
    id = manifest["simulation_id"]
    run = TOML.parsefile(joinpath(parent, "run.toml"))
    run["data_kind"] == "synthetic" || error("expected a simulation run")
    draw = only(filter(d -> d["simulation_id"] == id, run["draws"]))
    files = manifest["files"]
    files["weekly.csv"] == draw["weekly_sha256"] || error("draw does not match simulation")
    # Bind the fitted covariates and exposures to the same simulation as the
    # generating curves. In particular, different draws can have identical dates.
    for (name, hash) in files
        name == "weekly.csv" || hash == run["input_sha256"]["m9/$name"] ||
            error("simulation covariates differ for $name")
        digest(joinpath(directory, name)) == hash || error("changed simulation file $name")
    end
    for name in ("daily_truth.csv", "weekly_truth.csv")
        digest(joinpath(parent, name)) == run["truth_sha256"][name] ||
            error("changed simulation file $name")
    end

    bundle = read_m9_bundle(directory)
    panel = m10_inputs(bundle.locations).panel
    [r.id for r in panel] == run["locations"] || error("different simulation locations")
    rows = with_generating_series(panel, parent, id)
    metadata = Dict("synthetic" => true, "simulation_id" => id,
        "generator" => run["scenario"], "generator_seed" => draw["seed"],
        "reporting" => draw["reporting"], "role" => run["role"],
        "replicate_index" => run["replicate_index"], "generating_daily_waning" => run["daily_waning"],
        "inputs_sha256" => merge(files, run["truth_sha256"],
            Dict("manifest.toml" => digest(joinpath(directory, "manifest.toml")),
                 "simulation_run.toml" => digest(joinpath(parent, "run.toml")))))
    return (; panel, rows, metadata)
end

function with_generating_series(panel, parent, id)
    daily = read_table(joinpath(parent, "daily_truth.csv"),
        split("location_id,date,log_climate_effect,log_baseline,log_calendar_effect,log_reproduction_potential,infections,susceptible_at_day_start", ','))
    weekly = read_table(joinpath(parent, "weekly_truth.csv"),
        split("simulation_id,location_id,week_start,week_end,delayed_infections,reporting_signal,expected_count", ','))
    effects = Dict{Tuple{String,Date},Float64}()
    for r in daily
        key = (r["location_id"], Date(r["date"]))
        haskey(effects, key) && error("duplicate simulated day $key")
        effects[key] = parse(Float64, r["log_climate_effect"])
    end
    means = Dict{Tuple{String,Date,Date},String}()
    for r in weekly
        r["simulation_id"] == id || continue
        key = (r["location_id"], Date(r["week_start"]), Date(r["week_end"]))
        haskey(means, key) && error("duplicate simulated week $key")
        means[key] = r["expected_count"]
    end
    return map(panel) do row
        truth = [effects[(row.id, day)] for day in row.days]
        # Use only complete weeks with a count and positive exposure. A blank
        # expectation on such a week is an error, never a reason to drop it.
        true_expected = [parse(Float64, means[(row.id, row.days[first(w)], row.days[last(w)])])
                         for w in row.weeks]
        all(isfinite, truth) && all(x -> isfinite(x) && x >= 0, true_expected) ||
            error("invalid generating values for $(row.id)")
        (; row..., truth, true_expected)
    end
end
