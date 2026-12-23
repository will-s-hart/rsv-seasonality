#!/usr/bin/env julia
# Use the temporal observations export and score run records from the M5 report.
# See reports/2026-12-22_will_m5_held_out_evaluation.md#reproduce-the-scores.
using Dates, Printf, SHA, TOML

include("pilot_evaluation_score.jl")

const TRAJECTORY_PANELS = (
    (; id="JP-01", name="Hokkaido", unit="Cases per paediatric sentinel", tick=1),
    (; id="JP-47", name="Okinawa", unit="Cases per paediatric sentinel", tick=3),
    (; id="hhs1", name="HHS Region 1", unit="PCR positivity (%)", tick=5),
    (; id="hhs5", name="HHS Region 5", unit="PCR positivity (%)", tick=5),
)
const TRAJECTORY_MODELS = (
    (; variant="harmonic", role="baseline", label="Annual and semiannual harmonics",
       color="#b2541a", dash="7 5"),
    (; variant="linear", role="comparison", label="Linear weather", color="#15668b", dash="none"),
)
const TRAJECTORY_M5_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/600"

trajectory_values(obs::JapanObservation, harmonic::NB2, linear::NB2) =
    (; observed=obs.cases / obs.sites.network_sites,
       harmonic=harmonic.mu / obs.sites.network_sites, linear=linear.mu / obs.sites.network_sites)
trajectory_values(obs::USObservation, harmonic::BetaBinomialPositivity, linear::BetaBinomialPositivity) =
    (; observed=100 * obs.positives / obs.denominator.tests, harmonic=100 * harmonic.p, linear=100 * linear.p)

function read_temporal_trajectories(observations_file, handoff)
    locations = SCORE_TARGETS["none"]
    sources = Dict{String, String}()
    predictions = map(TRAJECTORY_MODELS) do model
        record_bytes = read(joinpath(handoff, "temporal", model.role, "run.toml"))
        record = TOML.parse(String(copy(record_bytes)))
        settings = Dict("target" => "none", "screen" => "baseline", "role" => model.role, "mode" => "blind")
        record["run_configuration"] == settings || error("Expected the original M5 temporal $(model.role) run")
        sources["$(model.variant)_score_run_sha256"] = score_digest(record_bytes)
        observation_pin = record["evaluation_observations_sha256"]
        get!(sources, "observations_sha256", observation_pin) == observation_pin ||
            error("M5 temporal score runs use different observation exports")
        relative_path = "data/pilots/m5-blind/predictions/temporal/$(model.variant)/distributions.csv"
        pin = record["evaluation_score_inputs_sha256"]
        sources["$(model.variant)_distributions"] = relative_path
        sources["$(model.variant)_distributions_sha256"] = pin
        read_scoring_weeks(read_score_input(joinpath(SCORE_ROOT, relative_path), pin),
                           SCORE_DISTRIBUTION_HEADER, "distributions") do row
            row[1] == "none" || error("Expected the temporal prediction target")
            key = score_week_key(row[2:4]..., locations)
            return key, score_distribution(key[1], row[5:end]...; allow_binomial=false)
        end
    end
    observations = read_scoring_weeks(read_score_input(observations_file, sources["observations_sha256"]),
                                       SCORE_OBSERVATION_HEADER, "observations") do row
        key = score_week_key(row[1], row[5], row[6], locations)
        return key, score_observation(key[1], row[9:end]...)
    end
    harmonic, linear = predictions
    keys(observations) == keys(harmonic) == keys(linear) ||
        error("Observations and predictions must cover the same native weeks")
    weeks = sort!(collect(keys(observations)))
    series = Dict(panel.id => [
        (; date=key[2] + Day(3), trajectory_values(observations[key], harmonic[key], linear[key])...)
        for key in weeks if key[1] == panel.id
    ] for panel in TRAJECTORY_PANELS)
    return series, sources
end

