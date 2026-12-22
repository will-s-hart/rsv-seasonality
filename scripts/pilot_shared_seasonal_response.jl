#!/usr/bin/env julia
using Printf

include("pilot_shared_response_agreement.jl")

const SEASONAL_LOCATIONS = ("A  Hokkaido", "B  Okinawa", "C  HHS Region 1", "D  HHS Region 5")
const SEASONAL_SERIES = (
    (:linear_centered, "#245C8A", false),
    (:neural_centered, "#A64426", false),
    (:shared_linear_centered, "#245C8A", true),
    (:shared_neural_centered, "#A64426", true),
)

function seasonal_response_months(support, linear, neural, locations, dates)
    expected_keys = Set((location, day) for location in locations for day in dates)
    keys(linear) == keys(neural) == expected_keys || error("Expected complete paired training dates")
    return mapreduce(vcat, locations) do location
        days = map(dates) do day
            weather_day, t, q, a = linear[(location, day)]
            neural_day, nt, nq, b = neural[(location, day)]
            (weather_day, t, q) == (neural_day, nt, nq) && weather_day == day ||
                error("Unmatched zero-lag weather for $location on $day")
            (; month=month(day), linear=a, neural=b, shared=agreement_cell(t, q) in support)
        end
        linear_reference = mean(day -> day.linear, days)
        neural_reference = mean(day -> day.neural, days)
        return map(sort!(unique(day.month for day in days))) do month_index
            local_days = filter(day -> day.month == month_index, days)
            shared_days = filter(day -> day.shared, local_days)
            linear_mean = mean(day -> day.linear, local_days)
            neural_mean = mean(day -> day.neural, local_days)
            shared_linear = isempty(shared_days) ? missing : mean(day -> day.linear, shared_days)
            shared_neural = isempty(shared_days) ? missing : mean(day -> day.neural, shared_days)
            (; location_id=location, month=month_index, days=length(local_days),
               shared_days=length(shared_days), shared_fraction=length(shared_days) / length(local_days),
               linear_reference, neural_reference, linear_mean, neural_mean, shared_linear, shared_neural,
               linear_centered=linear_mean - linear_reference, neural_centered=neural_mean - neural_reference,
               shared_linear_centered=shared_linear - linear_reference,
               shared_neural_centered=shared_neural - neural_reference)
        end
    end
end

function write_seasonal_curve(io, rows, field, color, shared, x, y)
    stroke = shared ? """stroke-dasharray="5 4" """ : ""
    for (left, right) in zip(rows, Iterators.drop(rows, 1))
        a = getproperty(left, field)
        b = getproperty(right, field)
        if !ismissing(a) && !ismissing(b) && left.month + 1 == right.month
            println(io, """<path d="M $(x(left.month)) $(y(a)) L $(x(right.month)) $(y(b))"
                fill="none" stroke="$color" stroke-width="2.2" $stroke/>""")
        end
    end
    for row in rows
        value = getproperty(row, field)
        ismissing(value) && continue
        fill = shared ? "white" : color
        radius = shared ? 3 : 2.3
        println(io, """<circle cx="$(x(row.month))" cy="$(y(value))" r="$radius" fill="$fill"
            stroke="$color" stroke-width="1.4"><title>$(monthname(row.month)): $(@sprintf("%.3f", value)) log units</title></circle>""")
    end
end

