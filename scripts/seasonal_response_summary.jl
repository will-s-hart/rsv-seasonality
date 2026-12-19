#!/usr/bin/env julia
include("pilot_seasonal_response.jl")

# Redraw only the tuning counts. Reuse a given week's log mass for every
# occurrence of the same count, especially for the larger PCR denominators.
function repeated_scores(row, means, fit, observations)
    scores = zeros(length(observations))
    weeks = findall(w -> w["strict_period"] == "tune", row.rows)
    length(weeks) == 52 || error("Incomplete tuning calendar")
    for (j, k) in enumerate(weeks)
        cache = Dict{Int, Float64}()
        for (i, sample) in enumerate(observations)
            obs = sample[j]
            count = obs isa JapanObservation ? obs.cases : obs.positives
            scores[i] += get!(cache, count) do
                exact_training_mass(obs, means[k], fit)
            end
        end
    end
    return scores
end

# Invert unrestricted_training_fit's parameter packing, retaining its guard
# against mixing up local and shared networks via the original score replay.
function restored_response(f, rows)
    z = f["parameters"]
    n = maximum(r -> last(r.weights), rows)
    k = length(rows)
    locals = [decode_local(view(z, n+4i-3:n+4i)) for i in 1:k]
    shape = any(r -> Geo.is_japan(r.id), rows) ?
        exp(bounded(z[n+4k+1], log.(JAPAN_SHAPE_BOUNDS)...)) : nothing
    concentration = any(r -> !Geo.is_japan(r.id), rows) ?
        exp(bounded(z[end], log.(KAPPA_BOUNDS)...)) : nothing
    return (; weights=z[1:n], locals, shape, concentration)
end

# The same generated weeks enter every model. Keep the original counts as
# the first sample so each reported score can be checked before summarising.
function rescore_response(directory, repetitions)
    repetitions >= 2 || throw(ArgumentError("at least two redraws required"))
    started = now(UTC)
    runfile = joinpath(directory, "run.toml")
    record = TOML.parsefile(runfile)
    record["synthetic"] || error("Only synthetic redraws are supported")
    output = joinpath(directory, "redraw")
    ispath(output) && error("Choose a fresh redraw directory")
    seed = record["observation_seed"] + 10000
    fixture = linear_fixture(record["weather_seed"])
    data = response_draw(fixture, record["truth"], record["observation_seed"])
    tuning = filter(w -> w.week_start in TUNING_PERIOD, data.design)
    samples = draw_pilot_recovery_observations(seed, tuning;
        japan_shape=15, pcr_concentration=350, replicates=repetitions)
    observed = Dict(row.id => [[row.observations[k] for k in eachindex(row.rows)
        if row.rows[k]["strict_period"] == "tune"]] for row in data.panel)
    for id in IDS
        append!(observed[id], [[w.observation for w in sample if w.location_id == id] for sample in samples])
    end
    original = plain_csv(read(joinpath(directory, "scores.csv"), String))
    index = Dict((r["model"], r["location"]) => r for r in original)
    mkdir(output)
    open(joinpath(output, "contrasts.csv"), "w") do io
        csv(io, "model", "location", "passed", "input_gain", "output_gain", "mean_input_gain",
            "mean_output_gain", "input_mcse", "output_mcse", "input_wins", "output_wins",
            "input_only_wins", "output_only_wins", "averaging_mean", "averaging_rms",
            "signal_rms", "anomaly_rmse")
        for f in record["fit_diagnostics"]
            model = f["model"]
            println(model, " gradient ", f["gradient_maximum"], " spread ", f["best_three_spread"])
            model == "no_climate" && continue
            group = filter(row -> row.id in f["locations"], data.panel)
            rows = response_panel(group, data.reference, model)
            switched = response_panel(seasonal_inputs.(group, "switch"), data.reference, model)
            fit = restored_response(f, rows)
            for (i, row) in enumerate(rows)
                base = index[model, row.id]
                totals = rescore_location(row, switched[i], fit, i, model, observed[row.id])
                for (s, field) in zip(totals, ("tune_score", "input_score", "output_score"))
                    isapprox(first(s), parse(Float64, base[field]); atol=1e-6, rtol=0) ||
                        error("Saved $model score did not reproduce")
                end
                a, b = (totals.daily .- s for s in (totals.input, totals.output))
                x, y = a[2:end], b[2:end]
                csv(io, model, row.id, f["converged"], first(a), first(b), mean(x), mean(y),
                    std(x)/sqrt(repetitions), std(y)/sqrt(repetitions), count(>(0), x), count(>(0), y),
                    count((x .> 0) .& (y .< 0)), count((y .> 0) .& (x .< 0)), totals.gap,
                    base["averaging_rms"], base["signal_rms"], base["anomaly_rmse"])
            end
        end
    end
    archived = !ispath(joinpath(ROOT, ".git"))
    redraw = Dict("synthetic" => true, "fit_run_sha256" => digest(runfile),
        "commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(),
        "fit_configuration" => record, "seed" => seed, "repetitions" => repetitions,
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => started, "finished_at_utc" => now(UTC))
    open(io -> TOML.print(io, redraw; sorted=true), joinpath(output, "run.toml"), "w")
end

function rescore_location(row, switched, fit, i, model, observations)
    (; daily, average_input, average_output, dates) = switch_forcings(row, switched, fit, model)
    function scores(forcing)
        means = forcing_means(row, fit.locals[i], forcing)
        return repeated_scores(row, means, fit, observations)
    end
    return (; daily=scores(daily), input=scores(average_input), output=scores(average_output),
             gap=mean(average_input[dates] .- average_output[dates]))
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: seasonal_response_summary.jl FIT_DIRECTORY REDRAWS")
    rescore_response(ARGS[1], parse(Int, ARGS[2]))
end
