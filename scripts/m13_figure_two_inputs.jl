# Keep the original-week estimates, the starts on the original weeks and
# the paired block refits separate. See paper/figure-two.md for the producer.
function original_record(run, main, larger, shared_starts, local_starts)
    for id in run["locations"]
        main["week_weights"][id] == ones(Int, length(run["week_starts"][id])) ||
            error("Original fits must give each eligible week unit weight")
    end
    return Dict("inputs_sha256" => run["inputs_sha256"], "locations" => run["locations"],
                "settings" => run["settings"], "main" => main, "larger" => larger,
                "unsmoothed" => Dict("free" => shared_starts, "varying" => local_starts))
end

function extra_endpoint(panel, run, record, model)
    # These fits have the same coordinate layout apart from network width.
    settings = deepcopy(run["settings"])
    base = model == :larger ? :free : model
    if model == :larger
        settings["units"] = 8
    else
        settings["smoothing"][string(base)] = 0
    end
    draw = Dict("fits" => Dict(string(base) => Dict("free" => record)))
    return R.recover_paired_regional_endpoint(panel, merge(run, Dict("settings" => settings)), draw, base)
end

function near_best(starts)
    scores = [get(s, "weighted_log_likelihood", -Inf) for s in starts]
    eligible = [i for i in eachindex(scores) if R.fit_available(starts[i]) && isfinite(scores[i])]
    isempty(eligible) && return Int[]
    cutoff = maximum(scores[eligible]) - M12ClimateFitAgreement.NEAR_BEST_LIKELIHOOD_DROP
    return filter(i -> scores[i] >= cutoff, eligible)
end

function alternative_curves(panel, run, original, sites)
    curves = NamedTuple[]
    for model in (:free, :varying)
        starts = original["unsmoothed"][string(model)]
        for index in near_best(starts)
            endpoint = extra_endpoint(panel, run, starts[index], model)
            for i in sites
                row = endpoint.problem.panel[i]
                effects = R.m10_effect(view(endpoint.fit.weights, row.weights), row.features, endpoint.response)
                for w in row.weeks
                    push!(curves, (; series=NAMES[model], location_id=row.id, start=index,
                                   date=row.days[first(w) + 3], multiplier=exp(mean(view(effects, w)))))
                end
            end
        end
    end
    return curves
end

function figure_data(panel, locations, run, original, draws, ids)
    for key in ("locations", "settings", "inputs_sha256")
        original[key] == run[key] || error("Original and resampled fits disagree on $key")
    end
    sites = [only(findall(r -> r.id == id, panel)) for id in ids]
    [panel[i].country_code for i in sites] == ["JP", "US"] ||
        error("Select a Japanese prefecture and a US region, in that order")
    support = coverage(panel, locations)
    pairs = increments(support)
    keys = Dict(m => contrast_keys(m, pairs, panel) for m in MODELS)
    planned = run["settings"]["draws"]
    samples = Dict(m => NamedTuple[] for m in MODELS)
    seen = Set{Int}()
    for draw in draws
        n = draw["draw"]
        1 <= n <= planned && n ∉ seen || error("Duplicate or unplanned draw $n")
        push!(seen, n)
        for m in R.PAIRED_MODELS
            endpoint = R.recover_paired_regional_endpoint(panel, run, draw, m)
            ismissing(endpoint) && continue
            push!(samples[m], project(endpoint, keys[m], sites))
        end
    end

    humidity, weekly, cells = NamedTuple[], NamedTuple[], NamedTuple[]
    for m in MODELS
        endpoint = m == :larger ? extra_endpoint(panel, run, original["larger"], m) :
                   R.recover_paired_regional_endpoint(panel, run, original["main"], m)
        point = project(endpoint, keys[m], sites)
        count = m == :larger ? 0 : planned
        append!(humidity, humidity_rows(panel, m, keys[m], point, samples[m], count))
        for (j, i) in enumerate(sites)
            append!(weekly, weekly_rows(panel[i], j, m, point, samples[m], count))
        end
        append!(cells, climate_cells(endpoint, m, sites, locations))
    end
    curves = alternative_curves(panel, run, original, sites)
    names = [locations[i].name for i in sites]
    return (; ids, names, humidity, weekly, cells, curves, support, planned,
            usable=Dict(string(m) => length(samples[m]) for m in R.PAIRED_MODELS))
