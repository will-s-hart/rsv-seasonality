# Preliminary shared climate fit for 2013–2017. The empirical subset comes
# from the pilot manifest, never from all available locations in the bundle.
include("m10_synthetic.jl")

function preliminary_locations(bundle)
    bundle.data_kind in ("empirical", "synthetic") || error("unknown bundle data kind")
    locations = [bundle[id] for id in IDS]
    length(locations) == 4 || error("expected the four pilot locations")
    for site in locations
        site.coverage.status == "available" || error("missing inputs for $(site.id)")
    end
    return locations
end

function preliminary_series(row, prediction, name)
    row.id == prediction.id || throw(ArgumentError("location mismatch"))
    length(row.weeks) == length(row.observations) == length(prediction.expected) &&
        length(row.days) == length(prediction.effect) || throw(ArgumentError("calendar mismatch"))
    japan = training_is_japan(row)
    counts = [japan ? o.cases : o.positives for o in row.observations]
    scale = [japan ? 1 / o.sites.network_sites : 100 / o.denominator.tests for o in row.observations]
    observed, fitted = counts .* scale, prediction.expected .* scale
    dates = [row.days[first(w)+3] for w in row.weeks]
    multiplier(effect) = [exp(mean(view(effect, w))) for w in row.weeks]
    climate = multiplier(prediction.effect)
    truth = hasproperty(row, :truth) ? multiplier(row.truth) : nothing
    return (; name, japan, dates, observed, fitted, climate, truth)
end

# Date coordinates retain gaps in surveillance. Never interpolate a fitted
# weekly point across a week lacking either a count or its exposure.
function weekly_path(dates, values, x, y)
    return join((i == 1 || dates[i] - dates[i-1] != Day(7) ? "M" : "L") *
                "$(x(dates[i])) $(y(values[i]))" for i in eachindex(dates, values))
end

function preliminary_svg(io, series; synthetic)
    ink, blue, orange = "#183448", "#006c80", "#b5441c"
    title = synthetic ? "Synthetic example" : "Preliminary fit"
    known = all(s -> !isnothing(s.truth), series)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="850" viewBox="0 0 1120 850">
    <title>$title — Weekly RSV surveillance and climate effects, 2013–2017</title>
    <rect width="1120" height="850" fill="white"/>
    <g font-family="DejaVu Sans, sans-serif" font-size="14" fill="$ink">""")
    function label(x, y, text; size=14, anchor="start", weight=400)
        safe = replace(string(text), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")
        println(io, """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$safe</text>""")
    end
    function line(x, y, x2, y2, colour; width=1, dash="none")
        println(io, """<path d="M$x $y L$x2 $y2" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash"/>""")
    end
    dot(x, y, r) = println(io, """<circle cx="$x" cy="$y" r="$r" fill="$ink" opacity="0.6"/>""")
    label(28, 36, "$title   ·   Weekly RSV surveillance and climate effects, 2013–2017"; size=23, weight=700)
    dot(34, 67, 3)
    label(46, 72, synthetic ? "Simulated reports" : "Reported")
    line(225, 67, 260, 67, blue; width=3)
    label(270, 72, "Fitted")
    line(615, 67, 650, 67, orange; width=3)
    label(660, 72, "Estimated multiplier")
    if known
        line(865, 67, 900, 67, ink; width=2, dash="5 3")
        label(910, 72, "Known multiplier")
    end
    # Common range for each surveillance measure and for all climate panels.
    upper = Dict(j => maximum(max(maximum(s.observed), maximum(s.fitted))
                              for s in series if s.japan == j) for j in (true, false))
    effects = reduce(vcat, (known ? vcat(s.climate, s.truth) : s.climate for s in series))
    lo, hi = extrema(effects)
    pad = max(0.02, (hi - lo) / 12)
    climate_limits = (max(0, min(lo, 1) - pad), max(hi, 1) + pad)
    for (i, s) in enumerate(series)
        top = 121 + 166(i-1)
        unit = s.japan ? "Cases per sentinel" : "PCR positivity (%)"
        label(72, top-12, "$(s.name)   ·   $unit"; size=16, weight=700)
        label(615, top-12, "Climate multiplier"; size=16, weight=700)
        for climate in (false, true)
            left, width = climate ? (615, 473) : (72, 473)
            low, high = climate ? climate_limits : (0, max(0.01, 1.05upper[s.japan]))
            x(day) = round(left + width * Dates.value(day - Date(2013, 1, 1)) /
                           Dates.value(Date(2018, 1, 1) - Date(2013, 1, 1)); digits=2)
            y(v) = round(top + 111 * (high-v) / (high-low); digits=2)
            for yr in 2013:2018
                xx = x(Date(yr, 1, 1))
                line(xx, top, xx, top+111, "#e0e6e8")
                yr < 2018 && label(x(Date(yr, 7, 2)), top+129, yr; size=12, anchor="middle")
            end
            ticks = climate ? (low, 1, high) : (low, high/2, high)
            for v in ticks
                line(left, y(v), left+width, y(v), climate && v == 1 ? "#8295a0" : "#d4dfe2")
                label(left-8, y(v)+4, round(v; sigdigits=3); size=12, anchor="end")
            end
            function curve(values, colour; dash="none", stroke=2)
                path = weekly_path(s.dates, values, x, y)
                println(io, """<path d="$path" fill="none" stroke="$colour" stroke-width="$stroke" stroke-linejoin="round" stroke-dasharray="$dash"/>""")
            end
            if climate
                curve(s.climate, orange)
                known && curve(s.truth, ink; dash="5 3", stroke=1.4)
            else
                foreach((d, v) -> dot(x(d), y(v), 1.8), s.dates, s.observed)
                curve(s.fitted, blue)
            end
        end
    end
    line(28, 769, 1090, 769, "#bdcdd3")
    label(28, 792, "A shared four-unit network estimates how temperature and specific humidity change transmission before susceptible depletion.")
    label(28, 814, "Each week shows the geometric mean of daily multipliers. A value of 1 is the geometric mean across training days and locations.")
    label(28, 836, "Gaps mark weeks without usable surveillance. Lines show one fit with mean immunity fixed at 300 days. No uncertainty intervals are shown.")
    println(io, "</g></svg>")
