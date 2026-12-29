# A likelihood profile holds immunity duration fixed and re-estimates the
# entire shared climate response and all fitted surveillance and local parameters.
include("m10_synthetic.jl")

"""
    immunity_profile(rows, network::ClimateNetwork, grid; starts=2, seed=SEED,
                     iterations=500, smoothing=0, ridge=0)

Fit first at the grid point closest to 300 days on the log-duration scale,
then work outwards. Add the nearest qualified solution on that scale as an
extra start where available. Keep penalties on the network fixed across the
grid. Report the objective loss relative to the best qualified point, plus
the unpenalised likelihood at each fit. A failed fit remains in the output
with its likelihood and diagnostics, and has a missing objective loss.
"""
function immunity_profile(rows, network::ClimateNetwork, grid;
                          starts=2, seed=SEED, iterations=500, smoothing=0, ridge=0)
    days = collect(grid)
    !isempty(days) && allunique(days) &&
        all(d -> d isa Real && !(d isa Bool) && isfinite(d) && d > 0, days) ||
        throw(ArgumentError("supply distinct, positive and finite durations"))
    sort!(days; by=d -> (abs(log(d) - log(IMMUNITY_PRIOR_MEDIAN_DAYS)), d))
    newton = length(rows) <= 4 && ridge > 0
    qualified(result) = result.diagnostics["converged"] &&
                        isfinite(result.loglikelihood) && isfinite(result.fit.score)

    function fit_duration(duration, previous)
        f = m10_problem(rows, network; immunity_days=duration, smoothing, ridge)
        initial = m10_starts(f; starts, seed)
        warm_start_days = nothing
        if !isempty(previous)
            nearest = argmin(p -> abs(log(p.duration) - log(duration)), previous)
            push!(initial, copy(nearest.result.fit.z))
            warm_start_days = nearest.duration
        end
        # Without a ridge, redundant hidden units can make the dense Newton
        # trial unstable. The location-wise refinement remains available.
        result = m10_fit(f; initial, iterations, newton)
        return (; duration, result, qualified=qualified(result), warm_start_days)
    end

    fits = NamedTuple[]
    previous = NamedTuple[]
    for duration in days
        point = fit_duration(duration, previous)
        push!(fits, point)
        point.qualified && push!(previous, point)
    end
    best = maximum((p.result.fit.score for p in previous); init=-Inf)
    sort!(fits; by=p -> p.duration)
    return map(fits) do p
        (; p..., loss=p.qualified ? best - p.result.fit.score : missing)
    end
end

function example_immunity_profile(output; penalised)
    ispath(output) && error("choose a fresh output folder")
    started = now(UTC)
    rows = monotonic_example(; locations=2, prefectures=1)
    network = ClimateNetwork(2)
    smoothing, ridge = penalised ? (1.0, 0.1) : (0.0, 0.0)
    starts, iterations = 2, 500
    record = example_record(rows, started, starts, iterations)
    record["smoothing"] = smoothing
    record["ridge"] = ridge
    record["units"] = network.units
    record["direction"] = string(network.direction)
    record["dense_newton"] = penalised
    record["immunity_grid_days"] = collect(200:50:450)
    record["warm_start"] = "nearest qualified duration on the log scale"
    record["profile_source_sha256"] = digest(@__FILE__)
    elapsed = @elapsed profile = immunity_profile(rows, network, record["immunity_grid_days"];
                                                   starts, iterations, smoothing, ridge)
    record["elapsed_seconds"] = elapsed
    mkdir(output)
    open(joinpath(output, "profile.csv"), "w") do io
        csv(io, "immunity_days", "qualified", "log_likelihood", "penalised_log_likelihood",
            "objective_loss")
        for p in profile
            csv(io, p.duration, p.qualified, p.result.loglikelihood, p.result.fit.score,
                coalesce(p.loss, ""))
            fit_record = p.result.diagnostics
            fit_record["coordinates"] = p.result.fit.z
            fit_record["log_likelihood"] = p.result.loglikelihood
            if !isnothing(p.warm_start_days)
                fit_record["warm_start_days"] = p.warm_start_days
            end
            fit_record["start_diagnostics"] = [Dict("objective" => -r.score,
                "gradient_maximum" => r.gradient_maximum, "iterations" => r.iterations)
                for r in p.result.runs]
            record["models"][string(p.duration)] = fit_record
        end
    end

    open(joinpath(output, "weekly.csv"), "w") do io
        csv(io, "immunity_days", "qualified", "id", "week_start", "observed",
            "generating_mean", "fitted_mean")
        for p in profile, (row, predicted) in zip(rows, p.result.predictions)
            for (i, week) in enumerate(row.weeks)
                obs = row.observations[i]
                observed = obs isa JapanObservation ? obs.cases : obs.positives
                csv(io, p.duration, p.qualified, row.id, row.days[first(week)], observed,
                    row.true_expected[i], predicted.expected[i])
            end
        end
    end
    open(joinpath(output, "daily.csv"), "w") do io
        csv(io, "immunity_days", "qualified", "id", "date",
            "generating_log_effect", "fitted_log_effect")
        for p in profile, (row, predicted) in zip(rows, p.result.predictions)
            for i in row.climate.reference_days
                csv(io, p.duration, p.qualified, row.id, row.days[i], row.truth[i], predicted.effect[i])
            end
        end
    end
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: m12_immunity_profile.jl unpenalised|penalised NEW_OUTPUT")
    mode = first(ARGS)
    mode in ("unpenalised", "penalised") || error("choose unpenalised or penalised")
    BLAS.set_num_threads(1)
    example_immunity_profile(last(ARGS); penalised=mode == "penalised")
end
