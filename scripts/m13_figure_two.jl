#!/usr/bin/env julia
module FigureTwo

using Dates, Statistics, Printf
include("m12_humidity_contrast_support.jl")
using .M12HumidityContrastSupport.M9FittingInputs: M9BundleFormat
include("m12_climate_fit_agreement.jl")
using .M9BundleFormat: read_table
using .M12ClimateFitAgreement: compare_climate_fits

const SERIES = (:shared, :monotonic, :varying, :larger)
const LABELS = ("Shared network", "Monotonic network")
const HEADER = "location_id,date,model,source,index,multiplier,lower,upper,paired_draws"
csv(io, xs...) = println(io, join(coalesce.(xs, ""), ','))
finite(x) = !ismissing(x) && isfinite(x)

# Every fit supplies the centred effects on the original observed days,
# including the resampled fits. Never join weather from resampled blocks.
function week_effect(fit, id, midpoint)
    ismissing(fit) && return missing
    days = [get(fit.centred_log_effect, (id, midpoint + Day(i)), missing) for i in -3:3]
    return all(finite, days) ? exp(mean(days)) : missing
end

function intervals(draws, id, midpoint)
    pairs = [(week_effect(d.shared, id, midpoint), week_effect(d.varying, id, midpoint))
             for d in draws if !ismissing(d) && !ismissing(d.shared) && !ismissing(d.varying) &&
                                d.shared.qualified && d.varying.qualified]
    filter!(p -> all(finite, p), pairs)
    bounds(i) = length(pairs) < 2 ? (missing, missing) :
                Tuple(quantile([p[i] for p in pairs], [0.025, 0.975]))
    return (; shared=bounds(1), varying=bounds(2), n=length(pairs))
end

"""
Write the climate paths for native week midpoints, with one pointwise
interval per main fit and separate lines for the qualifying unsmoothed
starts. Rank on the full panel's eligible weeks, even for a two-site plot.
Use the fit records of compare_climate_fits. Include failed draw pairs.
"""
function write_responses(dir, eligible_weeks, midpoints, estimates, candidates, draws)
    !isempty(midpoints) && allunique(midpoints) || error("expected unique location-weeks")
    days = unique([(id, date + Day(i)) for (id, date) in midpoints for i in -3:3])
    planned = Set(eligible_weeks)
    isempty(planned) && error("no eligible weeks")
    length(planned) == length(eligible_weeks) || error("duplicate eligible weeks")
    for model in SERIES
        fit = estimates[model]
        fit.qualified && keys(fit.weekly_loglikelihood) == planned &&
            all(finite, values(fit.weekly_loglikelihood)) ||
            error("expected a qualifying $model fit on the full observation calendar")
    end
    selected = Dict()
    open(joinpath(dir, "starts.csv"), "w") do io
        csv(io, "model", "index", "qualified", "scored_weeks", "extra_weeks", "loglikelihood",
            "near_best", "unqualified_higher_likelihood", "qualified_scores_complete")
        for model in (:shared, :varying)
            fits = candidates[model]
            comparison = compare_climate_fits(eligible_weeks, days, fits)
            selected[model] = [i for (i, row) in enumerate(comparison.fits) if row.near_best]
            for (i, r) in enumerate(comparison.fits)
                csv(io, model, i, r.qualified, r.scored_weeks, r.extra_weeks, r.loglikelihood,
                    r.near_best, comparison.unqualified_higher_likelihood, comparison.qualified_scores_complete)
            end
        end
    end
    open(joinpath(dir, "responses.csv"), "w") do io
        println(io, HEADER)
        for (id, date) in sort(collect(midpoints))
            band = intervals(draws, id, date)
            for model in SERIES
                v = week_effect(estimates[model], id, date)
                main = haskey(selected, model)
                limits = main && finite(v) ? band[model] : (missing, missing)
                csv(io, id, date, model, "estimate", 0, v, limits..., main ? band.n : missing)
                main || continue
                for i in selected[model]
                    x = week_effect(candidates[model][i], id, date)
                    csv(io, id, date, model, "unsmoothed", i, x, missing, missing, missing)
                end
            end
        end
    end
    return selected
end

