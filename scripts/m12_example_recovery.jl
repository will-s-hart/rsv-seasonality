# A worked example with one synthetic draw, independent of the study's
# calibration and evaluation replicates. Compare expected surveillance.
include("m10_synthetic.jl")

function recovery_series(row, effect, expected)
    reference = row.climate.reference_days
    days = Dates.value.(row.days[reference])
    week_starts = [Dates.value(row.days[first(w)]) for w in row.weeks]
    exposure = [obs isa JapanObservation ? obs.sites.network_sites : obs.denominator.tests
                for obs in row.observations]
    return (; row.id, days, effect=effect[reference], week_starts, activity=expected ./ exposure)
end

function example_recovery(output)
    ispath(output) && error("choose a fresh output folder")
    started = now(UTC)
    rows = monotonic_example()
    truth = [recovery_series(r, r.truth, r.true_expected) for r in rows]
    years = [y => (Dates.value(Date(y, 1, 1)):Dates.value(Date(y, 12, 31))) for y in 2013:2015]
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=0.25)
    starts, iterations = 2, 500
    record = example_record(rows, started, starts, iterations)
    record["outbreak_rule"] = Dict(string(k) => v for (k, v) in pairs(rule))
    # The shared settings below differ across the network and the four formulas.
    delete!(record, "smoothing")
    delete!(record, "ridge")
    delete!(record, "units")
    mkdir(output)
    open(joinpath(output, "recovery.csv"), "w") do io
        csv(io, "model", "id", "year", "rmse", "generated_count", "fitted_count", "absolute_count_error")
        for (label, model) in (("network", ClimateNetwork()),
                              ("linear", ClimateFormula(:linear)),
                              ("linear_product", ClimateFormula(:linear; interaction=true)),
                              ("quadratic", ClimateFormula(:quadratic)),
                              ("quadratic_product", ClimateFormula(:quadratic; interaction=true)))
            result = m10_fit(m10_problem(rows, model); starts, iterations)
            describe_fit(label, result, rows; details=false)
            d = result.diagnostics
            d["coordinates"] = result.fit.z
            d["log_likelihood"] = result.loglikelihood
            d["units"] = model isa ClimateNetwork ? model.units : 0
            d["smoothing"] = model isa ClimateNetwork ? 1.0 : 0.0
            d["ridge"] = model isa ClimateNetwork ? 0.1 : 0.0
            d["start_diagnostics"] = [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum,
                                          "iterations" => r.iterations) for r in result.runs]
            record["models"][label] = d
            d["converged"] || continue
            fitted = map(rows, result.predictions) do row, p
                row.id == p.id || error("location order changed")
                recovery_series(row, p.effect, p.expected)
            end
            results = climate_recovery(truth, fitted, years; rule...)
            for r in results
                csv(io, label, (ismissing(v) ? "" : v for v in values(r))...)
            end
            errors = collect(skipmissing([r.absolute_count_error for r in results]))
            println(label, " matched location-years=", length(errors), " absolute count errors=", errors)
        end
    end
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    example_recovery(only(ARGS))
end
