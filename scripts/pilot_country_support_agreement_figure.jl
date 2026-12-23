#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_country_support_agreement_figure.jl NEW_OUTPUT_DIR
using Dates, Printf, SHA, TOML

const COUNTRY_SUPPORT_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
# The plotted counts and rounded RMS values are from #556 and #590.
const COUNTRY_SUPPORT_ROWS = (
    (; unit="country", minimum_days=1, cells=87, same_sign=65, rms=0.366, source_pr=556),
    (; unit="country", minimum_days=10, cells=59, same_sign=44, rms=0.333, source_pr=556),
    (; unit="location", minimum_days=1, cells=25, same_sign=20, rms=0.229, source_pr=590),
    (; unit="location", minimum_days=10, cells=7, same_sign=6, rms=0.163, source_pr=590),
)
const COUNTRY_SUPPORT_STRICT_COVERAGE = (
    (; location="Hokkaido", days=202),
    (; location="Okinawa", days=190),
    (; location="HHS Region 1", days=119),
    (; location="HHS Region 5", days=178),
)
const COUNTRY_SUPPORT_TRAINING_DAYS = 1461

function write_country_support_agreement_svg(io)
    label(x, y, value; size=16, anchor="start", weight=400, color="#202c38") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    line(x1, y1, x2, y2; color="#d7dfe6") = println(io,
        """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color"/>""")
    rect(x, y, width, height, fill) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$fill"/>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 620"
        width="1000" height="620" role="img" aria-labelledby="title description"
        font-family="DejaVu Sans, sans-serif" font-variant-numeric="tabular-nums">
        <title id="title">Agreement between fitted Japan–US weather contrasts</title>
        <desc id="description">The country-mixed neural and fixed-feature fits agree in sign
        in 65 of 87 cells at one day per country, 44 of 59 at ten days per country,
        20 of 25 at one day per location, and six of seven at ten days per location.
        Their RMS differences are 0.366, 0.333, 0.229 and 0.163 log units, respectively.
        The seven strictest cells account for 8 to 14 percent of each location's weather days.</desc>
        <rect width="1000" height="620" fill="white"/>""")
    label(32, 43, "Agreement between fitted Japan–US weather contrasts"; size=26, weight=700)
    label(32, 71, "Country-mixed neural and fixed-feature fits · 2013–2016"; color="#526273")

    label(32, 118, "A   Agreement across weather cells"; size=19, weight=700)
    label(32, 152, "Minimum support in each cell"; size=14, weight=700)
    label(395, 152, "Same sign / cells"; size=14, anchor="middle", weight=700)
    label(698, 152, "RMS difference (log units)"; size=14, anchor="middle", weight=700)

    rect(24, 244, 952, 80, "#f4f7fa")
    rms_x(rms) = 528 + 340 * rms / 0.4
    for tick in 0:0.1:0.4
        x = rms_x(tick)
        line(x, 166, x, 324)
        label(x, 344, @sprintf("%.1f", tick); size=13, anchor="middle")
    end
    for (index, row) in enumerate(COUNTRY_SUPPORT_ROWS)
        y = 184 + 40 * (index - 1)
        unit_name = row.unit == "country" ? "country (locations pooled)" : "location (all four)"
        days = row.minimum_days == 1 ? "day" : "days"
        label(32, y + 5, "≥$(row.minimum_days) $days per $unit_name"; size=15)
        label(395, y + 5, "$(row.same_sign) / $(row.cells)"; anchor="middle")
        println(io, """<circle cx="$(rms_x(row.rms))" cy="$y" r="5.5" fill="#245c85"/>""")
        label(963, y + 5, @sprintf("%.3f", row.rms); anchor="end")
    end
    label(32, 367, "Both contrasts were negative in every sign match."; size=14, color="#526273")
    line(32, 387, 968, 387)

    label(32, 421, "B   Weather days in the seven cells with ≥10 days per location"; size=19, weight=700)
    label(963, 448, "Covered days"; size=14, weight=700, anchor="end")
    coverage_x(fraction) = 245 + 520 * fraction / 0.20
    for tick in 0:0.05:0.20
        x = coverage_x(tick)
        line(x, 453, x, 574)
        label(x, 594, @sprintf("%.0f%%", 100 * tick); size=13, anchor="middle")
    end
    for (index, row) in enumerate(COUNTRY_SUPPORT_STRICT_COVERAGE)
        y = 467 + 29 * (index - 1)
        fraction = row.days / COUNTRY_SUPPORT_TRAINING_DAYS
        label(32, y + 5, row.location; size=15)
        rect(coverage_x(0), y - 7, coverage_x(fraction) - coverage_x(0), 14, "#287869")
        label(coverage_x(fraction) + 9, y + 5, @sprintf("%.1f%%", 100 * fraction); size=14)
        label(963, y + 5, "$(row.days) / 1,461"; size=15, anchor="end")
    end
    println(io, "</svg>")
end

function write_country_support_agreement_caption(io)
    println(io, """
        **Figure. Agreement between country-mixed neural and fixed-feature Japan–US weather contrasts.** (A) Each cell is 2 °C wide in temperature and 1 g/kg wide in specific humidity. Country support pools location-days separately within Japan (Hokkaido and Okinawa) and the US (HHS Regions 1 and 5). Four-location support requires the stated minimum in each location separately. The two fits evaluate the Japan-minus-US difference in log weather multipliers at the same observed weather pairs, relative to a common observed reference. Within each cell, the two countries contribute equal weight, spread evenly over their own days. Eligible cells contribute equally to the sign counts and root-mean-square (RMS) difference. Every sign match was negative, meaning both fits assigned Japan a smaller relative weather multiplier than the US.

        (B) The strictest support rule leaves seven cells covering 8–14% of each location’s 1,461 weather days from 2013–2016. The lower RMS difference in those cells describes agreement within that subset. Days can be consecutive and count toward weather coverage. The figure describes agreement between saved training-fit point estimates. Sampling uncertainty, predictive performance and generalisation beyond the four locations remain open. [Country-pooled support]($COUNTRY_SUPPORT_PR_ROOT/556) · [Four-location support]($COUNTRY_SUPPORT_PR_ROOT/590)
        """)
end

function run_country_support_agreement_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, project)),
        "started_at_utc" => started, "synthetic" => false, "training_only" => true,
        "training_bounds" => ["2013-01-01", "2016-12-31"], "refit" => false,
        "source_prs" => ["$COUNTRY_SUPPORT_PR_ROOT/556", "$COUNTRY_SUPPORT_PR_ROOT/590"],
        "variants" => ["country_mixed_neural", "fixed_mixed"], "lag_days" => 0,
        "screen" => "baseline", "japan_law" => "site-offset NB2", "pcr_law" => "beta-binomial",
        "weather_bin_widths_c_g_kg" => [2, 1],
        "reference_temperature_c" => -1.069751304, "reference_specific_humidity_g_kg" => 2.590713683,
        "weighting" => "equal countries within cell, equal location-days within country, equal cells within subset",
        "contrast" => "Japan minus US log weather multiplier relative to the same observed reference",
        "strict_coverage_days_per_location" => COUNTRY_SUPPORT_TRAINING_DAYS,
        "support_rows" => [Dict(string(key) => value for (key, value) in pairs(row)) for row in COUNTRY_SUPPORT_ROWS],
        "strict_coverage" => Dict(row.location => row.days for row in COUNTRY_SUPPORT_STRICT_COVERAGE),
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_country_support_agreement_svg, joinpath(result, "figure.svg"), "w")
        open(write_country_support_agreement_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_country_support_agreement_figure.jl NEW_OUTPUT_DIR")
    run_country_support_agreement_figure(only(ARGS))
end
