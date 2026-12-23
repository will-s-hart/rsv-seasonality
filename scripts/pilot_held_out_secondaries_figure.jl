#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const SECONDARIES_REPORT = "reports/2026-12-22_will_m5_held_out_evaluation.md"
const SECONDARIES_DECISIONS = "notes/decisions.md"
const SECONDARIES_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/600"
const SECONDARIES_FREEZE = "https://github.com/will-s-hart/rsv-seasonality/blob/pilot-freeze/notes/decisions.md#freeze-addendum-20-december-2026"
const SECONDARIES_STREAMS = (
    (; name="Japan", label="Japan · Sentinel case counts", law="sentinel site-offset NB2",
       locations=("Hokkaido", "Okinawa"), harmonic_anchor=8.698, linear_anchor=3.719),
    (; name="US", label="US · PCR positives", law="beta-binomial conditional on reported PCR tests",
       locations=("HHS Region 1", "HHS Region 5"), harmonic_anchor=175.474, linear_anchor=84.044),
)

function combined_secondary_rows(lines, header)
    header_row = findfirst(==(header), lines)
    isnothing(header_row) && error("Missing published table with header $header")
    table = Iterators.takewhile(line -> startswith(line, '|'), @view lines[header_row + 2:end])
    rows = Dict()
    for line in table
        fields = strip.(split(line, '|'; keepempty=false))
        location, period = fields[1:2]
        period == "All" || continue
        haskey(rows, location) && error("Duplicate combined-period row for $location")
        rows[location] = fields
    end
    expected = Set(location for stream in SECONDARIES_STREAMS for location in stream.locations)
    Set(keys(rows)) == expected || error("Missing or unexpected locations in the combined-period table")
    return rows
end

function read_held_out_secondaries(report)
    lines = split(report, '\n')
    primary = combined_secondary_rows(lines,
        "| Location | Period | Weeks | Exposure | Harmonics | Linear weather | D | B |")
    common = combined_secondary_rows(lines,
        "| Location | Period | Harmonic anchor H | Harmonic anchor L | Harmonic anchor D | Linear anchor H | Linear anchor L | Linear anchor D |")
    variants = combined_secondary_rows(lines,
        "| Location | Period | Profile linear | Profile minus harmonics | Actual linear minus profile | Shared neural | Neural minus harmonics | Neural minus actual linear |")
    # Read the published paired differences directly. Subtracting rounded totals
    # can change the displayed value by one hundredth of a log unit.
    return Dict(location => (;
        name=location,
        matched_weeks=parse(Int, primary[location][3]),
        primary_d=parse(Float64, primary[location][7]),
        harmonic_anchor_d=parse(Float64, common[location][5]),
        linear_anchor_d=parse(Float64, common[location][8]),
        actual_minus_profile=parse(Float64, variants[location][5]),
        neural_minus_actual=parse(Float64, variants[location][8]),
    ) for stream in SECONDARIES_STREAMS for location in stream.locations)
end

secondary_score_text(score) = replace(@sprintf("%+.2f", score), "-" => "−")

