#!/usr/bin/env julia
# Figure 2 uses the regional fitter's environment. No optimisation during export.
module FigureTwo

using Dates, Printf, Statistics, TOML, RSVSeasonality
include("m13_paired_regional_refits.jl")
include("m12_humidity_contrast_support.jl")
include("m12_climate_fit_agreement.jl")
const R = M13PairedRegionalRefits
const H = M12HumidityContrastSupport
const MODELS = (:free, :monotonic, :varying, :larger)
const NAMES = (free="Shared network", monotonic="Monotonic", varying="Local", larger="Eight units")

# Use the raw member observations for bin membership, including exact bin edges.
function coverage(panel, locations)
    length(panel) == length(locations) || error("Expected raw weather for every fitted location")
    rows = NamedTuple[]
    for (r, loc) in zip(panel, locations)
        r.id == loc.id || error("Location order differs from the fitted panel")
        days = r.climate.reference_days
        dates = r.days[days]
        years = [findall(d -> year(d) == y, dates) for y in unique(year.(dates))]
        matrix(field) = hcat([getproperty(m, field)[days] for m in loc.members]...)
        weather = (; r.id, country=r.country_code, temperatures=matrix(:temperature_c),
                   humidities=matrix(:specific_humidity_g_kg), shares=permutedims(r.climate.shares[:, days]))
        append!(rows, H.location_humidity_contrasts(weather, years))
    end
    return rows
end

function increments(rows)
    by_pair = Dict{Tuple{Int,Int},Vector{String}}()
    for r in rows
        r.supported || continue
        push!(get!(by_pair, (r.temperature_c, r.lower_humidity_g_kg), String[]), r.location)
    end
    countries = Dict(r.location => r.country for r in rows)
    return [(; t, q, ids, jp=count(id -> countries[id] == "JP", ids),
             us=count(id -> countries[id] == "US", ids))
            for ((t, q), ids) in sort!(collect(by_pair); by=first)]
end

function log_surface(endpoint, i)
    row = endpoint.problem.panel[i]
    net = row.features.surface
    w = view(endpoint.fit.weights, row.weights)
    centre = endpoint.response.centre
    if net isa LocationNetwork
        f = location_surface(net, view(w, 1:row.features.shared), last(w))
        return x -> f(x) - centre
    end
    return x -> net(w, x) - centre
end

# Keep both endpoints in the same draw, including its selected monotonic direction.
function humidity_change(surface, scale, t, q)
    point(h) = map((v, s) -> (v - s.centre) / s.sd, (t, h), scale)
    return 100expm1(surface(point(q + 1)) - surface(point(q)))
end

function contrast_keys(model, support, panel)
    return [(; i, x...) for x in support
            for i in (model == :varying ? findall(r -> r.id in x.ids, panel) : [1])]
end

function project(endpoint, keys, sites)
    ismissing(endpoint) && return missing
    (; problem, fit, response, waning) = endpoint
    changes = [humidity_change(log_surface(endpoint, k.i), endpoint.reference.scale, k.t, k.q)
               for k in keys]
    weekly = map(sites) do i
        row = problem.panel[i]
        effect = R.m10_effect(view(fit.weights, row.weights), row.features, response)
        multiplier = [exp(mean(view(effect, w))) for w in row.weeks]
        means, _ = R.fit_expected_reports(row, fit.weights, fit.locals[i], problem.offset;
                                          response, waning)
        activity = [o isa JapanObservation ? mu / o.sites.network_sites :
                    conditional_test_positivity(mu, o.denominator.tests)
                    for (o, mu) in zip(row.observations, means)]
        return (; multiplier, activity)
    end
    return (; changes, weekly)
end

# Same inverse empirical distribution as the outbreak summary. A single
# successful refit supplies a value but cannot show variation between refits.
function interval(values, planned)
    usable = filter(isfinite, values)
    n = length(usable)
    bounds = n < 2 ? (missing, missing) : RSVSeasonality._outbreak_refit_interval!(usable, 95//100)
    return (; lower=first(bounds), upper=last(bounds), usable=n, planned)
end

function humidity_rows(panel, model, keys, original, samples, planned)
    return map(enumerate(keys)) do (j, k)
        value = ismissing(original) ? missing : original.changes[j]
        limits = interval([s.changes[j] for s in samples], planned)
        id = model == :varying ? panel[k.i].id : ""
        (; series=NAMES[model], temperature_c=k.t, lower_humidity_g_kg=k.q,
           upper_humidity_g_kg=k.q + 1, change_percent=value, limits.lower, limits.upper,
           prefectures=k.jp, hhs_regions=k.us, location_id=id, limits.usable, limits.planned)
    end
end

function weekly_rows(row, j, model, original, samples, planned)
    return map(eachindex(row.weeks)) do w
        summarise(field) = interval([s.weekly[j][field][w] for s in samples], planned)
        climate = summarise(:multiplier)
        cases = summarise(:activity)
        value(field) = ismissing(original) ? missing : original.weekly[j][field][w]
        (; location_id=row.id, country_code=row.country_code, series=NAMES[model],
           date=row.days[first(row.weeks[w]) + 3],
           reported=RSVSeasonality._outbreak_observed_activity(row.observations[w]),
           activity=value(:activity), lower=cases.lower, upper=cases.upper,
           multiplier=value(:multiplier), climate_lower=climate.lower, climate_upper=climate.upper,
           climate.usable, planned)
    end
end

# Bin member-days only after evaluating the network on each state's weather.
function climate_cells(endpoint, model, sites, locations)
    cells = Dict{Tuple{String,Int,Int},Tuple{Float64,Float64}}()
    ismissing(endpoint) && return NamedTuple[]
    for (i, row) in enumerate(endpoint.problem.panel)
        model == :varying && i ∉ sites && continue
        id = model == :varying ? row.id : ""
        surface = log_surface(endpoint, i)
        c = row.climate
        for day in c.reference_days, m in axes(c.weather, 1)
            x = c.weather[m, day]
            member = locations[i].members[m]
            t, q = member.temperature_c[day], member.specific_humidity_g_kg[day]
            key = (id, 2floor(Int, t / 2), floor(Int, q))
            n, total = get(cells, key, (0.0, 0.0))
            w = c.shares[m, day] / length(c.reference_days)
            cells[key] = (n + w, total + w * surface(x))
        end
    end
    return [(; series=NAMES[model], location_id=id, temperature_c=t, humidity_g_kg=q,
             multiplier=exp(total / n)) for ((id, t, q), (n, total)) in sort!(collect(cells); by=first)]
end

include("m13_figure_two_inputs.jl")
include("m13_figure_two_svg.jl")

end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 6 || error("Usage: m13_figure_two.jl BUNDLE ORIGINALS.toml REFITS JP_ID US_ID OUTPUT")
    FigureTwo.export_figure(ARGS...)
end
