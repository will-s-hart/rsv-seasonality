# Fit the same shared network and four formulas on one synthetic draw.
include("m10_synthetic.jl")
include("m12_recovery_inputs.jl")
using RSVSeasonality: PROVISIONAL_OUTBREAK_RULE

const RECOVERY_MODELS = (
    network=ClimateNetwork(),
    linear=ClimateFormula(:linear),
    linear_product=ClimateFormula(:linear; interaction=true),
    quadratic=ClimateFormula(:quadratic),
    quadratic_product=ClimateFormula(:quadratic; interaction=true),
)

function recovery_series(row, effect, expected)
    reference = row.climate.reference_days
    days = Dates.value.(row.days[reference])
    week_starts = [Dates.value(row.days[first(w)]) for w in row.weeks]
    exposure = [obs isa JapanObservation ? obs.sites.network_sites : obs.denominator.tests
                for obs in row.observations]
    return (; row.id, days, effect=effect[reference], week_starts, activity=expected ./ exposure)
end

function example_recovery(output)
    started = now(UTC)
    rows = monotonic_example()
    record = example_record(rows, started, 2, 500)
    return fit_recovery(output, rows, rows, record, RECOVERY_MODELS, 1.0)
end

function panel_recovery(directory, output, smoothing, starts; model="all")
    started = now(UTC)
    starts > 0 || error("expected positive number of starts")
    smoothing in (0, 1, 10, 100) || error("expected a smoothing strength from the proposed grid")
    models = model == "all" ? RECOVERY_MODELS : RECOVERY_MODELS[(Symbol(model),)]
    (; panel, rows, metadata) = recovery_inputs(directory)
    record = merge(m10_record(panel, started, starts, 500), metadata)
    return fit_recovery(output, panel, rows, record, models, smoothing)
end

# Keep all planned location-years in the table even when a fit fails the
# gradient or bound checks. A missing count on a converged fit means a gap
# in the native calendar or insufficient surrounding weeks.
function recovery_errors(truth, rows, result, years)
    if !result.diagnostics["converged"]
        return [(; id=r.id, year=y, rmse=missing, generated_count=missing,
                 fitted_count=missing, absolute_count_error=missing)
                for r in truth for (y, _) in years]
    end
    fitted = map(rows, result.predictions) do row, p
        row.id == p.id || error("location order changed")
        recovery_series(row, p.effect, p.expected)
    end
    return climate_recovery(truth, fitted, years; PROVISIONAL_OUTBREAK_RULE...)
end

function fit_recovery(output, panel, rows, record, models, smoothing)
    ispath(output) && error("choose a fresh output folder")
    truth = [recovery_series(r, r.truth, r.true_expected) for r in rows]
    years = [y => (Dates.value(Date(y, 1, 1)):Dates.value(Date(y, 12, 31)))
             for y in 2013:year(last(first(rows).days))]
    record["outbreak_rule"] = Dict{String,Any}(string(k) => (v isa Rational ? float(v) : v)
                                                for (k, v) in pairs(PROVISIONAL_OUTBREAK_RULE))
    # The settings below differ across the network and the four formulas.
    for key in ("smoothing", "ridge", "units")
        delete!(record, key)
    end
    mkdir(output)
    fits = Dict{String,Any}()
    open(joinpath(output, "recovery.csv"), "w") do io
        csv(io, "model", "id", "year", "rmse", "generated_count", "fitted_count",
            "absolute_count_error", "converged")
        for (name, model) in pairs(models)
            label = string(name)
            strength = model isa ClimateNetwork ? smoothing : 0.0
            problem = m10_problem(panel, model; smoothing=strength, immunity_days=WANING_DAYS)
            result = m10_fit(problem;
                             starts=record["starts"], iterations=record["maximum_iterations"])
            describe_fit(label, result, rows; details=false)
            d = result.diagnostics
            d["coordinates"] = result.fit.z
            d["log_likelihood"] = result.loglikelihood
            d["units"] = model isa ClimateNetwork ? model.units : 0
            d["smoothing"] = strength
            d["ridge"] = model isa ClimateNetwork ? 0.1 : 0.0
            d["start_diagnostics"] = [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum,
                                          "iterations" => r.iterations) for r in result.runs]
            record["models"][label] = d
            fits[label] = result
            results = recovery_errors(truth, rows, result, years)
            for r in results
                csv(io, label, (ismissing(v) ? "" : v for v in values(r))..., d["converged"])
            end
            errors = collect(skipmissing([r.absolute_count_error for r in results]))
            println(label, " matched location-years=", length(errors), " absolute count errors=", errors)
        end
    end
    # Use model order for the columns, including unqualified fits for inspection.
    write_comparison(output, rows, NamedTuple{keys(models)}(Tuple(fits[string(k)] for k in keys(models))))
    record["series_sha256"] = Dict(file => digest(joinpath(output, file))
                                    for file in ("weekly.csv", "daily.csv", "recovery.csv"))
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if length(ARGS) == 1
        example_recovery(only(ARGS))
    elseif length(ARGS) == 6 && first(ARGS) == "--panel"
        panel_recovery(ARGS[2], ARGS[3], parse(Float64, ARGS[4]), parse(Int, ARGS[5]); model=ARGS[6])
    else
        error("usage: m12_example_recovery.jl [--panel DRAW] OUTPUT [SMOOTHING STARTS MODEL]")
    end
end