end

function run_preliminary(source, output)
    ispath(output) && error("choose a new output folder")
    started = now(UTC)
    starts, iterations = 8, 500
    if source == "--synthetic"
        rows = monotonic_example(; through=Date(2017, 12, 31))
        names = [string(r.country_code, " ", i) for (i, r) in enumerate(rows)]
        record = example_record(rows, started, starts, iterations)
    else
        bundle = read_m9_bundle(source)
        sites = preliminary_locations(bundle)
        names = [s.name for s in sites]
        rows = m10_inputs(sites).panel
        record = m10_record(rows, started, starts, iterations)
        record["synthetic"] = bundle.data_kind == "synthetic"
        files = ("manifest.toml", "locations.csv", "hhs_members.csv", "coverage.csv", "weekly.csv",
                 "weather_daily.csv", "demography_daily.csv", "state_population_daily.csv")
        record["inputs_sha256"] = Dict(file => digest(joinpath(source, file)) for file in files)
    end
    record["variant"] = "preliminary_shared_free"
    record["script_sha256"] = digest(@__FILE__)
    problem = m10_problem(rows, ClimateNetwork(record["units"]); smoothing=record["smoothing"],
                          ridge=record["ridge"], immunity_days=300)
    result = m10_fit(problem; starts, iterations)
    record["immunity_days"] = result.immunity_days
    record["daily_waning"] = result.waning
    record["log_climate_centre"] = result.reference.centre
    record["weather_scale"] = [Dict("mean" => v.centre, "sd" => v.sd) for v in result.reference.scale]
    record["finished_at_utc"] = now(UTC)
    mkdir(output)
    total = write_training_fit(output, problem.panel, result.fit, result.runs, record;
                               waning=result.waning, reproduction_number_floor=0.5)
    println(record["synthetic"] ? "Synthetic" : "Empirical", " weeks=", record["weeks"],
            " LL=", total, " gradient=", result.fit.gradient_maximum)
    result.diagnostics["converged"] || error("unresolved fit, see run.toml")
    series = map(preliminary_series, rows, result.predictions, names)
    for s in series
        println(s.name, " peak weeks (reported, fitted) ", s.dates[argmax(s.observed)], " ",
                s.dates[argmax(s.fitted)], " multiplier range ", extrema(s.climate))
    end
    open(io -> preliminary_svg(io, series; synthetic=record["synthetic"]), joinpath(output, "preliminary.svg"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: m10_preliminary.jl M9_BUNDLE|--synthetic NEW_OUTPUT")
    BLAS.set_num_threads(1)
    run_preliminary(ARGS...)
end
