#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const FIXED_PROFILE_AXES = ("strong", "weak")
const FIXED_PROFILE_KEYS = (
    "source_fit_sha256", "training_observations_sha256", "weather_sha256", "demography_sha256",
    "training_weeks", "location_days", "feature_order", "axis_order", "contrast_directions",
    "contrast_singular_values", "weather_mean", "weather_sd",
)
const FIXED_PROFILE_REFERENCE = 2

function fixed_profile_points(source, radius)
    config = source["run_configuration"]
    config["training_only"] === true && config["synthetic"] === false &&
        config["training_bounds"] == ["2013-01-01", "2016-12-31"] &&
        config["variant"] == "fixed_separate" && config["profile_signed_daily_rms"] == [-radius, radius] ||
        error("Expected a 2013–2016 separate fixed-feature training profile at RMS $radius")
    source["axis_order"] == collect(FIXED_PROFILE_AXES) ||
        error("Expected strong and weak country contrast directions")
    points = map(source["profiles"]) do point
        axis = point["axis"]
        rms = point["signed_daily_rms"]
        selected = point["selected_fit"]
        loss = -point["log_likelihood_change"]
        selected["converged"] === true && isfinite(loss) && loss >= 0 &&
            isapprox(loss, source["center_score"] - selected["log_likelihood"]; atol=1e-6, rtol=0) ||
            error("Unqualified endpoint or inconsistent loss for $axis at RMS $rms")
        (; axis, rms, loss)
    end
    expected = [(axis, rms) for axis in FIXED_PROFILE_AXES for rms in (-radius, radius)]
    sort!([(point.axis, point.rms) for point in points]) == expected ||
        error("Expected one endpoint on each side of both directions at RMS $radius")
    return points
end

function matched_fixed_profiles(inner, outer)
    inner_points = fixed_profile_points(inner, 0.010)
    outer_points = fixed_profile_points(outer, 0.020)
    all(inner[key] == outer[key] for key in FIXED_PROFILE_KEYS) &&
        isapprox(inner["center_score"], outer["center_score"]; atol=1e-6, rtol=0) &&
        isapprox(inner["center_projections"], outer["center_projections"]; atol=1e-12, rtol=0) ||
        error("Profile records use different fits, centers, training inputs or contrast geometry")
    settings(record) = filter(pair -> first(pair) != "profile_signed_daily_rms",
                              record["run_configuration"])
    settings(inner) == settings(outer) || error("Profile records use different fit settings")
    return sort!(vcat(inner_points, outer_points); by=point -> (point.axis, point.rms))
end