function write_held_out_secondaries_svg(io, rows)
    ink, muted = "#1e2933", "#4d606b"
    harmonic, linear = "#1c647d", "#9e4825"
    label(x, y, value; size=14, anchor="start", weight=400, color=ink) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    line(x1, y1, x2, y2; color="#dce4e7", width=1) = println(io,
        """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color" stroke-width="$width"/>""")

    function dispersion_mark(x, y, treatment)
        if treatment == :primary_d
            println(io, """<circle cx="$x" cy="$y" r="4.5" fill="white" stroke="$muted" stroke-width="1.8"/>""")
        elseif treatment == :harmonic_anchor_d
            println(io, """<circle cx="$x" cy="$y" r="4.5" fill="$harmonic"/>""")
        else
            println(io, """<path d="M $x $(y - 5) l 5 5 -5 5 -5 -5 Z" fill="$linear"/>""")
        end
    end

    function axis(x_start, top, bottom, low, high, ticks)
        score_x(value) = x_start + 345 * (value - low) / (high - low)
        for tick in ticks
            x = score_x(tick)
            line(x, top, x, bottom; color=iszero(tick) ? "#768994" : "#dce4e7")
            label(x, bottom + 19, replace(string(tick), "-" => "−"); size=12, anchor="middle", color=muted)
        end
        return score_x
    end

    function score_label(x, y, score; color=ink)
        label(x + (score < 0 ? -9 : 9), y + 4, secondary_score_text(score);
              size=12, anchor=score < 0 ? "end" : "start", weight=600, color)
    end

    println(io, """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1100 772" width="1100" height="772"
             role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
          <title id="title">Registered secondary comparisons for the 2018–2019 temporal hold-out</title>
          <desc id="description">Three comparisons of scores summed over the matched native weeks in 2018 and
          2019. A shows linear weather minus harmonics at model-specific dispersion and at common harmonic and
          linear dispersion anchors with the forecasts held fixed. B compares actual-weather linear with the
          independently refitted seasonal-profile linear model. C compares the four-unit shared neural model
          with actual-weather linear. The two countries use different observation streams and separate axes.
          The accompanying caption tabulates all values.</desc>
          <rect width="1100" height="772" fill="white"/>
        """)
    label(34, 44, "Registered secondary comparisons, 2018–2019"; size=26, weight=700)
    label(34, 73, "Differences in total log predictive mass over matched native weeks (log units)"; size=15, color=muted)
    for (stream, x) in zip(SECONDARIES_STREAMS, (34, 563))
        label(x, 109, stream.label; size=18, weight=700)
    end

    line(34, 127, 1066, 127; color="#9aaab3")
    label(34, 154, "A  Common dispersion"; size=17, weight=700)
    label(34, 178, "Linear weather − harmonics (D)"; color=muted)
    for (x, key, legend) in ((414, :primary_d, "Primary (own dispersion)"),
                              (637, :harmonic_anchor_d, "Harmonic anchor"),
                              (829, :linear_anchor_d, "Linear anchor"))
        dispersion_mark(x, 174, key)
        label(x + 12, 178, legend; size=13)
    end

    for (stream, panel_x, limits) in zip(SECONDARIES_STREAMS, (34, 563),
                                         ((-150, 240, (-100, 0, 100, 200)),
                                          (-25, 210, (0, 50, 100, 150, 200))))
        x = axis(panel_x + 126, 195, 337, limits...)
        for (name, center) in zip(stream.locations, (226, 301))
            label(panel_x, center + 5, name; weight=600)
            for (key, offset, color) in ((:primary_d, -19, muted),
                                        (:harmonic_anchor_d, 0, harmonic),
                                        (:linear_anchor_d, 19, linear))
                score = getproperty(rows[name], key)
                dispersion_mark(x(score), center + offset, key)
                score_label(x(score), center + offset, score; color)
            end
        end
    end

    for (top, title, contrast, key, axes) in (
        (378, "B  Seasonal-profile comparison", "Actual-weather linear − seasonal-profile linear refit",
         :actual_minus_profile, ((-14, 4, (-12, -8, -4, 0, 4)), (-8, 75, (0, 20, 40, 60)))),
        (555, "C  Shared neural comparison", "Four-unit shared neural − actual-weather linear",
         :neural_minus_actual, ((-555, 15, (-500, -400, -300, -200, -100, 0)), (-14, 2, (-12, -8, -4, 0)))),
    )
        line(34, top, 1066, top; color="#9aaab3")
        label(34, top + 27, title; size=17, weight=700)
        label(34, top + 50, contrast; color=muted)
        for (stream, panel_x, limits) in zip(SECONDARIES_STREAMS, (34, 563), axes)
            x = axis(panel_x + 126, top + 65, top + 137, limits...)
            for (name, y) in zip(stream.locations, (top + 85, top + 119))
                score = getproperty(rows[name], key)
                label(panel_x, y + 5, name; weight=600)
                line(x(0), y, x(score), y; color="#31596d", width=5)
                score_label(x(score), y, score)
            end
        end
    end
    label(34, 749, "Positive values favor the first model in each contrast. Axes vary by country and comparison.";
          size=13, color=muted)
    println(io, "</svg>")
