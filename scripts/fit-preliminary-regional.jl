# Run with the regional fitter's pinned pilot-profile environment.
length(ARGS) == 3 || error("usage: fit-preliminary-regional.jl FITTER_CHECKOUT M9_BUNDLE NEW_OUTPUT")
fitter, source, output = abspath.(ARGS)
include(joinpath(fitter, "scripts", "m10_preliminary.jl"))

function fit_preliminary_regional(source, output)
    ispath(output) && error("choose a new output directory")
    BLAS.set_num_threads(1)
    started = now(UTC)
    bundle = read_m9_bundle(source)
    bundle.data_kind == "empirical" || error("expected the 2013–2017 empirical bundle")
    sites = preliminary_locations(bundle)
    grid, starts, iterations = (0, 1, 10, 100), 8, 500
    comparison = tune_network(sites, :free; grid, starts, iterations)
    rows = m10_inputs(sites).panel
    record = m10_record(rows, started, starts, iterations)
    record["variant"] = "preliminary_shared_free"
    record["synthetic"] = false
    record["script_sha256"] = digest(@__FILE__)
    record["tuning_bounds"] = ["2017-01-01", "2017-12-31"]
    record["tuning_training_bounds"] = ["2013-01-01", "2016-12-31"]
    record["tuning_weeks_by_location"] = Dict(
        row.id => count(w -> row.days[first(w)] >= Date(2017, 1, 1), row.weeks) for row in rows)
    record["smoothing_grid"] = collect(grid)
    record["smoothing_tie_rule"] = "choose the smaller multiplier"
    record["smoothing_trials"] = map(collect(comparison.trials)) do trial
        (; problem, result) = only(trial.candidates)
        summarize(fit) = Dict("penalised_log_likelihood" => fit.score,
                              "maximum_absolute_gradient" => fit.gradient_maximum)
        summary = merge(summarize(result.fit), Dict(
            "smoothing" => trial.smoothing,
            "training_weeks" => sum(row -> length(row.weeks), problem.panel),
            "training_log_likelihood" => result.loglikelihood,
            "converged" => result.diagnostics["converged"],
            "starts" => summarize.(result.runs)))
        ismissing(trial.score) || (summary["tuning_log_score"] = trial.score)
        return summary
    end
    files = ("manifest.toml", "locations.csv", "hhs_members.csv", "coverage.csv", "weekly.csv",
             "weather_daily.csv", "demography_daily.csv", "state_population_daily.csv")
    record["inputs_sha256"] = Dict(file => digest(joinpath(source, file)) for file in files)
    record["finished_at_utc"] = now(UTC)
    mkdir(output)
    if ismissing(comparison.smoothing)
        delete!(record, "smoothing")
        open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
        error("smoothing selection unavailable, see run.toml")
    end

    (; problem, result) = only(comparison.refit.candidates)
    record["smoothing"] = comparison.smoothing
    record["log_climate_centre"] = result.reference.centre
    record["weather_scale"] = [Dict("mean" => v.centre, "sd" => v.sd) for v in result.reference.scale]
    write_training_fit(output, problem.panel, result.fit, result.runs, record;
                       waning=problem.settings.waning, reproduction_number_floor=0.5)
    result.diagnostics["converged"] || error("unresolved full refit, see run.toml")

    series = map(preliminary_series, rows, result.predictions, [site.name for site in sites])
    open(joinpath(output, "weekly.csv"), "w") do io
        csv(io, "location", "week_start", "week_end", "observed_count", "exposure",
            "fitted_count", "observed_rate", "fitted_rate", "climate_multiplier")
        for (row, prediction, plotted) in zip(rows, result.predictions, series)
            for (i, (week, obs)) in enumerate(zip(row.weeks, row.observations))
                count, exposure = obs isa JapanObservation ?
                    (obs.cases, obs.sites.network_sites) : (obs.positives, obs.denominator.tests)
                csv(io, row.id, row.days[first(week)], row.days[last(week)], count, exposure,
                    prediction.expected[i], plotted.observed[i], plotted.fitted[i], plotted.climate[i])
            end
        end
    end
    open(io -> preliminary_svg(io, series; synthetic=false), joinpath(output, "preliminary.svg"), "w")
end

fit_preliminary_regional(source, output)