function write_fixed_country_profile_svg(io, points, training_weeks)
    x(rms) = 422 + 14250 * rms
    y_limit = max(4, 2 * ceil(Int, maximum(point -> point.loss, points) / 2))
    y(loss) = 416 - 272 * loss / y_limit
    x_left, x_right = 100, 744
    fmt(rms) = iszero(rms) ? "0" : replace(@sprintf("%+.3f", rms), "-" => "−")
    label(x, y, value; size=16, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$value</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 528" width="800" height="528"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif" fill="#182a3b">
        <title id="title">Likelihood profiles of the Japan–US weather contrast</title>
        <desc id="description">Training log-likelihood loss from a shared saved center along the strong and
        weak fixed-feature country contrast directions at two matched steps on each side. A dashed horizontal
        line marks a descriptive two-log-unit loss.</desc>
        <rect width="800" height="528" fill="white"/>""")
    label(52, 41, "Likelihood profiles of the Japan–US weather contrast", size=23, weight=700)
    label(52, 68, "Separate fixed-feature fit · $training_weeks training weeks, 2013–2016")

    for loss in 0:2:y_limit
        stroke = loss == 0 ? "#84929e" : "#e5e9ec"
        tick_y = y(loss)
        println(io, """<path d="M $x_left $tick_y H $x_right" stroke="$stroke"/>""")
        label(x_left - 12, tick_y + 5, loss; anchor="end")
    end
    println(io, """<path d="M $x_left $(y(y_limit)) V $(y(0))" stroke="#84929e"/>
        <text transform="translate(51 280) rotate(-90)" text-anchor="middle" font-size="16">
          Joint training log-likelihood loss
        </text>""")
    for rms in (-0.020, -0.010, 0.0, 0.010, 0.020)
        tick_x = x(rms)
        println(io, """<path d="M $tick_x $(y(0)) v 5" stroke="#84929e"/>""")
        label(tick_x, 443, fmt(rms); anchor="middle")
    end
    label(422, 476, "Signed minimum daily RMS change in log weather contribution"; anchor="middle")

    reference_y = y(FIXED_PROFILE_REFERENCE)
    println(io, """<path d="M $x_left $reference_y H $x_right" stroke="#71808b" stroke-dasharray="6 5"/>""")
    label(422, reference_y - 9, "2 log units · descriptive reference"; size=14, anchor="middle")

    for (axis, name, color, dash, legend_x) in
        (("strong", "Strong direction", "#235b8e", "none", 222),
         ("weak", "Weak direction", "#995022", "8 5", 452))
        rows = filter(point -> point.axis == axis, points)
        center = (; axis, rms=0.0, loss=0.0)
        profile = vcat(rows[1:2], [center], rows[3:4])
        coords = join(("$(x(point.rms)),$(y(point.loss))" for point in profile), ' ')
        println(io, """<polyline points="$coords" fill="none" stroke="$color"
            stroke-width="2.5" stroke-dasharray="$dash" stroke-linejoin="round"/>
            <path d="M $legend_x 106 h 40" fill="none" stroke="$color" stroke-width="2.5" stroke-dasharray="$dash"/>""")
        function marker(px, py, class, detail="")
            shape = axis == "strong" ?
                """<circle class="$class" cx="$px" cy="$py" r="5" fill="$color">""" :
                """<rect class="$class" x="$(px - 5)" y="$(py - 5)" width="10" height="10" fill="$color">"""
            tag = axis == "strong" ? "circle" : "rect"
            println(io, "$shape<title>$detail</title></$tag>")
        end
        marker(legend_x + 20, 106, "legend", name)
        label(legend_x + 51, 111, name)
        for point in rows
            detail = "$name, RMS $(fmt(point.rms)): loss $(@sprintf("%.3f", point.loss))"
            marker(x(point.rms), y(point.loss), "profile-point", detail)
        end
    end
    println(io, """<path class="saved-center" d="M 422 409 l 7 7 l -7 7 l -7 -7 Z">
        <title>Saved center, RMS 0 and loss 0</title></path>""")
    label(422, 389, "Saved center"; size=14, anchor="middle", weight=700)
    label(422, 506, "Markers show saved fits. Connecting segments guide the eye."; size=13, anchor="middle")
    println(io, "</svg>")
end

function fixed_country_profile_figure(inner_dir, outer_dir, output)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    inputs = map((inner_dir, outer_dir)) do directory
        content = read(joinpath(directory, "run.toml"), String)
        (; producer=TOML.parse(content), run_sha256=bytes2hex(sha256(content)))
    end
    points = matched_fixed_profiles((input.producer for input in inputs)...)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "reference_log_likelihood_loss" => FIXED_PROFILE_REFERENCE,
        "inputs" => Dict(name => Dict(pairs(input)) for (name, input) in zip(("rms_0.010", "rms_0.020"), inputs)),
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        training_weeks = first(inputs).producer["training_weeks"]
        open(io -> write_fixed_country_profile_svg(io, points, training_weeks), joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("usage: pilot_fixed_country_profile_figure.jl RMS_0.010_DIR RMS_0.020_DIR NEW_OUTPUT_DIR")
    fixed_country_profile_figure(ARGS...)
end