function write_seasonal_response_figure(io, rows)
    values = (getproperty(row, field) for row in rows for (field, _, _) in SEASONAL_SERIES)
    max_abs = maximum(abs, skipmissing(values))
    step = max(0.01, round(max_abs / 2, RoundUp; sigdigits=1))
    width, height, coverage_height = 382, 149, 33
    x(month) = (month - 0.5) * width / 12
    y(value) = (2 * step - value) * height / (4 * step)
    label(x, y, value; size=14, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$value</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 998 691" width="998" height="691"
        font-family="DejaVu Sans, sans-serif" fill="#182a3b" role="img" aria-labelledby="title description">
        <title id="title">Shared fitted weather terms across the training calendar</title>
        <desc id="description">Monthly means of the fitted shared linear and neural weather terms at
        four pilot locations, expressed relative to each model's mean on the full 2013–2016
        local calendar. Bars below each panel show the monthly share of days in weather cells
        observed in both countries.</desc>
        <rect width="100%" height="100%" fill="white"/>""")
    label(88, 36, "Shared fitted weather terms across the training calendar", size=24, weight=700)
    label(88, 62, "2013–2016 · Log daily reproduction potential relative to each fit’s local mean", size=15)

    for (left, color, name) in ((88, SEASONAL_SERIES[1][2], "Linear"),
                               (194, SEASONAL_SERIES[2][2], "Four-unit neural"))
        println(io, """<path d="M $left 86 h 22" stroke="$color" stroke-width="3"/>""")
        label(left + 29, 91, name)
    end
    for (left, dash, name) in ((384, "none", "All days"), (515, "5 4", "Days in cells observed in both countries"))
        println(io, """<path d="M $left 86 h 28" stroke="#536370" stroke-width="2.2" stroke-dasharray="$dash"/>""")
        label(left + 35, 91, name)
    end

    for (i, (location, title)) in enumerate(zip(LOCATIONS, SEASONAL_LOCATIONS))
        left = isodd(i) ? 88 : 557
        top = i <= 2 ? 138 : 416
        local_rows = filter(row -> row.location_id == location, rows)
        coverage_top = height + 18
        base = coverage_top + coverage_height
        println(io, """<g transform="translate($left $top)">""")
        label(0, -11, title, size=17, weight=700)
        for k in -2:2
            tick = k * step
            stroke = iszero(k) ? "#8f9aa3" : "#e1e6e9"
            println(io, """<path d="M 0 $(y(tick)) h $width" stroke="$stroke"/>""")
            label(-9, y(tick) + 4, replace(@sprintf("%.2f", tick), "-" => "−"), size=12, anchor="end")
        end

        println(io, """<path d="M 0 $coverage_top h $width M 0 $base h $width" stroke="#d5dee2"/>""")
        label(-9, coverage_top + 5, "100%", size=10, anchor="end")
        label(-9, base + 4, "0%", size=10, anchor="end")
        for row in local_rows
            pos = x(row.month)
            bar_height = coverage_height * row.shared_fraction
            println(io, """<rect x="$(pos - 8)" y="$(base - bar_height)" width="16" height="$bar_height"
                fill="#47786E"><title>$(monthname(row.month)): $(row.shared_days) of $(row.days) days in shared cells</title></rect>""")
            percentage = @sprintf("%.1f", 100 * row.shared_fraction)
            label(pos, coverage_top - 4, percentage, size=9, anchor="middle")
            label(pos, base + 19, monthabbr(row.month), size=11, anchor="middle")
        end
        for (field, color, shared) in SEASONAL_SERIES
            write_seasonal_curve(io, local_rows, field, color, shared, x, y)
        end
        println(io, "</g>")
    end
    println(io, """<rect x="88" y="661" width="13" height="11" fill="#47786E"/>""")
    label(109, 671, "Share of all days in cells observed in both countries (2 °C × 1 g/kg)", size=13)
    println(io, "</svg>")
end

function run_seasonal_response(archive, output)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    support, linear, neural = map(pair -> agreement_rows(archive, pair...), AGREEMENT_INPUTS)
    shared_cells = Set((parse(Int, row[1]), parse(Int, row[3])) for row in support if parse(Bool, row[11]))
    rows = seasonal_response_months(shared_cells, agreement_responses(linear), agreement_responses(neural),
                                   LOCATIONS, REFERENCE)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false,
        "command" => ["julia", "--startup-file=no", "--project=.", "scripts/pilot_shared_seasonal_response.jl",
                      abspath(archive), abspath(output)],
        "input_sha256" => Dict(AGREEMENT_INPUTS), "locations" => collect(LOCATIONS),
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "variants" => ["linear", "shared_neural"], "hidden_units" => 4, "l2_penalty" => 0.1,
        "lag_days" => 0, "bin_widths_c_g_kg" => [2, 1],
        "bin_interval" => "zero-origin, lower inclusive, upper exclusive",
        "shared_cell" => "at least one observed location-day in each country across the entire 2013–2016 training period",
        "shape_reference" => "each model's arithmetic mean across all 2013–2016 daily terms at the same location",
        "monthly_weighting" => "equal weight per date within each location, calendar month and subset",
        "response_unit" => "natural log of daily reproduction potential",
        "started_at_utc" => started,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "seasonal-response"))
        open(joinpath(result, "monthly.csv"), "w") do io
            csv(io, keys(first(rows))...)
            foreach(row -> csv(io, map(value -> coalesce(value, ""), values(row))...), rows)
        end
        open(io -> write_seasonal_response_figure(io, rows), joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return rows
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_shared_seasonal_response.jl TRAINING_EXPORT_ARCHIVE NEW_OUTPUT_DIR")
    run_seasonal_response(ARGS...)
end
