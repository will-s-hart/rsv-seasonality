# Included in M13GeographicFits. Each group can run independently. Join
# predictions only from the same input bundle and fitting specification.
digest(path) = bytes2hex(open(sha256, path))

function run_record(directory, bundle, id, started; starts, iterations, fit_problem)
    project = dirname(Base.active_project())
    revision = get(ENV, "RSV_SOURCE_COMMIT", nothing)
    dirty = !isnothing(revision) || !isempty(readchomp(`git -C $(R.ROOT) status --porcelain`))
    isnothing(revision) && (revision = readchomp(`git -C $(R.ROOT) rev-parse HEAD`))
    inputs = Dict(name => digest(joinpath(directory, name)) for name in R.BUNDLE_INPUTS)
    settings = Dict("optimiser" => string(nameof(fit_problem)), "starts" => starts, "initial_iterations" => iterations,
        "seed" => R.SEED, "units" => 4, "grid" => collect(GRID), "ridge" => 0.1,
        "rainfall" => false, "japan_baseline_change" => false, "immunity_estimated" => true,
        "training_start" => Date(2013, 1, 1), "training_end" => Date(2016, 12, 31),
        "tuning_year" => 2017, "refit_end" => Date(2017, 12, 31),
        "screen" => "complete native weeks with counts and positive exposure",
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "lag_days" => 0,
        "history_max" => R.HISTORY_MAX, "gradient_tolerance" => R.TRAINING_GRADIENT_TOLERANCE,
        "daily_importation_fraction" => R.IMPORTATION_FRACTION,
        "immunity_prior_median_days" => R.IMMUNITY_PRIOR_MEDIAN_DAYS,
        "immunity_prior_log_sd" => R.IMMUNITY_PRIOR_LOG_SD)
    return Dict{String,Any}("group" => string(id), "data_kind" => bundle.data_kind,
        "commit" => revision, "tracked_changes" => dirty, "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(project, "Manifest.toml")),
        "inputs_sha256" => inputs, "settings" => settings, "started_at_utc" => started,
        "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads())
end

function collect_predictions(root, record)
    pairs = Dict()
    sources = record["group_records_sha256"] = Dict{String,String}()
    for fold in geographic_folds()
        group = string(fold.id)
        directory = joinpath(root, group)
        path = joinpath(directory, "run.toml")
        isfile(path) || continue
        run = TOML.parsefile(path)
        run["group"] == group && all(run[k] == record[k] for k in
            ("inputs_sha256", "settings", "commit", "environment_sha256")) ||
            error("incompatible geographic run for $group")
        weekly = joinpath(directory, "weekly.csv")
        digest(weekly) == run["predictions_sha256"] || error("changed predictions for $group")
        pairs[fold.id] = read_predictions(weekly, fold)
        sources[group] = digest(path)
    end
    return pairs
end

function export_summary(output, bundle, pairs, simulation_id)
    targets = [target for fold in geographic_folds()
               for target in geographic_fold_inputs(bundle, fold).targets]
    observations = Dict(t.id => geographic_observations(bundle[t.id]) for t in targets)
    comparison = summarize_geographic_predictions(targets, observations, pairs)
    write_geographic_gains(output, comparison)
    if !isnothing(simulation_id)
        open(joinpath(output, "geographic-pass.csv"), "w") do io
            write_geographic_pass(io, [simulation_id => comparison.geographic_pass])
        end
    end
    return comparison
end

"""Fit one omitted group, or collect completed groups with :summary."""
function run_geographic(directory, id, root; fit_problem=R.m10_fit, starts=8, iterations=500)
    started = now(UTC)
    manifest = TOML.parsefile(joinpath(directory, "manifest.toml"))
    kind = manifest["data_kind"]
    kind in ("synthetic", "empirical") || throw(ArgumentError("unknown bundle data kind"))
    fold = id == :summary ? nothing : omission(id, kind)
    output = joinpath(root, string(id))
    ispath(output) && throw(ArgumentError("choose a fresh output for $id"))
    bundle = read_m9_bundle(directory)
    record = run_record(directory, bundle, id, started; starts, iterations, fit_problem)
    mkpath(root)
    mktempdir(root) do scratch
        result = mkdir(joinpath(scratch, "result"))
        if id == :summary
            pairs = collect_predictions(root, record)
            simulation_id = kind == "synthetic" ? get(manifest, "simulation_id", nothing) : nothing
            export_summary(result, bundle, pairs, simulation_id)
        else
            inputs = geographic_fold_inputs(bundle, fold)
            pair = predict_pair(inputs, fold, record; fit_problem, starts, iterations)
            path = joinpath(result, "weekly.csv")
            open(io -> write_predictions(io, inputs.targets, pair), path, "w")
            record["predictions_sha256"] = digest(path)
            if id == EXTRA.id
                open(io -> write_outbreaks(io, bundle, pair), joinpath(result, "outbreaks.csv"), "w")
            end
        end
        record["finished_at_utc"] = now(UTC)
        R.write_refit_record(joinpath(result, "run.toml"), record)
        mv(result, output)
    end
    return output
end
