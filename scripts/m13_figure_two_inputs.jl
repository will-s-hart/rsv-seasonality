# Decode each fit once on the unweighted panel. Never retain a renewal
# trajectory or a full regional fitting problem for every resampling draw.
function read_run(directory, inputs, units)
    run = TOML.parsefile(joinpath(directory, "run.toml"))
    settings = run["settings"]
    settings["units"] == units && !settings["rainfall"] && !settings["japan_baseline_change"] ||
        throw(ArgumentError("expected a $units-unit temperature and humidity fit"))
    all(run["inputs_sha256"][name] == hash for (name, hash) in inputs) ||
        throw(ArgumentError("different regional fitting bundle"))
    return run
end

# The original fit and block refits can differ in draw counts and seeds.
# Their model and penalties must agree even if an endpoint is unavailable.
function check_refit_settings(original, paired)
    function check(a, b, key)
        haskey(a, key) && haskey(b, key) && a[key] == b[key] ||
            throw(ArgumentError("original and paired fits must specify matching $key"))
    end
    for key in ("smoothing", "coefficient_penalty", "location_input_penalty", "immunity_estimated")
        check(original["settings"], paired["settings"], key)
    end
    # The paired endpoint decoder always estimates the duration of immunity.
    original["settings"]["immunity_estimated"] === true ||
        throw(ArgumentError("paired regional fits require estimated immunity"))
    for key in ("immunity_prior_median_days", "immunity_prior_log_sd")
        check(original, paired, key)
    end
end

function read_draw(directory, index)
    file = joinpath(directory, "draws", "draw-$(lpad(index, 3, '0')).toml")
    isfile(file) || return missing
    draw = TOML.parsefile(file)
    draw["draw"] == index || throw(ArgumentError("wrong draw number in $file"))
    return draw
end

function original_weeks(panel, record)
    for row in panel
        weights = record["week_weights"][row.id]
        length(weights) == length(row.weeks) && all(isone, weights) ||
            throw(ArgumentError("expected original surveillance weeks"))
    end
    return record
end

function endpoint(panel, run, draw, model)
    ismissing(draw) && return missing
    if model == :monotonic
        fits = draw["fits"]["monotonic"]
        all(R.fit_available(fits[d]) for d in ("increasing", "decreasing")) || return missing
    end
    return R.recover_paired_regional_endpoint(panel, run, draw, model)
end

# Use the population shares and unrounded weather from the retained sites.
function humidity_support(sites)
    years = [findall(d -> year(d) == y, H.DATES) for y in 2013:2017]
    return mapreduce(vcat, sites) do site
        days = findall(in(H.DATES), site.dates)
        values(key) = hcat([collect(skipmissing(getproperty(m, key)[days])) for m in site.members]...)
        weather = (; site.id, country=site.country_code, temperatures=values(:temperature_c),
                   humidities=values(:specific_humidity_g_kg), shares=values(:population_share))
        H.location_humidity_contrasts(weather, years)
    end
end

# Shared responses can be evaluated if any retained location supports the
# increment. A location input is used only on that location's own support.
function increments(panel, support, model)
    local_effect = model == :varying
    rows = NamedTuple[]
    for t in H.FIXED_TEMPERATURES_C, q in H.LOWER_ENDPOINTS_G_KG
        matches = [s for s in support if s.supported && s.temperature_c == t &&
                   s.lower_humidity_g_kg == q]
        isempty(matches) && continue
        for (i, site) in pairs(panel)
            local_effect && !any(s -> s.location == site.id, matches) && continue
            push!(rows, (; i, id=local_effect ? site.id : "", t, q,
                          japan=count(s -> s.country == "JP", matches),
                          us=count(s -> s.country == "US", matches)))
            local_effect || break
        end
    end
    return rows
end

function change_percent(fit, inc)
    row = fit.problem.panel[inc.i]
    f = row.features
    w = view(fit.fit.weights, row.weights)
    shared = view(w, 1:f.shared)
    surface = f.surface isa LocationNetwork ? location_surface(f.surface, shared, last(w)) :
              x -> f.surface(shared, x)
    point(q) = map((v, s) -> (v - s.centre) / s.sd, (inc.t, q), row.scale)
    return 100expm1(surface(point(inc.q + 1)) - surface(point(inc.q)))
end

function weekly_climate(fit, row)
    effect = R.m10_effect(view(fit.fit.weights, row.weights), row.features, fit.response)
    return [exp(sum(view(effect, w)) / length(w)) for w in row.weeks]
end

function project(fit, contrasts)
    ismissing(fit) && return missing
    weekly = map(enumerate(fit.problem.panel)) do (i, row)
        expected, _ = R.fit_expected_reports(row, fit.fit.weights, fit.fit.locals[i],
            fit.problem.offset; fit.response, fit.waning)
        activity = [o isa JapanObservation ? mu / o.sites.network_sites :
                    conditional_test_positivity(mu, o.denominator.tests)
                    for (mu, o) in zip(expected, row.observations)]
        (; climate=weekly_climate(fit, row), activity)
    end
    return (; weekly, humidity=[change_percent(fit, inc) for inc in contrasts])
end

# Compare only qualified, unsmoothed fits of the same network on the
# original weeks. Rank on the unpenalised surveillance likelihood.
function similar_curves(panel, directory, inputs, model)
    isnothing(directory) && return NamedTuple[]
    run = read_run(directory, inputs, 4)
    iszero(run["settings"]["smoothing"][string(model)]) ||
        throw(ArgumentError("supply unsmoothed starts separately"))
    candidates = NamedTuple[]
    for index in 1:run["settings"]["draws"]
        draw = read_draw(directory, index)
        ismissing(draw) && continue
        record = original_weeks(panel, draw)["fits"][string(model)]["free"]
        R.fit_available(record) || continue
        ll = record["weighted_log_likelihood"]
        isfinite(ll) && push!(candidates, (; index, ll, draw))
    end
    isempty(candidates) && return NamedTuple[]
    cutoff = maximum(c.ll for c in candidates) - M12ClimateFitAgreement.NEAR_BEST_LIKELIHOOD_DROP
    curves = NamedTuple[]
    for c in candidates
        c.ll >= cutoff || continue
        fit = endpoint(panel, run, c.draw, model)
        for row in fit.problem.panel
            values = weekly_climate(fit, row)
            for (w, value) in zip(row.weeks, values)
                push!(curves, (; model, c.index, c.ll, id=row.id, date=row.days[first(w)+3], value))
            end
        end
    end
    return curves
end
