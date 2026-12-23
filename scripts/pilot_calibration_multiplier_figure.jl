#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const CALIBRATION_SOURCE = "https://github.com/will-s-hart/rsv-seasonality/pull/597"
const CALIBRATION_PERIOD = ["2013-01-01", "2016-12-31"]
const CALIBRATION_BOUNDS = [-4, 4]
const CALIBRATION_PANELS = (
    (; country="Japan", quantity="Expected weekly reports", family="nb2",
       targets=(("hokkaido", "JP-01", "Hokkaido"), ("okinawa", "JP-47", "Okinawa"))),
    (; country="United States", quantity="PCR positivity odds", family="beta_binomial",
       targets=(("hhs1", "hhs1", "HHS Region 1"), ("hhs5", "hhs5", "HHS Region 5"))),
)
const CALIBRATION_ROLES = (
    (; source="baseline", name="Harmonic", key="harmonic", color="#245974"),
    (; source="comparison", name="Linear weather", key="linear", color="#a34a22"),
)

function read_calibration_summaries(root)
    return map(CALIBRATION_PANELS) do panel
        targets = map(panel.targets) do (fold, target, location)
            path = "data/pilots/m5-blind/calibrated/hold-$fold/run.toml"
            bytes = read(joinpath(root, path))
            digest = bytes2hex(sha256(bytes))
            source = TOML.parse(String(bytes))
            source["role"] == "calibration" && !source["synthetic"] &&
                source["target"] == target && source["family"] == panel.family &&
                source["training_bounds"] == CALIBRATION_PERIOD &&
                source["log_bounds"] == CALIBRATION_BOUNDS && source["screen"] == "baseline" ||
                error("Unexpected calibration settings in $path")
            multipliers = Dict(role.key => source[role.source]["log_multiplier"] for role in CALIBRATION_ROLES)
            all(role -> !source[role.source]["at_bound"] &&
                first(CALIBRATION_BOUNDS) < multipliers[role.key] < last(CALIBRATION_BOUNDS),
                CALIBRATION_ROLES) || error("Expected interior log multipliers in $path")
            return (; target, location, weeks=source["calibration_weeks"], multipliers, path, digest)
        end
        return (; panel.country, panel.quantity, panel.family, targets)
    end
end