end

function write_held_out_secondaries_caption(io, rows)
    japan, us = SECONDARIES_STREAMS
    println(io, """
        **Supplementary figure. Registered secondary comparisons for the 2018–2019 temporal hold-out.** Scores sum weekly log predictive masses over the same complete native weeks used for the primary comparison at each location. Positive differences favor the first model in each contrast. Axes are separate for Japan’s sentinel case counts and US PCR positives.

        **A.** D is linear weather minus harmonics. The primary comparison uses each model’s own training-estimated dispersion. At each common anchor, both forecasts are evaluated at the dispersion estimated by the named model, holding each forecast’s original mean in Japan or PCR positivity in the US fixed. The harmonic and linear anchors are NB2 shapes $(japan.harmonic_anchor) and $(japan.linear_anchor) in Japan and beta-binomial concentrations $(us.harmonic_anchor) and $(us.linear_anchor) in the US. Okinawa favors harmonics at both anchors.

        **B.** The seasonal-profile linear model was independently refitted on the 2013–2016 mean seasonal weather at each location and forecast using that same profile. Actual-weather linear scores higher in both US regions and lower at both Japanese locations. This split describes predictive performance under two fitted recipes. Causal attribution is outside the scope of this comparison.

        **C.** The selected four-unit shared neural model (L2 penalty 0.1) scores lower than actual-weather linear at each location over the combined two years. The registered temporal classification, *shared climate response supported*, uses the primary comparison. [Published M5 evaluation]($SECONDARIES_PR) · [Registered rules]($SECONDARIES_FREEZE)

        | Location | Matched weeks | Primary D | Harmonic anchor D | Linear anchor D | Actual − profile | Neural − actual |
        | --- | ---: | ---: | ---: | ---: | ---: | ---: |""")
    for stream in SECONDARIES_STREAMS, name in stream.locations
        row = rows[name]
        values = map(secondary_score_text, (row.primary_d, row.harmonic_anchor_d, row.linear_anchor_d,
                                            row.actual_minus_profile, row.neural_minus_actual))
        println(io, "| $name | $(row.matched_weeks) | ", join(values, " | "), " |")
    end
end

function run_held_out_secondaries_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    digest(path) = bytes2hex(open(sha256, path))
    source = read(joinpath(root, SECONDARIES_REPORT), String)
    rows = read_held_out_secondaries(source)

    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project), "started_at_utc" => started,
        "synthetic" => false, "operation" => "render published temporal secondary scores",
        "source_pr" => SECONDARIES_PR, "source_report" => SECONDARIES_REPORT,
        "source_report_sha256" => bytes2hex(sha256(source)),
        "freeze_decisions" => SECONDARIES_DECISIONS,
        "freeze_decisions_sha256" => digest(joinpath(root, SECONDARIES_DECISIONS)),
        "screen" => "baseline", "weather_lag_days" => 0,
        "training_years" => collect(2013:2016), "score_years" => [2018, 2019],
        "score_unit" => "sum of paired weekly log predictive mass differences",
        "period" => "combined", "neural_hidden_units" => 4, "neural_l2" => 0.1,
        "streams" => [Dict(
            "country" => stream.name, "observation_law" => stream.law,
            "harmonic_anchor" => stream.harmonic_anchor, "linear_anchor" => stream.linear_anchor,
            "locations" => [Dict(String(k) => v for (k, v) in pairs(rows[name])) for name in stream.locations],
        ) for stream in SECONDARIES_STREAMS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))

    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_held_out_secondaries_svg(io, rows), joinpath(result, "figure.svg"), "w")
        open(io -> write_held_out_secondaries_caption(io, rows), joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_held_out_secondaries_figure.jl NEW_OUTPUT_DIR")
    run_held_out_secondaries_figure(only(ARGS))
end
