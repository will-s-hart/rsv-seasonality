#!/usr/bin/env julia

module M12SimulationBatch

using RSVSeasonality: observation_draws, climate_rises
include("m10_synthetic.jl")

const NETWORK_MODELS = (:free, :monotonic, :varying)
const FORMULAS = (
    linear=ClimateFormula(:linear),
    linear_product=ClimateFormula(:linear; interaction=true),
    quadratic=ClimateFormula(:quadratic),
    quadratic_product=ClimateFormula(:quadratic; interaction=true),
    minimum=ClimateFormula(:minimum),
)
const BUNDLE_FILES = ("locations.csv", "hhs_members.csv", "weather_daily.csv",
                      "state_population_daily.csv", "demography_daily.csv", "coverage.csv",
                      "weekly.csv")
const PENDING_FIT = Dict("status" => "pending")
const DETECTION_HEADER =
    "scenario,simulation_id,fit_status,unconstrained_loglik,monotonic_loglik,supported_interior_minimum"

nonnegative(x) = x isa Real && !(x isa Bool) && isfinite(x) && x >= 0
positive_int(x) = x isa Int && x > 0
directions(model) = model === :monotonic ? (:increasing, :decreasing) : (:free,)
file_hash(path) = bytes2hex(open(sha256, path))
write_toml(io, record) = TOML.print(io, record; sorted=true)

function atomic_write(write_file, path; scratch=dirname(path))
    mktemp(scratch) do temporary, io
        write_file(io)
        close(io)
        Base.Filesystem.rename(temporary, path)
    end
end

function check_keys(table, allowed)
    unknown = setdiff(keys(table), allowed)
    isempty(unknown) || error("unknown batch plan fields: $(join(sort!(collect(unknown)), ", "))")
end

function read_configuration(raw, role)
    check_keys(raw, ("name", "models", "rainfall", "japan_baseline_change", "units",
                     "starts", "iterations", "seed", "immunity_days", "smoothing"))
    name = raw["name"]
    occursin(r"^[A-Za-z0-9][A-Za-z0-9_-]*$", name) || error("invalid configuration name: $name")
    models = Symbol.(raw["models"])
    allowed = role === :smoothing ? NETWORK_MODELS : (NETWORK_MODELS..., keys(FORMULAS)...)
    !isempty(models) && allunique(models) && all(in(allowed), models) ||
        error("$name: expected distinct models from $allowed")
    rainfall = get(raw, "rainfall", false)
    change = get(raw, "japan_baseline_change", false)
    rainfall isa Bool && change isa Bool || error("$name: expected Boolean rainfall and baseline-change settings")
    rainfall && any(model -> haskey(FORMULAS, model), models) &&
        error("$name: the regional formulas use temperature and humidity")
    units = get(raw, "units", 4)
    ClimateNetwork(units; rainfall)
    starts = get(raw, "starts", 8)
    iterations = get(raw, "iterations", 500)
    seed = get(raw, "seed", SEED)
    positive_int(starts) && positive_int(iterations) && seed isa Int && seed >= 0 ||
        error("$name: expected positive integer starts and iterations and a nonnegative integer seed")
    immunity_days = get(raw, "immunity_days", nothing)
    isnothing(immunity_days) || (nonnegative(immunity_days) && immunity_days > 0) ||
        error("$name: expected positive fixed immunity duration")
    smoothing = get(raw, "smoothing", Dict())
    Set(Symbol.(keys(smoothing))) == Set(filter(in(NETWORK_MODELS), models)) ||
        error("$name: supply smoothing for each listed network model")
    function strengths(model)
        haskey(FORMULAS, model) && return [0.0]
        value = smoothing[string(model)]
        values = role === :smoothing ? value : [value]
        values isa Vector && !isempty(values) && all(nonnegative, values) ||
            error("$name: expected finite nonnegative smoothing for $model")
        grid = [iszero(x) ? 0.0 : Float64(x) for x in values]
        all(isfinite, grid) && allunique(grid) || error("$name: expected distinct finite strengths")
        return sort!(grid)
    end
    if :varying in models
        :free in models || error("$name: varying needs the paired free fit")
        role === :smoothing && strengths(:varying) != strengths(:free) &&
            error("$name: varying and free need the same candidate strengths")
    end
    # A varying fit uses the free fit as one of its starts.
    ordered_models = sort(models; by=model -> model !== :free)
    jobs = [(; model, direction, strength) for model in ordered_models
            for strength in strengths(model) for direction in directions(model)]
    return (; name, models, rainfall, change, units, starts, iterations, seed, immunity_days, jobs)