function write_temporal_trajectories_svg(io, series)
    ink, muted, grid = "#192d3b", "#48606e", "#dce5eb"
    label(x, y, value; size=13, color=ink, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" fill="$color" text-anchor="$anchor" font-weight="$weight">$value</text>""")
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1020 865" width="1020" height="865"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">Observed and predicted weekly RSV surveillance, 2018–2019</title>
        <desc id="description">Observed surveillance points and two fitted models' held-out weekly means for
        Hokkaido, Okinawa, HHS Region 1 and HHS Region 5. Japan panels show cases per paediatric sentinel.
        US panels show PCR positivity as a percentage. Each panel has its own y-axis scale. Points and
        line vertices appear at native week midpoints. The predictions use realized weather and recorded
        surveillance exposure in a retrospective evaluation.</desc>
        <rect width="1020" height="865" fill="white"/>""")
    label(36, 39, "Observed and predicted weekly RSV surveillance, 2018–2019"; size=25, weight=700)
    println(io, """<circle cx="43" cy="67" r="2.7" fill="$ink"/>""")
    label(54, 72, "Observed")
    for (left, model) in zip((146, 420), TRAJECTORY_MODELS)
        println(io, """<path d="M $left 67 h 29" stroke="$(model.color)" stroke-width="2.5" stroke-dasharray="$(model.dash)"/>""")
        label(left + 36, 72, model.label)
    end

    left, right = 75, 986
    first_date, end_date = Date(2018, 1, 1), Date(2020, 1, 1)
    x(date) = left + (right - left) * Dates.value(date - first_date) / Dates.value(end_date - first_date)
    quarters = first_date:Month(3):end_date
    for (index, panel) in enumerate(TRAJECTORY_PANELS)
        rows = series[panel.id]
        maximum_value = maximum(max(row.observed, row.harmonic, row.linear) for row in rows)
        top_tick = panel.tick * max(1, ceil(Int, maximum_value / panel.tick))
        top, bottom = 123 + 174 * (index - 1), 256 + 174 * (index - 1)
        y(value) = bottom - (bottom - top) * value / top_tick
        println(io, """<g aria-label="$(panel.name)">""")
        label(36, top - 13, panel.name; size=17, weight=700)
        label(right, top - 13, "$(panel.unit) · $(length(rows)) weeks"; anchor="end", color=muted)
        for tick in 0:panel.tick:top_tick
            position = y(tick)
            line_color = iszero(tick) ? muted : grid
            println(io, """<path d="M $left $position H $right" stroke="$line_color"/>""")
            label(left - 9, position + 4, tick; anchor="end", color=muted)
        end
        for quarter in quarters
            position = x(quarter)
            line_color = month(quarter) == 1 ? "#9baab5" : grid
            println(io, """<path d="M $position $top V $bottom" stroke="$line_color"/>""")
        end

        for model in TRAJECTORY_MODELS
            coordinates = map(eachindex(rows)) do i
                row = rows[i]
                consecutive = i > 1 && row.date - rows[i - 1].date == Day(7)
                command = consecutive ? 'L' : 'M'
                @sprintf("%c %.2f %.2f", command, x(row.date), y(getproperty(row, Symbol(model.variant))))
            end
            d = join(coordinates, ' ')
            println(io, """<path d="$d" fill="none" stroke="$(model.color)" stroke-width="2.5"
                stroke-dasharray="$(model.dash)" stroke-linejoin="round"/>""")
        end
        for row in rows
            @printf(io, "<circle cx=\"%.2f\" cy=\"%.2f\" r=\"2.35\" fill=\"%s\"/>\n",
                    x(row.date), y(row.observed), ink)
        end
        println(io, "</g>")
    end

    for quarter in quarters[1:end-1]
        label(x(quarter), 802, monthabbr(month(quarter)); anchor="middle", color=muted)
    end
    for year in 2018:2019
        label(x(Date(year, 7, 1)), 827, year; anchor="middle", size=15, weight=700)
    end
    label((left + right) / 2, 850, "Native surveillance week midpoint"; anchor="middle", color=muted)
    println(io, "</svg>")
end

function write_temporal_trajectories_caption(io, series)
    counts = [length(series[panel.id]) for panel in TRAJECTORY_PANELS]
    println(io, """
        **Weekly RSV surveillance and predictive means in the frozen 2018–2019 temporal evaluation.**
        Dots show observed values on the same complete baseline-screened weeks used in the primary
        scores ($(counts[1]) Hokkaido, $(counts[2]) Okinawa, $(counts[3]) HHS Region 1 and $(counts[4]) HHS Region 5).
        The solid line shows the zero-lag linear temperature and specific humidity model. The dashed
        line shows the location-specific annual and semiannual harmonic comparator. Each point and
        line vertex lies at the midpoint of its native surveillance week (Monday–Sunday in Japan
        and Sunday–Saturday in the US). Lines join consecutive native weeks.

        In Japan, the dots are reported paediatric cases per recorded sentinel site, and the lines
        are each model’s NB2 expected case count divided by the same weekly site count. In the US,
        the dots are PCR positives divided by reported PCR tests, multiplied by 100. The lines are
        100 times the beta-binomial mean positivity conditional on that week’s reported test count.
        All four panels have separate y-axis scales.

        Both models’ means fall below the sharp 2019 Okinawa peak and the winter highs in both
        US regions.

        The fixed models were fitted on 2013–2016 observations, with 2017 reserved for tuning.
        The hold-out was retrospective, with realized weather for the linear model and recorded
        surveillance exposure. The curves display means and omit predictive intervals,
        while the primary predictive log scores compare the full distributions.
        [Published M5 evaluation]($TRAJECTORY_M5_PR)
        """)
end

function run_temporal_trajectories_figure(observations, handoff, output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    series, sources = read_temporal_trajectories(observations, handoff)
    project = Base.active_project()
    digest(path) = bytes2hex(open(sha256, path))
    record = Dict(
        "commit" => readchomp(`git -C $SCORE_ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $SCORE_ROOT --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project), "started_at_utc" => started, "synthetic" => false,
        "source_pr" => TRAJECTORY_M5_PR, "sources" => sources,
        "evaluation" => "retrospective temporal hold-out with realized weather and recorded exposure",
        "training_years" => collect(2013:2016), "tuning_year" => 2017, "held_out_years" => [2018, 2019],
        "variants" => ["harmonics", "linear weather"], "screen" => "baseline", "weather_lag_days" => 0,
        "japan_units" => "NB2 expected and observed weekly cases per recorded paediatric sentinel site",
        "us_units" => "beta-binomial mean and observed weekly percentage of PCR tests reported positive",
        "date_position" => "native week midpoint", "intervals" => false,
        "matched_weeks" => Dict(panel.id => length(series[panel.id]) for panel in TRAJECTORY_PANELS),
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_temporal_trajectories_svg(io, series), joinpath(result, "figure.svg"), "w")
        open(io -> write_temporal_trajectories_caption(io, series), joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error(
        "usage: pilot_held_out_temporal_trajectories_figure.jl OBSERVATIONS_CSV M5_HANDOFF NEW_OUTPUT_DIR")
    run_temporal_trajectories_figure(ARGS...)
end
