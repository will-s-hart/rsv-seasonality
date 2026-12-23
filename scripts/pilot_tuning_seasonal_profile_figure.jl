#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const SEASONAL_PROFILE_REPORT = "reports/2026-12-18_will_temporal_weather_anomalies.md"
const SEASONAL_PROFILE_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/477"
const SEASONAL_PROFILE_REFIT_REPORT = "https://github.com/will-s-hart/rsv-seasonality/blob/6e91ceacc8a150190771a606ca9e07673342f96b/reports/2026-12-19_will_full_origin_profile_common_dispersion.md"
const SEASONAL_PROFILE_WEEKS = 52
# Transcribe the reported contrasts, which were computed before rounding the arm scores.
const SEASONAL_PROFILE_SCORES = (
    (; location="Hokkaido", difference=0.99),
    (; location="Okinawa", difference=-1.51),
    (; location="HHS Region 1", difference=8.93),
    (; location="HHS Region 5", difference=7.16),
)

function write_tuning_seasonal_profile_svg(io)
    signed(value) = replace(@sprintf("%+.2f", value), "-" => "−")
    description = join(("$(row.location) $(signed(row.difference))" for row in SEASONAL_PROFILE_SCORES), ", ")
    score_x(value) = 315 + 38 * value
    label(x, y, value; size=16, anchor="start", weight=400, color="#182a3b") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 392" width="760" height="392"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">Measured weather versus the seasonal profile</title>
        <desc id="description">2017 tuning log score differences for the same fitted linear model over
        $SEASONAL_PROFILE_WEEKS matched weeks per location, in log units. Positive values favor measured
        weather. $description.</desc>
        <rect width="760" height="392" fill="white"/>""")
    label(32, 44, "Measured weather versus the seasonal profile"; size=25, weight=700)
    label(32, 75, "2017 tuning · Same fitted model · $SEASONAL_PROFILE_WEEKS matched weeks per location";
          color="#526273")

    label(score_x(-0.27), 117, "Favors profile"; size=13, anchor="end", color="#526273")
    label(score_x(0.27), 117, "Favors measured weather"; size=13, color="#526273")
    for tick in -2:2:10
        x = score_x(tick)
        color = iszero(tick) ? "#526273" : "#d7dfe6"
        println(io, """<path d="M $x 130 V 308" stroke="$color"/>""")
        label(x, 332, replace(string(tick), "-" => "−"); size=14, anchor="middle", color="#526273")
    end
    for (index, row) in enumerate(SEASONAL_PROFILE_SCORES)
        y = 154 + 43 * (index - 1)
        x = score_x(row.difference)
        label(32, y + 5, row.location)
        println(io, """<path d="M $(score_x(0)) $y H $x" stroke="#245c85" stroke-width="3"/>
            <circle cx="$x" cy="$y" r="5" fill="#245c85"/>""")
        outward = sign(row.difference)
        label(x + 11 * outward, y + 5, signed(row.difference); weight=700,
              anchor=outward < 0 ? "end" : "start")
    end
    label(score_x(4), 367, "2017 log score difference (measured − seasonal profile)"; anchor="middle")
    println(io, "</svg>")
end

function write_tuning_seasonal_profile_caption(io)
    println(io, """
        **Supplementary figure. Measured weather versus the training-average seasonal profile in 2017.** Each point is the measured-weather score minus the seasonal-profile score for the saved zero-lag linear weather model. Scores sum weekly log predictive masses over the same $SEASONAL_PROFILE_WEEKS complete native weeks within each location. Japan scores pediatric sentinel case counts with a site-offset negative binomial model (NB2). The US scores PCR positives conditional on tests with a beta-binomial model.

        Starting on 1 January 2017, the profile arm replaces measured temperature and specific humidity with each location’s unsmoothed calendar-day averages from 2013–2016, using the original training scaling. Both arms share the fitted parameters and the renewal state at the switch. The differences describe the score change under the input switch in this fitted model for one tuning year. The separate comparison at the harmonic dispersions refits both weather arms using their respective training weather and carries forward each arm’s own renewal state. [Published fixed-fit comparison]($SEASONAL_PROFILE_PR) · [Separate refit comparison]($SEASONAL_PROFILE_REFIT_REPORT)
        """)
end

function run_tuning_seasonal_profile_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    file_digest(path) = bytes2hex(open(sha256, path))
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => file_digest(@__FILE__),
        "environment_project_sha256" => file_digest(project),
        "started_at_utc" => started, "synthetic" => false, "refit" => false, "rescore" => false,
        "source_pr" => SEASONAL_PROFILE_PR, "source_report" => SEASONAL_PROFILE_REPORT,
        "source_report_sha256" => file_digest(joinpath(root, SEASONAL_PROFILE_REPORT)),
        "variant" => "linear", "lag_days" => 0, "screen" => "baseline",
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR",
        "training_bounds" => ["2013-01-01", "2016-12-31"],
        "tuning_year" => 2017, "matched_weeks_per_location" => SEASONAL_PROFILE_WEEKS,
        "profile_switch_date" => "2017-01-01",
        "profile" => "Unsmoothed location and calendar-day means from 2013–2016 using the fitted scaling",
        "contrast" => "Measured minus profile, sum of weekly log predictive masses within location",
        "scores" => [Dict("location" => row.location, "difference" => row.difference)
                     for row in SEASONAL_PROFILE_SCORES],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = file_digest(manifest))

    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_tuning_seasonal_profile_svg, joinpath(result, "figure.svg"), "w")
        open(write_tuning_seasonal_profile_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_tuning_seasonal_profile_figure.jl NEW_OUTPUT_DIR")
    run_tuning_seasonal_profile_figure(only(ARGS))
end