end

function read_batch_plan(path)
    bytes = read(path)
    plan_hash = bytes2hex(sha256(bytes))
    raw = TOML.parse(String(bytes))
    check_keys(raw, ("role", "dataset", "configuration"))
    role = Symbol(raw["role"])
    role in (:smoothing, :calibration, :evaluation) || error("expected one simulation role")
    datasets = map(raw["dataset"]) do dataset
        check_keys(dataset, ("scenario", "index", "reporting", "panel"))
        scenario, index = Symbol(dataset["scenario"]), dataset["index"]
        positive_int(index) || error("expected a positive integer replicate index")
        reporting = Symbol(get(dataset, "reporting", "constant"))
        draws = observation_draws(scenario, role, index)
        draw = only(filter(d -> d.reporting == reporting, draws))
        directory = abspath(dirname(path), dataset["panel"])
        return (; scenario, index, directory, draw...)
    end
    configurations = [read_configuration(config, role) for config in raw["configuration"]]
    !isempty(datasets) && allunique(d.simulation_id for d in datasets) ||
        error("expected distinct planned simulation IDs")
    !isempty(configurations) && allunique(c.name for c in configurations) ||
        error("expected distinct configuration names")
    return (; role, datasets, configurations, raw, plan_hash)
end

function execution_record()
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    revision = readchomp(`git -C $ROOT rev-parse HEAD`)
    diff = read(`git -C $ROOT diff --no-ext-diff --binary HEAD -- scripts src`)
    return Dict("code_revision" => revision, "uncommitted_changes" => !isempty(diff),
        "working_diff_sha256" => bytes2hex(sha256(diff)), "runner_sha256" => file_hash(@__FILE__),
        "julia_version" => string(VERSION), "environment_manifest_sha256" => file_hash(manifest),
        "julia_threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "history_max" => HISTORY_MAX)
end

function pin_record(path, record)
    if isfile(path)
        TOML.parsefile(path) == record || error("settings or inputs differ from the saved record at $path")
    else
        atomic_write(io -> write_toml(io, record), path)
    end
end

function load_simulation(dataset, role, output)
    directory = joinpath(dataset.directory, dataset.simulation_id)
    run_path = joinpath(dataset.directory, "run.toml")
    manifest_path = joinpath(directory, "manifest.toml")
    isfile(run_path) && isfile(manifest_path) || return nothing
    run, manifest = TOML.parsefile.((run_path, manifest_path))
    run["data_kind"] == manifest["data_kind"] == "synthetic" &&
        manifest["schema_version"] == 1 && manifest["simulation_id"] == dataset.simulation_id &&
        run["role"] == string(role) && run["scenario"] == string(dataset.scenario) &&
        run["replicate_index"] == dataset.index || error("simulation identity differs from the plan")
    draw = only(d for d in run["draws"] if d["simulation_id"] == dataset.simulation_id)
    files = manifest["files"]
    draw["seed"] == dataset.seed && draw["reporting"] == string(dataset.reporting) &&
        draw["weekly_sha256"] == files["weekly.csv"] || error("draw metadata differs from the plan")
    for name in BUNDLE_FILES
        declared = name == "weekly.csv" ? draw["weekly_sha256"] : run["input_sha256"]["m9/$name"]
        file = joinpath(directory, name)
        files[name] == declared == file_hash(file) || error("simulation input differs from recorded $name")
    end
    hashes = merge(Dict(name => files[name] for name in BUNDLE_FILES),
                   Dict("simulation_run.toml" => file_hash(run_path),
                        "manifest.toml" => file_hash(manifest_path)))
    pin = joinpath(output, "inputs", dataset.simulation_id * ".toml")
    pin_record(pin, Dict("input_sha256" => hashes, "observation_seed" => dataset.seed,
                         "panel" => dataset.directory))
    bundle = read_m9_bundle(directory)
    [site.id for site in bundle.locations] == run["locations"] || error("simulation location order differs")
    return bundle
end

job_path(output, config, dataset, job) =
    joinpath(output, "fits", config.name, dataset.simulation_id, string(job.model),
             string(job.direction), string(job.strength))

function selected_monotonic(increasing, decreasing)
    all(record -> record["status"] == "ok", (increasing, decreasing)) || return nothing
    return increasing["objective"] <= decreasing["objective"] ? increasing : decreasing
end

function write_progress(output, plan, records)
    find_record(config, dataset, job) =
        get(records, job_path(output, config, dataset, job), PENDING_FIT)
    atomic_write(joinpath(output, "fits.csv")) do io
        csv(io, "role", "scenario", "simulation_id", "reporting", "configuration", "model",
            "direction", "smoothing", "status", "checkpoint")
        for dataset in plan.datasets, config in plan.configurations, job in config.jobs
            path = job_path(output, config, dataset, job)
            csv(io, plan.role, dataset.scenario, dataset.simulation_id, dataset.reporting, config.name,
                job.model, job.direction, job.strength, get(records, path, PENDING_FIT)["status"], relpath(path, output))
        end
    end
    plan.role === :smoothing && return
    for config in plan.configurations
        all(in(config.models), (:free, :monotonic)) || continue
        free, increasing, decreasing = [only(j for j in config.jobs if (j.model, j.direction) == pair)
            for pair in ((:free, :free), (:monotonic, :increasing), (:monotonic, :decreasing))]
        atomic_write(joinpath(output, config.name * "-comparison.csv")) do io
            println(io, DETECTION_HEADER)
            for dataset in plan.datasets
                dataset.reporting === :between_location_reporting && continue
                unconstrained = find_record(config, dataset, free)
                monotonic = selected_monotonic(find_record(config, dataset, increasing),
                                               find_record(config, dataset, decreasing))
                free_ok, monotonic_ok = unconstrained["status"] == "ok", !isnothing(monotonic)
                comparison = if free_ok && monotonic_ok
                    "ok"
                elseif free_ok
                    "monotonic_unusable"
                elseif monotonic_ok
                    "unconstrained_unusable"
                else
                    "both_unusable"
                end
                scenario = dataset.reporting === :constant ? dataset.scenario : dataset.reporting
                shape = plan.role === :evaluation ? get(unconstrained, "supported_interior_minimum", "") : ""
                csv(io, scenario, dataset.simulation_id, comparison,
                    comparison == "ok" ? unconstrained["log_likelihood"] : "",
                    comparison == "ok" ? monotonic["log_likelihood"] : "", shape)
            end
        end
    end
end

function write_fitted_series(output, panel, result)
    open(joinpath(output, "weekly.csv"), "w") do weekly
        open(joinpath(output, "daily.csv"), "w") do daily
            csv(weekly, "location_id", "week_start", "week_end", "simulated_count", "exposure", "fitted_count")
            csv(daily, "location_id", "date", "fitted_log_climate_effect")
            for (row, prediction) in zip(panel, result.predictions)
                row.id == prediction.id || error("prediction location order changed")
                for (week, obs, expected) in zip(row.weeks, row.observations, prediction.expected)
                    reported, exposure = obs isa JapanObservation ?
                        (obs.cases, obs.sites.network_sites) : (obs.positives, obs.denominator.tests)
                    csv(weekly, row.id, row.days[first(week)], row.days[last(week)], reported, exposure, expected)
                end
                for (day, effect) in zip(row.days, prediction.effect)
                    csv(daily, row.id, day, effect)
                end
            end
        end
    end
end

function local_warm_start(problem, shared_coordinates)
    surface = first(problem.panel).features.surface
    common = climate_parameters(surface.network)
    new_coefficients = surface.network.units + length(problem.panel)
    coordinates = vcat(shared_coordinates[1:common], zeros(eltype(shared_coordinates), new_coefficients),
                       shared_coordinates[(common + 1):end])
    length(coordinates) == length(problem.slots) || error("shared fit has incompatible coordinates")
    return coordinates
end

function write_tuning_scores(output, problem, result, locations)
    io = IOBuffer()
    csv(io, "location_id", "week_start", "log_score")
    total = tuning_logscore(problem, result, locations;
                            record_week=(id, week, score) -> csv(io, id, week, score))
    if !ismissing(total) && isfinite(total)
        write(joinpath(output, "tuning.csv"), take!(io))
    end
    return total
end

function fit_simulation_job(output, panel, locations, config, job, role, started, shared_fit)
    starts = config.starts
    surface = if haskey(FORMULAS, job.model)
        FORMULAS[job.model]
    else
        network = ClimateNetwork(config.units; job.direction, config.rainfall)
        job.model === :varying ? LocationNetwork(network) : network
    end
    problem = m10_problem(panel, surface; smoothing=job.strength, config.change, config.immunity_days)
    result = if isnothing(shared_fit)
        m10_fit(problem; starts, config.seed, config.iterations)
    else
        initial = m10_starts(problem; starts, config.seed)
        pushfirst!(initial, local_warm_start(problem, shared_fit["coordinates"]))
        starts = length(initial)
        m10_fit(problem; starts, initial, config.seed, config.iterations)
    end
    diagnostics = result.diagnostics
    qualified = diagnostics["converged"] && isfinite(result.fit.score) && isfinite(result.loglikelihood)
    record = merge(m10_record(panel, started, starts, config.iterations), diagnostics)
    delete!(record, "models")
    if !isnothing(shared_fit)
        record["first_start"] = "paired free fit with zero location inputs"
        record["shared_fit_smoothing"] = shared_fit["smoothing"]
    end
    merge!(record, Dict(
        "data_kind" => "synthetic", "status" => qualified ? "ok" : "unusable",
        "model" => string(job.model), "direction" => string(job.direction),
        "smoothing" => job.strength, "units" => surface isa ClimateFormula ? 0 : config.units,
        "rainfall" => config.rainfall, "change" => config.change, "ridge" => problem.settings.l2_penalty,
        "deviation_l2_penalty" => problem.settings.deviation_l2_penalty,
        "optimiser_seed" => config.seed, "log_likelihood" => result.loglikelihood,
        "coordinates" => result.fit.z, "climate_log_centre" => result.reference.centre,
        "weather_scale" => [Dict("centre" => scale.centre, "sd" => scale.sd)
                            for scale in result.reference.scale]))
    write_training_fit(output, problem.panel, result.fit, result.runs, record;
                       result.waning, reproduction_number_floor=0.5)
    write_fitted_series(output, panel, result)
    if qualified && role === :smoothing
        write_tuning_scores(output, problem, result, locations)
    elseif qualified && job.model === :free && role === :evaluation
        curve = m10_surface(problem, result)
        rises = climate_rises(x -> curve(nothing, x), [row.climate for row in panel])
        shape = rises.supported_interior_minimum
        ismissing(shape) || (record["supported_interior_minimum"] = shape)
    end
    record["series_sha256"] = Dict(name => file_hash(joinpath(output, name))
                                  for name in readdir(output) if name != "run.toml")
    return record
end

fit_interrupted(failure) = failure isa InterruptException
fit_interrupted(failure::CompositeException) = any(fit_interrupted, failure.exceptions)
fit_interrupted(failure::TaskFailedException) =
    any(entry -> fit_interrupted(entry.exception), Base.current_exceptions(failure.task))

function checkpoint_fit(fit, output, path, panel, locations, config, job, dataset, role, shared_fit)
    started = now(UTC)
    mktempdir(output; prefix=".fit-") do temporary
        staging = mkdir(joinpath(temporary, "checkpoint"))
        record = try
            if !isnothing(shared_fit) && shared_fit["status"] != "ok"
                Dict{String,Any}("status" => "blocked", "reason" => "paired free fit is unusable")
            else
                fit(staging, panel, locations, config, job, role, started, shared_fit)
            end
        catch failure
            (fit_interrupted(failure) || failure isa Union{SystemError,Base.IOError}) && rethrow()
            @error "Simulation fit failed" dataset.simulation_id config.name job exception=(failure, catch_backtrace())
            # Discard any partially written fit series. Keep the failure record.
            staging = mkdir(joinpath(temporary, "failure"))
            Dict{String,Any}("status" => "error", "error" => sprint(showerror, failure))
        end
        merge!(record, Dict("data_kind" => "synthetic", "simulation_id" => dataset.simulation_id,
            "role" => string(role),
            "configuration" => config.name, "model" => string(job.model),
            "direction" => string(job.direction), "smoothing" => job.strength,
            "started_at_utc" => started, "finished_at_utc" => now(UTC)))
        # Resume reads the small decision record instead of every fit's start
        # and parameter-bound diagnostics across the full simulation panel.
        summary = Dict(key => record[key] for key in
                       ("status", "objective", "log_likelihood", "supported_interior_minimum",
                        "coordinates", "smoothing") if haskey(record, key))
        open(io -> write_toml(io, record), joinpath(staging, "run.toml"), "w")
        open(io -> write_toml(io, summary), joinpath(staging, "status.toml"), "w")
        mkpath(dirname(path))
        Base.Filesystem.rename(staging, path)
        return summary
    end
end

function with_batch_lock(run, output)
    # The open descriptor owns the lock and releases it even on process death.
    # Keep the file so a second process always locks the same inode.
    open(joinpath(output, ".batch.lock"), "a") do lock
        exclusive_nonblocking = 2 | 4 # LOCK_EX | LOCK_NB on Unix
        status = ccall(:flock, Cint, (Cint, Cint), fd(lock), exclusive_nonblocking)
        systemerror("cannot lock simulation batch at $output", status != 0)
        return run()
    end
end

function run_batch(path, output; fit=fit_simulation_job)
    plan = read_batch_plan(abspath(path))
    output = mkpath(abspath(output))
    with_batch_lock(output) do
        identity = Dict("data_kind" => "synthetic", "schema_version" => 1,
                        "plan_sha256" => plan.plan_hash,
                        "execution" => execution_record(), "plan" => plan.raw,
                        "resolved_panels" => Dict(d.simulation_id => d.directory for d in plan.datasets))
        record_path = joinpath(output, "run.toml")
        staging = joinpath(output, ".staging")
        if isfile(record_path)
            run = TOML.parsefile(record_path)
            run["identity"] == identity || error("batch plan or execution settings changed")
        else
            all(in((".batch.lock", ".staging")), readdir(output)) || error("choose an empty batch directory")
            run = Dict{String,Any}("identity" => identity, "started_at_utc" => now(UTC))
            atomic_write(io -> write_toml(io, run), record_path; scratch=mkpath(staging))
        end
        # No fit is published from here until its result directory is complete.
        rm(staging; force=true, recursive=true)
        mkdir(staging)
        mkpath(joinpath(output, "inputs"))
        records = Dict{String,Dict{String,Any}}()
        for dataset in plan.datasets, config in plan.configurations, job in config.jobs
            destination = job_path(output, config, dataset, job)
            if isdir(destination)
                records[destination] = TOML.parsefile(joinpath(destination, "status.toml"))
            end
        end
        write_progress(output, plan, records)
        through = Date(plan.role === :smoothing ? 2016 : 2017, 12, 31)
        try
            for dataset in plan.datasets
                pending(config, job) = !haskey(records, job_path(output, config, dataset, job))
                any(pending(config, job) for config in plan.configurations for job in config.jobs) || continue
                bundle = load_simulation(dataset, plan.role, output)
                isnothing(bundle) && continue
                inputs = Dict{Bool,Any}()
                for config in plan.configurations
                    any(job -> pending(config, job), config.jobs) || continue
                    locations, panel = get!(inputs, config.rainfall) do
                        retained = available_locations(bundle; config.rainfall)
                        retained, m10_inputs(retained; through, config.rainfall).panel
                    end
                    for job in config.jobs
                        pending(config, job) || continue
                        destination = job_path(output, config, dataset, job)
                        shared_fit = if job.model === :varying
                            shared = only(j for j in config.jobs if j.model === :free &&
                                          (plan.role !== :smoothing || j.strength == job.strength))
                            records[job_path(output, config, dataset, shared)]
                        else
                            nothing
                        end
                        records[destination] = checkpoint_fit(fit, staging, destination, panel, locations,
                                                              config, job, dataset, plan.role, shared_fit)
                    end
                end
                write_progress(output, plan, records)
            end
        finally
            write_progress(output, plan, records)
            run["last_updated_at_utc"] = now(UTC)
            atomic_write(io -> write_toml(io, run), record_path; scratch=staging)
        end
        planned = length(plan.datasets) * sum(c -> length(c.jobs), plan.configurations)
        statuses = [record["status"] for record in values(records)]
        println("Fits: ", count(==("ok"), statuses), " usable, ",
                count(==("unusable"), statuses), " unusable, ",
                count(==("error"), statuses), " errors, ", count(==("blocked"), statuses), " blocked, ",
                planned - length(records), " pending")
    end
    return nothing
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("Usage: m12_simulation_batch.jl PLAN.toml OUTPUT")
    M12SimulationBatch.BLAS.set_num_threads(1)
    M12SimulationBatch.run_batch(ARGS...)
end
