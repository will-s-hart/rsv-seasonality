#!/usr/bin/env julia
# Draft M6 figure from the published training tables. No observations or fit
# directories are required. The printed precision is part of this input.
using Dates, Printf, SHA, TOML

const TRAINING_TABLES = """
locations = ["Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5"]
weeks = [207, 207, 208, 208]

# PR 408, optimisation diagnostics, width 4 and L2 0.1
[shared]
objective = 3152.362253
penalty = 22.009574
gradient = 6.25e-5

# PR 410, unpenalised training columns (the left member of each pair)
[by_location]
shared = [-972.04, -731.66, -516.13, -910.53]
mixed = [-960.41, -732.85, -499.60, -896.78]

# PR 551, empirical training profile of the mixed network from PR 410
[profile]
multiplier = [0.0, 0.5, 1.0, 1.5]
objective = [3281.560, 3150.482, 3100.784, 3149.825]
log_likelihood = [-3275.693, -3143.454, -3089.641, -3131.828]
gradient = [5.62e-8, 3.68e-7, 7.84e-5, 2.75e-7]
gain_one_over_zero = [51.01, 26.28, 35.17, 73.59]

# PR 544, Japan/US ratio at the fitted magnitude, minimum/median/maximum
[[support]]
days_per_country = 1
cells = 87
ratios = [0.36, 0.70, 2.19]
[[support]]
days_per_country = 10
cells = 59
ratios = [0.40, 0.71, 1.89]
"""

# The common readout cancels at each matched weather point, including the
# anchor. With opposite deviations the log ratio is linear in the multiplier.
# For non-negative multipliers this preserves order. Both cell counts are odd,
# so each median is itself an order statistic.
function scaled_ratio(ratio, multiplier)
    isfinite(ratio) && ratio > 0 && isfinite(multiplier) && multiplier >= 0 ||
        throw(ArgumentError("expected a positive ratio and a non-negative multiplier"))
    return exp(multiplier * log(ratio))
end

function country_profile(tables)
    shared, p = tables["shared"], tables["profile"]
    shared_ll = shared["penalty"] - shared["objective"]
    by_location = tables["by_location"]
    gains = by_location["mixed"] .- by_location["shared"]
    # Use the more precise joint entries for totals. Four rounded location
    # terms contribute at most 0.02 rounding error per column.
    full = only(findall(==(1), p["multiplier"]))
    null = only(findall(iszero, p["multiplier"]))
    ll = p["log_likelihood"]
    abs(sum(by_location["shared"]) - shared_ll) <= 0.02001 &&
        abs(sum(by_location["mixed"]) - ll[full]) <= 0.0205 &&
        abs(sum(p["gain_one_over_zero"]) - (ll[full] - ll[null])) <= 0.021 ||
        error("Location totals do not match the published training fits")
    rows = map(eachindex(ll)) do i
        m = p["multiplier"][i]
        ratios = map(tables["support"]) do support
            isodd(support["cells"]) || error("An even sample needs both central ratios")
            scaled_ratio.(support["ratios"], m)
        end
        (; multiplier=m, gain=ll[i] - shared_ll,
           penalised_gain=shared["objective"] - p["objective"][i], ratios)
    end
    return (; rows, shared_ll, gains, conditional=p["gain_one_over_zero"],
            fixed_gain=ll[full] - ll[null], free_gain=rows[full].gain)
end

signed_label(v) = replace(@sprintf("%+.2f", v), "-" => "−")

