# Run with the regional fitter's pinned pilot-profile environment.
length(ARGS) == 2 || error("usage: fit-preliminary-regional.jl M9_BUNDLE NEW_OUTPUT\n" *
                          "   or: fit-preliminary-regional.jl --figure FIT_OUTPUT")
source, output = ARGS[1], abspath(ARGS[2])
include("m10_preliminary.jl")
const PRELIMINARY_SENSITIVITIES = (10, 100)

function fit_preliminary_regional(source, output)
    ispath(output) && error("choose a new output directory")
    BLAS.set_num_threads(1)
    started = now(UTC)
    bundle = read_m9_bundle(source)
    bundle.data_kind == "empirical" || error("expected the 2013–2017 empirical bundle")
    sites = preliminary_locations(bundle)
    grid, starts, iterations = (0, 1, 10, 100), 8, 500
    immunity_days = 300
    comparison = tune_network(sites, :free; grid, starts, iterations, immunity_days)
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
    record["sensitivity_grid"] = collect(PRELIMINARY_SENSITIVITIES)
    record["immunity_days"] = immunity_days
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
    save_preliminary_fit(output, rows, sites, problem, result, record, comparison.smoothing)
    for smoothing in PRELIMINARY_SENSITIVITIES
        smoothing == comparison.smoothing && continue
        fit_preliminary_sensitivity(output, rows, sites, record, smoothing; starts, iterations)
    end
end

function fit_preliminary_sensitivity(output, rows, sites, record, smoothing; starts, iterations)
    started = now(UTC)
    problem = m10_problem(rows, ClimateNetwork(record["units"]); smoothing, ridge=record["ridge"],
                          immunity_days=record["immunity_days"])
    result = m10_fit(problem; starts, iterations)
    directory = mkdir(joinpath(output, "smoothing-$smoothing"))
    save_preliminary_fit(directory, rows, sites, problem, result,
                         merge(record, Dict("started_at_utc" => started)), smoothing)
end

function save_preliminary_fit(output, rows, sites, problem, result, record, smoothing)
    record["smoothing"] = smoothing
    record["finished_at_utc"] = now(UTC)
    record["daily_waning"] = result.waning
    record["log_climate_centre"] = result.reference.centre
    record["weather_scale"] = [Dict("mean" => v.centre, "sd" => v.sd) for v in result.reference.scale]
    total = write_training_fit(output, problem.panel, result.fit, result.runs, record;
                               waning=result.waning, reproduction_number_floor=0.5)
    result.diagnostics["converged"] || error("unresolved full refit at smoothing $smoothing, see run.toml")
    println("Smoothing ", smoothing, " log likelihood ", total,
            " maximum absolute gradient ", result.fit.gradient_maximum)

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

function preliminary_comparison(output)
    record = TOML.parsefile(joinpath(output, "run.toml"))
    selected = record["smoothing"]
    alternative = maximum(filter(!=(selected), PRELIMINARY_SENSITIVITIES))
    primary = plain_csv(read(joinpath(output, "weekly.csv"), String))
    sensitivity = plain_csv(read(joinpath(output, "smoothing-$alternative", "weekly.csv"), String))
    key(row) = (row["location"], row["week_start"], row["observed_count"], row["exposure"])
    key.(primary) == key.(sensitivity) || error("surveillance differs between fits")
    names = ("Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5")
    series = map(IDS, names) do id, name
        indices = findall(row -> row["location"] == id, primary)
        isempty(indices) && error("missing observations for $id")
        values(rows, field) = [parse(Float64, rows[i][field]) for i in indices]
        dates = [Date(primary[i]["week_start"]) + Day(3) for i in indices]
        return (; name, japan=Geo.is_japan(id), dates,
                observed=values(primary, "observed_rate"),
                low_tests=id == "hhs1" ? values(primary, "exposure") .<= 2 : falses(length(dates)),
                fitted=values(primary, "fitted_rate"), smoother_fitted=values(sensitivity, "fitted_rate"),
                climate=values(primary, "climate_multiplier"),
                smoother_climate=values(sensitivity, "climate_multiplier"))
    end
    open(joinpath(output, "comparison.svg"), "w") do io
        comparison_svg(io, series, selected, alternative)
    end
end

