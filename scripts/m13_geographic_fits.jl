#!/usr/bin/env julia
module M13GeographicFits

using Dates, LinearAlgebra, RSVSeasonality, SHA, TOML
include("m13_paired_regional_refits.jl")
include("m13_geographic_prediction.jl")
using .M13PairedRegionalRefits.M9FittingInputs
using .M13PairedRegionalRefits.M9FittingInputs.M9BundleFormat: read_table
using .M13GeographicPrediction
const R = M13PairedRegionalRefits

const EXTRA = (; id=:kyushu_yamaguchi, country_code="JP",
    targets=("JP-35", only(f.targets for f in geographic_folds() if f.id == :kyushu)...))
const GRID = (0, 1, 10, 100)

function omission(id, kind)
    if id == EXTRA.id
        kind == "synthetic" || throw(ArgumentError("Kyushu and Yamaguchi require simulated reports"))
        return EXTRA
    end
    return only(f for f in geographic_folds() if f.id == id)
end

# A numerical failure cannot remove a smoothing candidate or a target week.
# Keep the failed comparison in the output and propagate input/programming errors.
function predict_or_missing(f)
    try
        return f()
    catch err
        isnothing(R.numerical_refit_error(err)) && rethrow()
        return missing
    end
end

function fit_retained(locations, model, record; fit_problem=R.m10_fit, starts=8, iterations=500)
    # Staging admits sites with eligible surveillance in either period.
    # Only sites fitted through 2016 have local parameters for predicting 2017.
    eligible(site, w, from, through) = from <= w.start_date <= w.end_date <= through &&
        !ismissing(weekly_observation(site, w))
    training = filter(locations) do site
        any(w -> eligible(site, w, Date(2013, 1, 1), Date(2016, 12, 31)), site.weeks)
    end
    record["training"] = [site.id for site in training]
    if isempty(training)
        record["status"] = "no_training_weeks"
        return missing
    end
    counts = record["tuning_weeks"] = Dict(site.id =>
        count(w -> eligible(site, w, Date(2017, 1, 1), Date(2017, 12, 31)), site.weeks)
        for site in training)
    if all(iszero, values(counts))
        record["status"] = "unresolved_tuning"
        return missing
    end
    candidates = record["candidates"] = Dict{String,Any}[]
    function estimate(problem; kwargs...)
        row = first(problem.panel)
        diagnostics, result = R.regional_candidate(fit_problem, problem; kwargs...)
        push!(candidates, merge(diagnostics, Dict("through" => last(row.days),
            "direction" => string(row.features.surface.direction), "smoothing" => row.features.smoothing)))
        return result
    end
    score(args...) = predict_or_missing(() -> R.tuning_logscore(args...; allow_training_only=true))
    selection = R.tune_network(training, model; grid=GRID, starts, iterations,
                               fit_problem=estimate, score_problem=score, refit_locations=locations)
    record["tuning"] = [Dict("smoothing" => t.smoothing,
        "direction" => ismissing(t.selected) ? "unavailable" : string(t.selected.direction),
        "log_score" => coalesce(t.score, "unavailable")) for t in selection.trials]
    if ismissing(selection.smoothing)
        record["status"] = "unresolved_tuning"
        return missing
    end
    record["smoothing"] = selection.smoothing
    selected = selection.refit.selected
    if ismissing(selected)
        record["status"] = "unresolved_refit"
        return missing
    end
    (; problem, result, direction) = selected
    record["direction"] = string(direction)
    record["status"] = "ok"
    record["weather_scale"] = [Dict("mean" => s.centre, "sd" => s.sd) for s in result.reference.scale]
    fit = result.fit
    locals = Dict(row.id => GeographicLocalParameters(p[1], R.opening_susceptible_fraction(p),
        exp(p[3]), p[4]) for (row, p) in zip(problem.panel, fit.locals))
    shared = (; surface=R.m10_surface(problem, result), result.reference, result.waning,
              fit.shape, fit.concentration)
    return (; shared, locals)
end

function predict_target(shared, target, parameters, _context)
    effect = target_climate_effect(shared.surface, target, shared.reference)
    japan = target.country_code == "JP"
    delay = japan ? R.DELAYS.japan : R.DELAYS.us
    dispersion = japan ? shared.shape : shared.concentration
    return predict_or_missing() do
        geographic_renewal_predictions(target, parameters, effect, R.MODEL, delay, dispersion;
            shared.waning, importation_fraction=R.IMPORTATION_FRACTION)
    end