end

function write_rows(path, fields, rows)
    open(path, "w") do io
        println(io, join(fields, ','))
        for row in rows
            println(io, join((ismissing(row[f]) ? "" : row[f] for f in fields), ','))
        end
    end
end

function write_figure(output, data, label)
    ispath(output) && error("Choose a new figure directory")
    mkpath(output)
    write_rows(joinpath(output, "humidity-contrasts.csv"),
        (:series, :temperature_c, :lower_humidity_g_kg, :upper_humidity_g_kg, :change_percent,
         :lower, :upper, :prefectures, :hhs_regions, :location_id, :usable, :planned), data.humidity)
    support = [(; location_id=r.location, country_code=r.country, r.temperature_c,
                r.lower_humidity_g_kg, r.upper_humidity_g_kg, r.paired_years, r.supported) for r in data.support]
    write_rows(joinpath(output, "humidity-location-support.csv"), propertynames(first(support)), support)
    write_rows(joinpath(output, "weekly.csv"), propertynames(first(data.weekly)), data.weekly)
    write_rows(joinpath(output, "climate.csv"),
        (:series, :location_id, :temperature_c, :humidity_g_kg, :multiplier), data.cells)
    write_rows(joinpath(output, "unsmoothed.csv"),
        (:series, :location_id, :start, :date, :multiplier), data.curves)
    open(joinpath(output, "figure-two.svg"), "w") do io
        draw_figure(io, data, label)
    end
end

function saved_draws(refits, planned, digests)
    paths = [joinpath(refits, "draws", "draw-$(lpad(n, 3, '0')).toml") for n in 1:planned]
    function read_draw(n)
        path = paths[n]
        draw = TOML.parsefile(path)
        draw["draw"] == n || error("Wrong draw in $(basename(path))")
        digests[basename(path)] = R.digest(path)
        return draw
    end
    return (read_draw(n) for n in eachindex(paths) if isfile(paths[n]))
end

function export_figure(bundle, originals, refits, japan, us, output)
    started = now(UTC)
    path = joinpath(refits, "run.toml")
    run = TOML.parsefile(path)
    for file in R.BUNDLE_INPUTS
        R.digest(joinpath(bundle, file)) == run["inputs_sha256"][file] ||
            error("Use the refits' original bundle ($file differs)")
    end
    locations = R.available_locations(R.read_m9_bundle(bundle))
    panel = R.m10_inputs(locations).panel
    digests = Dict("refits" => R.digest(path), "originals" => R.digest(originals))
    draws = saved_draws(refits, run["settings"]["draws"], digests)
    original = TOML.parsefile(originals)
    data = figure_data(panel, locations, run, original, draws, [japan, us])
    mock = get(original, "mock", false)
    label = mock ? "Mock estimates on simulated surveillance" :
            run["synthetic"] ? "Simulated surveillance" : "Reported surveillance"
    write_figure(output, data, label)
    root = R.ROOT
    record = Dict("data_kind" => run["data_kind"], "mock" => mock, "started_at_utc" => started,
        "finished_at_utc" => now(UTC), "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root status --porcelain`)),
        "julia" => string(VERSION), "environment_sha256" => R.digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
        "inputs_sha256" => digests, "settings" => run["settings"], "locations" => run["locations"],
        "displayed_locations" => data.ids, "usable_draws" => data.usable, "interval_level" => 0.95,
        "training_bounds" => run["training_bounds"])
    R.write_refit_record(joinpath(output, "run.toml"), record)
    return data
end