# The four tables shared with the Figures 2–3 export keep its units.
function read_summary(dir, ids, yr)
    table(name, header) = read_table(joinpath(dir, name * ".csv"), split(header, ','))
    names = Dict(r["location_id"] => r["location_name"] for r in table("locations", "location_id,location_name"))
    cells = table("climate", "series,temperature_c,humidity_g_kg,multiplier,lower,upper")
    climate = [[(parse(Int, r["temperature_c"]), parse(Int, r["humidity_g_kg"]), parse(Float64, r["multiplier"]))
                for r in cells if r["series"] == label] for label in LABELS]
    coords(rows) = [(t,q) for (t,q,v) in rows]
    all(c -> !isempty(c) && allunique(coords(c)) && all(r -> finite(r[3]) && r[3]>0, c), climate) &&
        Set(coords(first(climate))) == Set(coords(last(climate))) || error("expected matching occupied weather cells")
    humidity = table("humidity-contrasts", "series,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,change_percent,lower,upper,prefectures,hhs_regions")
    contrasts = [(; t=parse(Int,r["temperature_c"]), q=parse(Int,r["lower_humidity_g_kg"])+0.5,
                  change=parse(Float64,r["change_percent"])) for r in humidity if r["series"] == first(LABELS) &&
                  parse(Int,r["prefectures"])+parse(Int,r["hhs_regions"]) > 0 &&
                  parse(Int,r["upper_humidity_g_kg"]) == parse(Int,r["lower_humidity_g_kg"])+1]
    allunique((r.t,r.q) for r in contrasts) && all(r -> finite(r.change), contrasts) || error("invalid increments")
    responses = table("responses", HEADER)
    weekly = table("weekly", "location_id,country_code,scenario,date,activity,lower,upper")
    value(x) = isempty(x) ? missing : parse(Float64, x)
    sites = map(ids, ("JP", "US")) do id, country
        keep(r) = r["location_id"] == id && year(Date(r["date"])) == yr
        traces = Dict{Tuple{Symbol,Int},Dict{Date,NamedTuple}}()
        for r in filter(keep, responses)
            model, i = Symbol(r["model"]), parse(Int, r["index"])
            model in SERIES && ((i == 0 && r["source"] == "estimate") ||
                (i > 0 && r["source"] == "unsmoothed" && model in (:shared,:varying))) ||
                error("unknown response series")
            trace = get!(Dict{Date,NamedTuple}, traces, (model,i))
            date = Date(r["date"])
            haskey(trace,date) && error("duplicate estimate for $date")
            v, lo, hi = value.((r["multiplier"],r["lower"],r["upper"]))
            all(x -> ismissing(x) || (finite(x) && x>0), (v,lo,hi)) &&
                ((ismissing(lo) && ismissing(hi)) || (finite(v) && finite(lo) && finite(hi) && lo <= hi)) ||
                error("invalid climate multiplier or interval")
            trace[date] = (; v, lo, hi)
        end
        dates = sort!(collect(keys(traces[:shared,0])))
        all(m -> haskey(traces,(m,0)) && Set(keys(traces[m,0])) == Set(dates), SERIES) ||
            error("different weather weeks for $id")
        activity = Dict{Tuple{String,Date},Union{Missing,Float64}}()
        for r in filter(keep, weekly)
            r["scenario"] in ("reported","fitted") || continue
            key = (r["scenario"],Date(r["date"]))
            !haskey(activity,key) && r["country_code"] == country || error("invalid surveillance row")
            x = value(r["activity"])
            ismissing(x) || (finite(x) && x >= 0 && (country == "JP" || x <= 1)) || error("invalid activity")
            activity[key] = country == "JP" ? x : 100x
        end
        all(d -> dayofweek(d) == (country == "JP" ? 4 : 3), dates) &&
            Set(last.(collect(keys(activity)))) == Set(dates) || error("unmatched week midpoints for $id")
        return (; name=names[id], dates, traces, activity, country)
    end
    return (; climate, contrasts, sites, yr)
end

include("m13_figure_two_inputs.jl")
include("m13_figure_two_svg.jl")

function render(dir, file, japan, us, yr, label)
    yr in 2013:2017 || error("expected a year from 2013 to 2017")
    ispath(file) && error("choose a new output file")
    data = read_summary(dir, (japan, us), yr)
    open(io -> draw(io, data, label), file, "w")
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 6 || error("usage: m13_figure_two.jl SUMMARY OUTPUT.svg JAPAN US YEAR LABEL")
    FigureTwo.render(ARGS[1:4]..., parse(Int,ARGS[5]), ARGS[6])
end
