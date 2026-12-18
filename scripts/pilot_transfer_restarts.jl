#!/usr/bin/env julia
# Independent starts for the constrained linear comparator. Use the one
# identifiable slope directly, starting afresh at each contrast.
include("pilot_transfer_profile.jl")

struct LinearContrast{W,V}
    weather::W
    offset::V
    direction::V
end

function linear_line(weather, contrast, value)
    a = contrast_axis(zeros(2), contrast)
    norm(a) > 0 || throw(ArgumentError("no linear contrast"))
    return LinearContrast(weather, a .* (value / dot(a, a)), [-a[2], a[1]] ./ norm(a))
end

model_features(weights, line::LinearContrast) =
    (line.offset .+ only(weights) .* line.direction, line.weather)

function independent_linear_fit(full, contrast, value)
    training = map(recovery_training_row.(full)) do row
        line = linear_line(row.standardised_weather, contrast, value)
        (; row..., features=line, weights=1:1)
    end
    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS)
    weights, _ = model_features(fit.weights, first(training).features)
    maximum(abs, weights) <= CLIMATE_GUARD || error("linear fit outside original weight guard")
    return (; fit..., weights), runs
end

function restart_linear(input, output)
    ispath(output) && throw(ArgumentError("choose a fresh output directory"))
    started = now(UTC)
    original = joinpath(input, "run.toml")
    record = TOML.parsefile(original)
    record["synthetic"] || error("requires a synthetic profile")
    target = record["target"]
    data = synthetic_inputs(target, record["observation_seed"] - DRAW_SEED + 1)
    all(record[k] == v for (k, v) in data.metadata) || error("synthetic settings differ")
    record["script_sha256"] == digest(joinpath(@__DIR__, "pilot_transfer_profile.jl")) ||
        error("profile script differs")
    record["julia"] == string(VERSION) && record["history_max"] == HISTORY_MAX &&
        record["environment_sha256"] == digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")) ||
        error("repeat with the same fitting settings")
    full = training_fit_panel(data.rows, "linear")
    free = only(filter(d -> d["variant"] == "linear" && d["contrast"] == "free", record["fit_diagnostics"]))
    diagnostics = Dict[]
    mkpath(output)
    path = joinpath(output, "restarts.csv")
    open(path, "w") do io
        csv(io, "target", "constraint", "objective", "gradient", "passed", "best_three_spread",
            "source_1_tuning", "source_2_tuning", "loss")
        for id in sort(collect(keys(data.targets))), value in PROFILE_GRID
            contrast = target_contrast(data.targets[id], data.reference, record["distance_p95"])
            fit, runs = independent_linear_fit(full, contrast, value)
            push!(diagnostics, record_fit("linear", id, value, fit, runs))
            r = profile_result(full, fit, runs, "linear", 0.0, contrast, value)
            csv(io, id, value, r.objective, r.gradient, r.passed, r.spread,
                r.tune1, r.tune2, r.objective - free["objective"])
        end
    end
    # Keep the generating settings and original input pins, replacing the
    # diagnostics and execution details with those of the independent refits.
    archived = !ispath(joinpath(ROOT, ".git"))
    delete!(record, "profiles_sha256")
    merge!(record, Dict("commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(), "threads" => Threads.nthreads(),
        "parent_run_sha256" => digest(original), "profile_script_sha256" => record["script_sha256"],
        "script_sha256" => digest(@__FILE__), "fit_diagnostics" => diagnostics,
        "parameterisation" => "one orthogonal slope with fixed offset, independent seeded starts",
        "restarts_sha256" => digest(path), "started_at_utc" => started, "finished_at_utc" => now(UTC)))
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) >= 2 || error("usage: pilot_transfer_restarts.jl NEW_OUTPUT_ROOT PROFILE_DIR...")
    BLAS.set_num_threads(1)
    for input in ARGS[2:end]
        restart_linear(input, joinpath(ARGS[1], basename(normpath(input))))
    end
end