end

function predict_pair(inputs, fold, record; kwargs...)
    (; retained, targets) = inputs
    foreach(M13GeographicPrediction._require_native_calendar, targets)
    record["retained"] = [site.id for site in retained]
    function predict_model(model)
        detail = record[string(model)] = Dict{String,Any}("status" => "no_donors")
        fit(sites) = fit_retained(sites, model, detail; kwargs...)
        result = predict_geographic_fold(fit, predict_target, fold, retained, targets)
        detail["donors"] = result.donor_ids
        return result.predictions
    end
    return (; unconstrained=predict_model(:free), monotonic=predict_model(:monotonic))
end

const HEADER = split("location_id,week_start,week_end,denominator,free_mean,free_dispersion,monotonic_mean,monotonic_dispersion", ',')
csv(io, fields...) = println(io, join(coalesce.(fields, ""), ','))
parameters(d::NB2) = (d.mu, d.phi)
parameters(d::BetaBinomialPositivity) = (d.p, d.concentration)

function weekly_parameters(predictions, key)
    series = predictions[first(key)]
    pred = ismissing(series) ? missing : get(series, key, missing)
    return ismissing(pred) ? (missing, missing) : parameters(pred.distribution)
end

function write_predictions(io, targets, pair)
    csv(io, HEADER...)
    for target in targets, week in target.weeks
        key = (target.id, week.start_date, week.end_date)
        csv(io, key..., week.denominator, weekly_parameters(pair.unconstrained, key)...,
            weekly_parameters(pair.monotonic, key)...)
    end
end

function read_predictions(path, fold)
    law = fold.country_code == "JP" ? NB2 : BetaBinomialPositivity
    series() = Dict(id => Dict() for id in fold.targets)
    pair = (; unconstrained=series(), monotonic=series())
    for row in read_table(path, HEADER)
        id = row["location_id"]
        key = (id, Date(row["week_start"]), Date(row["week_end"]))
        for (name, model) in (("free", pair.unconstrained), ("monotonic", pair.monotonic))
            haskey(model[id], key) && error("repeated prediction for $key")
            centre, dispersion = row[name * "_mean"], row[name * "_dispersion"]
            model[id][key] = if isempty(centre) && isempty(dispersion)
                missing
            else
                (; denominator=parse(Int, row["denominator"]),
                   distribution=law(parse(Float64, centre), parse(Float64, dispersion)))
            end
        end
    end
    return pair
end

# Use the full native calendar to locate the quiet week, including the
# first, straddling week. Predictions cover only complete analysis weeks.
function write_outbreaks(io, bundle, pair)
    csv(io, "location_id", "year", "season_start", "reported", "unconstrained", "monotonic")
    origin = Date(2013, 1, 1)
    for id in EXTRA.targets
        weeks = bundle[id].weeks
        starts = [Dates.value(w.start_date - origin) for w in weeks]
        native = [w.source_week_year => starts[i] for (i, w) in enumerate(weeks)
                  if i == 1 || w.source_week_year != weeks[i-1].source_week_year]
        reports = [ismissing(weekly_observation("JP", w)) ? missing : w.count / w.denominator for w in weeks]
        years = outbreak_years(starts, reports, native)
        function activity(model)
            return [first(weekly_parameters(model, (id, w.start_date, w.end_date))) /
                    w.denominator for w in weeks]
        end
        free, mono = activity(pair.unconstrained), activity(pair.monotonic)
        # A wholly unavailable model has no counts. It must not erase the
        # other series. Mask isolated gaps before searching across seasons.
        common = .!ismissing.(reports) .& (starts .>= 0)
        for prediction in (free, mono)
            all(ismissing, prediction) || (common .&= .!ismissing.(prediction))
        end
        counts(x) = seasonal_outbreaks(starts, ifelse.(common, x, missing), years)
        observed, a, b = counts(reports), counts(free), counts(mono)
        for (i, (year, days)) in enumerate(years)
            start = ismissing(days) ? missing : origin + Day(first(days))
            csv(io, id, year, start, observed[i].count, a[i].count, b[i].count)
        end
    end
end

include("m13_geographic_runs.jl")

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("Usage: m13_geographic_fits.jl BUNDLE GROUP_OR_summary OUTPUT_ROOT")
    M13GeographicFits.BLAS.set_num_threads(1)
    M13GeographicFits.run_geographic(ARGS[1], Symbol(ARGS[2]), ARGS[3])
end