function write_country_figure(io, tables, profile)
    ink, muted, rule = "#182f45", "#425b6c", "#d5dfe4"
    blue, orange = "#126782", "#b74b1e"
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="770"
        viewBox="0 0 1120 770" font-family="Arial, sans-serif" role="img" aria-labelledby="title desc">
        <title id="title">Japan–US weather contrasts in the four-unit RSV model</title>
        <desc id="desc">The fitted mixed model gains $(@sprintf("%.2f", profile.fixed_gain)) log units over a shared readout on fixed features and $(@sprintf("%.2f", profile.free_gain)) over a separately trained shared network. The latter comparison favours sharing in Okinawa.</desc>
        <rect width="1120" height="770" fill="white"/>""")
    label(x, y, s; size=16, colour=ink, bold=false, anchor="start") =
        println(io, """<text x="$x" y="$y" font-size="$size" fill="$colour" font-weight="$(bold ? 700 : 400)"
            text-anchor="$anchor" stroke="white" stroke-width="2" paint-order="stroke">$s</text>""")
    line(x, y, u, v; colour=rule, width=1) =
        println(io, """<line x1="$x" y1="$y" x2="$u" y2="$v" stroke="$colour" stroke-width="$width"/>""")
    dot(x, y, c) = println(io, """<circle cx="$x" cy="$y" r="5.5" fill="$c"/>""")
    square(x, y, c) = println(io, """<rect x="$(x-5)" y="$(y-5)" width="10" height="10" fill="white" stroke="$c" stroke-width="2.5"/>""")
    label(38, 43, "Japan–US weather contrasts in the four-unit RSV model", size=28, bold=true)
    label(38, 72, "2013–2016   ·   830 complete training weeks   ·   Scale multiplies the fitted country deviation, with hidden features fixed", colour=muted, size=17)
    line(38, 92, 1082, 92)
    label(38, 125, "A    Gain over the separately fitted shared network", size=19, bold=true)
    label(596, 125, "B    Ratio of weather multipliers (Japan / US)", size=19, bold=true)
    dot(46, 156, blue)
    label(60, 161, "Log likelihood")
    square(218, 156, orange)
    label(232, 161, "Penalised log likelihood")
    for (i, support) in enumerate(tables["support"])
        x = i == 1 ? 609 : 794
        (i == 1 ? dot : square)(x, 156, i == 1 ? blue : orange)
        label(x + 14, 161, i == 1 ? "All $(support["cells"]) shared cells" :
            "$(support["cells"]) cells with ≥10 days per country")
    end
    label(38, 198, "Scale", size=15, colour=muted, bold=true)
    label(596, 198, "Scale", size=15, colour=muted, bold=true)
    xgain(v) = 447 + 2.07v
    xratio(r) = 890 + 91log2(r)
    for (x, ticks, reference) in ((xgain, -150:50:50, 0), (xratio, (0.25, 0.5, 1, 2, 4), 1))
        for t in ticks
            line(x(t), 209, x(t), 402, colour=t == reference ? muted : rule)
            label(x(t), 429, replace(string(t), "-" => "−"), size=15, colour=muted, anchor="middle")
        end
    end
    for (i, row) in enumerate(profile.rows)
        y = 227 + 52(i - 1)
        for x in (38, 596)
            label(x, y+6, string(row.multiplier, "×"), bold=row.multiplier == 1)
        end
        for (j, v) in enumerate((row.gain, row.penalised_gain))
            yy, c = y + (j == 1 ? -10 : 10), j == 1 ? blue : orange
            (j == 1 ? dot : square)(xgain(v), yy, c)
            side = v < -30 ? 1 : -1
            label(xgain(v) + 12side, yy+5, signed_label(v), colour=c,
                  anchor=side == 1 ? "start" : "end", size=15, bold=true)
            lo, mid, hi = xratio.(row.ratios[j])
            line(lo, yy, hi, yy, colour=c, width=2)
            for x in (lo, hi)
                line(x, yy-4, x, yy+4, colour=c, width=2)
            end
            (j == 1 ? dot : square)(mid, yy, c)
        end
    end
    label(340, 456, "Training gain (log units)", anchor="middle", bold=true)
    label(890, 456, "Median and range (log scale)", anchor="middle", bold=true)
    line(38, 478, 1082, 478)
    label(38, 513, "C    Training log-likelihood gain at the fitted country deviation (1×)", size=19, bold=true)
    dot(46, 542, blue)
    label(60, 547, "Shared network learns its own features")
    square(448, 542, orange)
    label(462, 547, "Shared network uses the mixed model’s features")
    xloc(v) = 259 + 9.65v
    for t in 0:10:80
        line(xloc(t), 567, xloc(t), 720, colour=t == 0 ? muted : rule)
        label(xloc(t), 746, t, size=15, anchor="middle", colour=muted)
    end
    for (i, name) in enumerate(tables["locations"])
        y = 585 + 39(i - 1)
        a, b = profile.gains[i], profile.conditional[i]
        label(38, y+6, name)
        line(xloc(a), y, xloc(b), y, width=3)
        dot(xloc(a), y, blue)
        square(xloc(b), y, orange)
        label(xloc(a)-12, y+5, signed_label(a), colour=blue, anchor="end", size=15, bold=true)
        label(xloc(b)+12, y+5, signed_label(b), colour=orange, size=15, bold=true)
    end
    println(io, "</svg>")
end

# For final typesetting, read the original tables from the three existing
# producers. This figure is specific to the published fits and four scales.
function saved_country_tables(shared_dir, profile_dir, map_dir; synthetic=false)
    pins = Dict{String,String}()
    function member(role, dir, name)
        bytes = read(joinpath(dir, name))
        pins["$role/$name"] = bytes2hex(sha256(bytes))
        return String(bytes)
    end
    rows(role, dir, name) = split.(readlines(IOBuffer(member(role, dir, name)))[2:end], ',')
    shared = TOML.parse(member("shared", shared_dir, "run.toml"))
    profile = TOML.parse(member("profile", profile_dir, "run.toml"))
    weather = TOML.parse(member("map", map_dir, "run.toml"))
    all(r -> r["synthetic"] === synthetic, (shared, profile, weather)) &&
        shared["variant"] == "shared_neural" && shared["hidden_units"] == 4 &&
        shared["l2_penalty"] == 0.1 && shared["lag_days"] == 0 &&
        shared["training_bounds"] == ["2013-01-01", "2016-12-31"] &&
        shared["weather_sha256"] == profile["weather_sha256"] == weather["weather_sha256"] &&
        profile["source_fit_parameters_sha256"] == weather["source_fit_parameters_sha256"] ||
        error("Expected the training fits and a map and profile of the same mixed network")
    t = TOML.parse(TRAINING_TABLES)
    selected = shared["selected_fit"]
    for (k, field) in (("objective", "objective"), ("penalty", "penalty"), ("gradient", "gradient_maximum"))
        t["shared"][k] = selected[field]
    end
    p = t["profile"]
    grid = rows("profile", profile_dir, "profile.csv")
    number(x) = parse(Float64, x)
    for (i, m) in enumerate(p["multiplier"])
        r = only(filter(row -> number(row[1]) == m, grid))
        p["objective"][i], p["log_likelihood"][i], p["gradient"][i] = number.(r[[2, 3, 5]])
    end
    saved = rows("shared", shared_dir, "locations.csv")
    profiled = rows("profile", profile_dir, "locations.csv")
    for (i, id) in enumerate(("JP-01", "JP-47", "hhs1", "hhs5"))
        weeks = string(t["weeks"][i])
        s = only(filter(r -> r[1] == id && r[2] == weeks, saved))
        at(m) = number(only(filter(r -> number(r[1]) == m && r[2] == id && r[3] == weeks, profiled))[4])
        t["by_location"]["shared"][i] = number(s[3])
        t["by_location"]["mixed"][i] = at(1)
        p["gain_one_over_zero"][i] = at(1) - at(0)
    end
    cells = rows("map", map_dir, "cells.csv")
    for s in t["support"]
        ratios = sort([exp(number(r[10])) for r in cells if parse(Int, r[7]) >= s["days_per_country"]])
        length(ratios) == s["cells"] || error("Expected the published cell counts")
        s["ratios"] = [first(ratios), ratios[cld(length(ratios), 2)], last(ratios)]
    end
    # The plot axes and comparison labels refer only to these publications.
    printed = TOML.parse(TRAINING_TABLES)
    agrees(x, y, tol) = all(abs.(x .- y) .<= tol)
    all(g -> 0 <= g <= 1e-4, [t["shared"]["gradient"]; p["gradient"]]) &&
        all(k -> agrees(t["shared"][k], printed["shared"][k], 5.1e-7), ("objective", "penalty")) &&
        all(k -> agrees(p[k], printed["profile"][k], 0.000501), ("objective", "log_likelihood")) &&
        all(k -> agrees(t["by_location"][k], printed["by_location"][k], 0.00501), ("shared", "mixed")) &&
        agrees(p["gain_one_over_zero"], printed["profile"]["gain_one_over_zero"], 0.00501) &&
        all(i -> agrees(t["support"][i]["ratios"], printed["support"][i]["ratios"], 0.00501), 1:2) ||
        error("Saved summaries differ from the published comparison or failed the gradient criterion")
    return t, pins
end

function country_profile_figure(output; saved=())
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    tables, pins = isempty(saved) ?
        (TOML.parse(TRAINING_TABLES), Dict("published_tables" => bytes2hex(sha256(TRAINING_TABLES)))) :
        saved_country_tables(saved...)
    profile = country_profile(tables)
    root = dirname(@__DIR__)
    archived = haskey(ENV, "RSV_SOURCE_COMMIT")
    commit = archived ? ENV["RSV_SOURCE_COMMIT"] : readchomp(`git -C $root rev-parse HEAD`)
    occursin(r"^[0-9a-f]{40}$", commit) || error("expected a full source commit")
    dirty = archived || !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`))
    digest(path) = bytes2hex(open(sha256, path))
    record = Dict{String,Any}(
        "commit" => commit, "tracked_changes" => dirty, "julia" => string(VERSION),
        "script_sha256" => digest(@__FILE__), "started_at_utc" => started,
        "project_sha256" => digest(joinpath(root, "Project.toml")),
        "training_only" => true, "synthetic" => false, "starts" => 0,
        "analysis" => "Training contrasts only, no new fit or random draws",
        "precision" => isempty(saved) ? "published" : "saved tables",
        "sources" => ["https://github.com/will-s-hart/rsv-seasonality/pull/$pr" for pr in (408, 410, 544, 551)],
        "input_sha256" => pins, "tables" => tables,
        "training_years" => [2013, 2014, 2015, 2016], "lag_days" => 0, "screen" => "baseline",
        "variants" => ["shared_neural", "country_mixed_neural"], "hidden_units" => 4,
        "l2_penalty" => 0.1, "deviation_l2_penalty" => 0.4,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "bin_widths_c_g_kg" => [2, 1], "cell_weighting" => "half per country, equal weight per cell",
    )
    manifest = joinpath(root, "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        dir = mkdir(joinpath(scratch, "figure"))
        open(io -> write_country_figure(io, tables, profile), joinpath(dir, "figure.svg"), "w")
        open(joinpath(dir, "contrasts.csv"), "w") do io
            println(io, "scale,log_likelihood_gain,penalised_gain,minimum_days_per_country,cells,minimum_ratio,median_ratio,maximum_ratio")
            for row in profile.rows, (s, ratios) in zip(tables["support"], row.ratios)
                @printf(io, "%.1f,%.2f,%.2f,%d,%d,%.2f,%.2f,%.2f\n", row.multiplier,
                        row.gain, row.penalised_gain, s["days_per_country"], s["cells"],
                        ratios[1], ratios[2], ratios[3])
            end
        end
        record["output_sha256"] = Dict(f => digest(joinpath(dir, f)) for f in ("figure.svg", "contrasts.csv"))
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(dir, "run.toml"), "w")
        mv(dir, destination)
    end
    return profile
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (1, 4) || error(
        "usage: pilot_country_profile_figure.jl [SHARED_DIR PROFILE_DIR MAP_DIR] NEW_OUTPUT_DIR")
    p = country_profile_figure(last(ARGS); saved=ARGS[1:end-1])
    @printf("Training gains over shared (fixed / learned features): %.2f / %.2f\n", p.fixed_gain, p.free_gain)
end
