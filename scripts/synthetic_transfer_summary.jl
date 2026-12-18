#!/usr/bin/env julia
# Separate reporting noise from refit uncertainty. Hold every fitted parameter fixed.
include("synthetic_transfer_pooling.jl")

function conditional_scores(samples, models)
    # Counts repeat across draws. Compute each distinct mass once per native week.
    scores = zeros(length(samples))
    for (k, model) in enumerate(models)
        cache = Dict{Int,typeof(first(scores))}()
        for (j, sample) in enumerate(samples)
            obs = sample[k].observation
            count = obs isa JapanObservation ? obs.cases : obs.positives
            scores[j] += get!(cache, count) do
                observation_loglikelihood(obs, model)
            end
        end
    end
    return scores
end

function replay_transfer(fold, fit_record, row)
    model = fit_record["model"]
    settings = transfer_settings(fold.target.id, model)
    @assert model == row["model"] && fit_record["base_sha256"] == settings.config.sha256
    ids = fit_record["training_locations"]
    rows = filter(r -> r.id in ids, fold.retained)
    full = training_fit_panel(rows, settings.variant; hidden_units=settings.width, reference=fold.reference)
    i = only(findall(==(fold.donor), ids))
    donor = full[i]
    dispersion = parse(Float64, row["dispersion"])
    fit = (; weights=fit_record["weights"], shape=dispersion, concentration=dispersion)
    nuisance = fit_record["locals"][i]
    return target_predictions(fold, (; settings, fit, donor, nuisance))
end

function summarise_target(directory, sample, i, repeats, seed)
    target = IDS[i]
    path = joinpath(directory, target, "run.toml")
    run = TOML.parsefile(path)
    file = joinpath(directory, target, "scores.csv")
    @assert run["synthetic"] && run["target"] == target && digest(file) == run["scores_sha256"]
    @assert run["weather_seed"] == sample.weather_seed && run["observation_seed"] == sample.observation_seed
    @assert run["teacher_weights"] == sample.weights
    fold = transfer_fold(sample.panel, target)
    truth = sample.generated[i]
    tune = findall(r -> r["strict_period"] == "tune", fold.target.rows)
    days = reduce(vcat, fold.target.weeks[tune])
    samples = draw_pilot_recovery_observations(seed, truth.design[tune]; japan_shape=run["teacher_shape"],
        pcr_concentration=run["teacher_concentration"], replicates=repeats)
    rows = plain_csv(read(file, String))
    @assert Tuple(r["model"] for r in rows) == TRANSFER_MODELS
    forecasts = map(run["fits"], rows) do record, row
        pred = replay_transfer(fold, record, row)
        models = pred.models[tune]
        obs = fold.target.observations[tune]
        rmse = centered_response_rmse(pred.forcing[days], truth.forcing[days])
        @assert isapprox(rmse, parse(Float64, row["rmse"]); atol=1e-12)
        @assert isapprox(total_loglikelihood(obs, models), parse(Float64, row["blind"]); atol=1e-8)
        available = row["log_multiplier"] != "missing"
        adjusted = if available
            logm = parse(Float64, row["log_multiplier"])
            fixed = Geo.is_japan(target) ? scale_observation.(models, exp(logm)) :
                    scale_beta_binomial_odds.(models, logm)
            @assert isapprox(total_loglikelihood(obs, fixed), parse(Float64, row["calibrated"]); atol=1e-8)
            fixed
        end
        passed = record["gradient_maximum"] <= run["gradient_tolerance"]
        blind = passed ? conditional_scores(samples, models) : nothing
        calibrated = passed && available ? conditional_scores(samples, adjusted) : nothing
        (; row, blind, calibrated)
    end
    # Use the same eligible models on both sides when comparing the two rankings.
    eligible = findall(f -> !isnothing(f.calibrated), forecasts)
    isempty(eligible) && error("no matched comparison for $target")
    best(mode) = [argmax(k -> forecasts[k][mode][j], eligible) for j in 1:repeats]
    blind, calibrated = best(:blind), best(:calibrated)
    summaries = map(eachindex(forecasts)) do k
        f = forecasts[k]
        row = f.row
        matched = k in eligible
        (; target, model=row["model"], passed=row["passed"], matched, rmse=row["rmse"],
           weekly_rmse=row["weekly_rmse"], blind=row["blind"], calibrated=row["calibrated"],
           mean_blind=matched ? mean(f.blind) : missing,
           mean_calibrated=matched ? mean(f.calibrated) : missing,
           blind_wins=matched ? count(==(k), blind) : missing,
           calibrated_wins=matched ? count(==(k), calibrated) : missing)
    end
    return (; summaries, switches=count(blind .!= calibrated), run_sha256=digest(path))
end

function transfer_summary(directory, scenario, draw, repeats, output; targets=IDS)
    ispath(output) && error("choose a fresh summary directory")
    repeats > 0 || throw(ArgumentError("positive repetition count required"))
    started = now(UTC)
    sample = transfer_draw(scenario, draw)
    indices = [only(findall(==(id), IDS)) for id in targets]
    seeds = [sample.observation_seed * 10 + i for i in indices]
    source = joinpath(directory, "$scenario-$draw")
    results = [summarise_target(source, sample, i, repeats, seed) for (i, seed) in zip(indices, seeds)]
    mkpath(output)
    file = joinpath(output, "summary.csv")
    open(file, "w") do io
        csv(io, keys(first(first(results).summaries))...)
        for result in results, row in result.summaries
            csv(io, values(row)...)
        end
    end
    archived = !ispath(joinpath(ROOT, ".git"))
    record = Dict("synthetic" => true, "scenario" => scenario, "draw" => draw, "replicates" => repeats,
        "commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "script_sha256" => digest(@__FILE__), "summary_sha256" => digest(file),
        "settings" => "Redraw only complete 2017 weeks. Fixed training fits and target calibration.",
        "locations" => collect(targets), "seeds" => seeds, "switches" => [r.switches for r in results],
        "fit_runs_sha256" => [r.run_sha256 for r in results],
        "started_at_utc" => started, "finished_at_utc" => now(UTC))
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
    print(read(file, String))
    println("Changes of winner in target order: ", record["switches"])
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (5, 6) || error("usage: synthetic_transfer_summary.jl FITS SCENARIO DRAW REPEATS OUTPUT [TARGET]")
    BLAS.set_num_threads(1)
    transfer_summary(ARGS[1], ARGS[2], parse(Int, ARGS[3]), parse(Int, ARGS[4]), ARGS[5];
                     targets=length(ARGS) == 6 ? (ARGS[6],) : IDS)
end