function comparison_svg(io, series, selected, alternative)
    ink, blue, orange, grey = "#183448", "#006c80", "#a7471f", "#525a5e"
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="766" viewBox="0 0 1120 766">
    <title>RSV surveillance and climate effects under two smoothing strengths, 2013–2017</title>
    <rect width="1120" height="766" fill="white"/>
    <g font-family="DejaVu Sans, sans-serif" font-size="19" fill="$ink">""")
    label(x, y, value; anchor="start", weight=400) =
        println(io, """<text x="$x" y="$y" text-anchor="$anchor" font-weight="$weight">$value</text>""")
    line(x, y, x2, y2, colour; width=1, dash="none") =
        println(io, """<path d="M$x $y L$x2 $y2" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash"/>""")
    dot(x, y, low=false) = low ?
        println(io, """<circle cx="$x" cy="$y" r="3.6" fill="white" stroke="$ink"/>""") :
        println(io, """<circle cx="$x" cy="$y" r="2.1" fill="$ink" opacity="0.5"/>""")
    dot(75, 29)
    label(88, 35, "Reported")
    dot(204, 29, true)
    label(217, 35, "Region 1, ≤2 PCR tests")
    line(605, 29, 647, 29, ink; width=2.2)
    label(659, 35, "Selected ($selected)")
    line(802, 29, 844, 29, grey; width=2, dash="7 4")
    legend = alternative > selected ? "Stronger smoothing" : "Comparison"
    label(856, 35, "$legend ($alternative)")
    label(620, 67, "Climate multiplier (log scale)"; weight=700)
    upper = Dict(j => maximum(maximum(v) for s in series if s.japan == j
                            for v in (s.observed, s.fitted, s.smoother_fitted)) for j in (true, false))
    climate_min = minimum(min(minimum(s.climate), minimum(s.smoother_climate)) for s in series)
    climate_max = maximum(max(maximum(s.climate), maximum(s.smoother_climate)) for s in series)
    low_exponent = min(-1, floor(Int, log2(climate_min)))
    high_exponent = max(1, ceil(Int, log2(climate_max)))
    climate_ticks = [2.0^i for i in low_exponent:high_exponent]
    first_day, last_day = Date(2013, 1, 1), Date(2018, 1, 1)
    for (i, s) in enumerate(series)
        top = 105 + 161(i-1)
        unit = s.japan ? "cases per sentinel" : "PCR positivity (%)"
        label(72, top-12, "$(s.name) · $unit"; weight=700)
        for climate in (false, true)
            left, width = climate ? (620, 469) : (72, 469)
            top_rate = s.japan ? max(1, ceil(upper[true])) : max(10, 10ceil(upper[false] / 10))
            ticks = climate ? climate_ticks : (0, top_rate/2, top_rate)
            transform = climate ? log2 : identity
            low, high = transform(first(ticks)), transform(last(ticks))
            x(day) = round(left + width * (day - first_day) / (last_day - first_day); digits=2)
            y(v) = round(top + 112 * (high - transform(v)) / (high - low); digits=2)
            for year in 2013:2018
                xx = x(Date(year, 1, 1))
                line(xx, top, xx, top+112, "#e0e6e8")
                i == length(series) && year < 2018 &&
                    label(x(Date(year, 7, 2)), top+134, year; anchor="middle")
            end
            for v in ticks
                line(left, y(v), left+width, y(v), climate && v == 1 ? "#8295a0" : "#d4dfe2")
                tick = isinteger(v) ? Int(v) : v
                label(left-8, y(v)+6, tick; anchor="end")
            end
            if !climate
                for (day, value, low_test) in zip(s.dates, s.observed, s.low_tests)
                    dot(x(day), y(value), low_test)
                end
            end
            for (values, colour, stroke_width, dash) in (
                (climate ? s.climate : s.fitted, climate ? orange : blue, 2.2, "none"),
                (climate ? s.smoother_climate : s.smoother_fitted, grey, 1.9, "7 4"),
            )
                path = weekly_path(s.dates, values, x, y)
                println(io, """<path d="$path" fill="none" stroke="$colour" stroke-width="$stroke_width" stroke-linejoin="round" stroke-dasharray="$dash"/>""")
            end
        end
    end
    println(io, "</g></svg>")
end

if abspath(PROGRAM_FILE) == @__FILE__
    if source != "--figure"
        fit_preliminary_regional(abspath(source), output)
    end
    preliminary_comparison(output)
end