function write_calibration_svg(io, panels)
    label(x, y, value; size=16, anchor="start", weight=400, color="#192b36") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    line(x1, y1, x2, y2; color="#dbe3e8", thickness=1) = println(io,
        """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color" stroke-width="$thickness"/>""")
    function mark(x, y, role)
        if role.key == "harmonic"
            println(io, """<circle cx="$x" cy="$y" r="5" fill="$(role.color)"/>""")
        else
            println(io, """<path d="M $x $(y - 6) l 6 6 -6 6 -6 -6 z" fill="$(role.color)"/>""")
        end
    end

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="920" height="414" viewBox="0 0 920 414"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">Observation calibration in same-country transfer</title>
        <desc id="description">Two panels show log multipliers for harmonic and linear weather models.
        Japan scales expected weekly reports using 207 complete weeks per model at each target.
        The United States scales PCR positivity odds using 208 complete weeks per model at each target.
        Values come from calibration on target weeks in 2013–2016 and zero indicates no adjustment.</desc>
        <rect width="920" height="414" fill="white"/>""")
    label(28, 38, "Observation calibration in same-country transfer"; size=27, weight=700)
    label(28, 65, "Multipliers fit on complete target weeks in 2013–2016"; color="#465560")
    for (x, role) in zip((33, 148), CALIBRATION_ROLES)
        mark(x, 91, role)
        label(x + 13, 96, role.name; size=14)
    end

    for (left, letter, panel) in zip((28, 475), ("A", "B"), panels)
        axis_x(value) = left + 144 + 32 * (value - first(CALIBRATION_BOUNDS))
        line(left, 113, left + 417, 113; color="#8999a4")
        label(left, 141, letter; size=17, weight=700)
        label(left + 23, 141, panel.country; size=19, weight=700)
        label(left, 165, panel.quantity; color="#465560")

        for tick in first(CALIBRATION_BOUNDS):2:last(CALIBRATION_BOUNDS)
            x = axis_x(tick)
            line(x, 182, x, 317; color=tick == 0 ? "#788993" : "#dbe3e8",
                 thickness=tick == 0 ? 2 : 1)
            label(x, 337, replace(string(tick), "-" => "−"); size=13, anchor="middle")
        end
        for (target, y) in zip(panel.targets, (212, 281))
            label(left, y, target.location; weight=700)
            label(left, y + 20, "$(target.weeks) weeks per model"; size=13, color="#465560")
            for (role, offset) in zip(CALIBRATION_ROLES, (0, 22))
                value = target.multipliers[role.key]
                x = axis_x(value)
                mark(x, y + offset, role)
                # Keep the value on the same side of zero as its point.
                number = replace(@sprintf("%+.2f", value), "-" => "−")
                text_x, anchor = value < 0 ? (x - 10, "end") : (x + 10, "start")
                println(io, """<text x="$text_x" y="$(y + offset + 4)" font-size="13"
                    text-anchor="$anchor" fill="$(role.color)" stroke="white" stroke-width="3"
                    stroke-linejoin="round" paint-order="stroke">$number</text>""")
            end
        end
        label(axis_x(0), 363, "Log multiplier"; size=14, anchor="middle")
    end
    line(28, 376, 892, 376)
    label(28, 399, "Zero leaves the blind target prediction unchanged."; size=14, color="#465560")
    println(io, "</svg>")
end

function write_calibration_caption(io)
    println(io, """
        **Supplementary figure. Local observation calibration in same-country transfer.** Each point is the fitted log multiplier for a model transferred from the other pilot location in the same country. The harmonic model is the baseline and the linear weather model is the comparison. Calibration uses only complete target weeks in 2013–2016 under the frozen baseline screen. Both models use 207 weeks at each Japanese target and 208 at each US target.

        **A.** In Japan, exponentiating the plotted value gives the multiplier on the expected weekly report count under the site-offset NB2 observation law. **B.** In the US, exponentiating gives the multiplier on PCR positivity odds under the beta-binomial observation law. The two panels show different observation quantities. Zero corresponds to a multiplier of one in both panels. All eight fitted values are strictly inside the prespecified log bounds of −4 and +4. Calibration leaves the renewal dynamics, opening states and observation dispersion fixed.

        The points describe the size and direction of the local observation adjustments. Predictive performance requires a separate evaluation. [Published calibration summaries]($CALIBRATION_SOURCE)
        """)
end

function run_calibration_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    panels = read_calibration_summaries(root)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, project)),
        "started_at_utc" => started, "synthetic" => false,
        "operation" => "render published same-country calibration summaries",
        "source" => CALIBRATION_SOURCE, "refit" => false, "score" => false,
        "calibration_bounds" => CALIBRATION_PERIOD, "observation_screen" => "baseline",
        "log_multiplier_bounds" => CALIBRATION_BOUNDS, "all_multipliers_interior" => true,
        "dynamics_fixed" => true, "opening_states_fixed" => true, "dispersion_fixed" => true,
        "model_roles" => Dict(role.source => role.key for role in CALIBRATION_ROLES),
        "targets" => [Dict(
            "location" => target.location, "target" => target.target, "country" => panel.country,
            "observation_family" => panel.family, "scaled_quantity" => panel.quantity,
            "calibration_weeks_per_model" => target.weeks, "log_multipliers" => target.multipliers,
            "source_path" => target.path, "source_sha256" => target.digest,
        ) for panel in panels for target in panel.targets],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_calibration_svg(io, panels), joinpath(result, "figure.svg"), "w")
        open(write_calibration_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_calibration_multiplier_figure.jl NEW_OUTPUT_DIR")
    run_calibration_figure(only(ARGS))
end
