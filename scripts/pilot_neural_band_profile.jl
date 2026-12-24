#!/usr/bin/env julia
# M6. Choose the contrasts using training weather alone, before reading the fitted map.
include("pilot_neural_cell_profile.jl")

const BAND_TARGETS = (0.0, -0.15, 0.15)
const BAND_EDGES = (10, 20)

function weather_bands(grid)
    eligible = findall(c -> c.support >= CELL_MIN_DAYS, grid.cells)
    index(i) = 1 + count(edge -> grid.cells[i].key[1] >= edge, BAND_EDGES)
    groups = [filter(i -> index(i) == k, eligible) for k in 1:3]
    any(isempty, groups) && throw(ArgumentError("need shared weather in each temperature band"))
    return (; cold=groups[1], mild=groups[2], warm=groups[3])
end

# A contrast is a signed linear combination of hidden activations. Reuse
# the two-cell profile's orthonormal coordinates for the free deviations.
struct BandContrast{Z,W}
    weather::Z
    coefficients::W
end

function band_contrast(grid, groups, band)
    band in (:cold, :warm) || throw(ArgumentError("choose cold or warm"))
    z = grid.ref.standardised
    coefficients = zeros(eltype(z), size(z, 2))
    for (indices, sign) in ((groups[band], 1), (groups.mild, -1))
        for i in indices
            cell = grid.cells[i]
            for sample in (cell.jp, cell.us)
                # Japan minus US is twice the deviation. The 2 cancels
                # the half-weight for each country's weather sample.
                coefficients[sample] .= sign / (length(indices) * length(sample))
            end
        end
    end
    keep = findall(!iszero, coefficients)
    return BandContrast(z[:, keep], coefficients[keep])
end

function cell_direction(hidden, contrast::BandContrast)
    z, w = contrast.weather, contrast.coefficients
    return map(eachrow(reshape(hidden, 4, 3))) do unit
        a, b, c = unit
        sum(i -> w[i] * tanh(a * z[1,i] + b * z[2,i] + c), eachindex(w))
    end
end

# Compute the two country components independently on the original paired map.
function band_estimates(grid, groups, weights)
    rows = mixed_weather_map(grid, weights)
    average(indices, field) = mean(i -> rows[i].contrast[field], indices)
    function change(indices)
        jp = average(indices, :japan) - average(groups.mild, :japan)
        us = average(indices, :us) - average(groups.mild, :us)
        return (; japan=jp, us, difference=jp-us)
    end
    return (; cold=change(groups.cold), warm=change(groups.warm))
end

function band_endpoint(panel, grid, groups, fit, band, target)
    maximum(abs, fit.weights) <= CLIMATE_GUARD || error("weights outside guard")
    estimates = band_estimates(grid, groups, fit.weights)
    if band != :saved
        isapprox(estimates[band].difference, target; atol=1e-8, rtol=0) ||
            error("paired weather map disagrees with constraint")
    end
    scores = fixed_hidden_scores(panel, fit)
    total = sum(r.log_likelihood for r in scores)
    penalty = fit_penalty(fit.weights, first(panel).features, 0.1, 0.4)
    isapprox(penalty - total, -fit.score; atol=1e-6, rtol=0) || error("native scores disagree")
    return (; band, target, estimates, scores, total, penalty, objective=-fit.score,
            gradient=fit.gradient_maximum, qualified=fit.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL)
end

# Use the same coordinates for the normal profile and the per-start replay.
# The fourth start consumes the next random perturbation on each signed step.
function band_initialisation(panel, initial, direction, seed)
    rng = Xoshiro(seed)
    fresh = training_starts(panel, 20, true, true; starts=4, seed)
    saved = cell_coordinates(initial, direction, false)
    shared = copy(saved)
    shared[17:19] .= 0
    anchors = [cell_coordinates(x, direction, false) for x in fresh]
    return (; rng, saved, shared, anchors)
end

function band_starts(setup, equality)
    (; rng, saved, shared, anchors) = setup
    base = isnothing(equality) ? saved : equality
    third = isnothing(equality) ? saved .+ 0.05 .* randn(rng, length(saved)) : equality
    return [saved, shared, third, base .+ 0.2 .* randn(rng, length(saved)), anchors...]
end

band_coordinate_digest(z) = bytes2hex(sha256(join(bitstring.(z))))

function fit_band_profiles(panel, grid, groups, initial, band; seed=SEED, iterations=1000, equality_only=false)
    rows, diagnostics = NamedTuple[], Dict{String,Any}[]
    direction = band_contrast(grid, groups, band)
    setup = band_initialisation(panel, initial, direction, seed)
    equality = nothing
    for target in (equality_only ? (0.0,) : BAND_TARGETS)
        decode = cell_decoder(direction, target, nothing, length(panel))
        loss(z) = cell_loss(panel, decode(z))
        # Neither signed fit uses the other sign's endpoint.
        starts = band_starts(setup, equality)
        initial_digests = band_coordinate_digest.(starts)
        fit, runs = fit_model(loss, decode, starts; iterations)
        target == 0 && (equality = fit.z)
        row = band_endpoint(panel, grid, groups, fit, band, target)
        push!(rows, row)
        objectives = sort([-s.score for s in runs])
        push!(diagnostics, Dict("band" => string(band), "target" => target,
            "selected_start" => argmax([s.score for s in runs]),
            "objective" => row.objective, "gradient_maximum" => row.gradient,
            "qualified" => row.qualified, "weights" => fit.weights, "coordinates" => fit.z,
            "iterations" => fit.iterations, "japan_nb2_shape" => fit.shape,
            "pcr_concentration" => fit.concentration, "training_log_likelihood" => row.total,
            "best_three_spread" => objectives[3] - first(objectives),
            "starts" => [Dict("start" => i, "initial_sha256" => initial_digests[i],
                              "objective" => -s.score, "gradient_maximum" => s.gradient_maximum,
                              "iterations" => s.iterations) for (i, s) in enumerate(runs)]))
        println((band, target, row.objective, row.total, row.gradient, row.estimates))
        flush(stdout)
    end
    return rows, diagnostics
end

function write_band_figure(io, groups, saved, rows, synthetic)
    kind = synthetic ? "SYNTHETIC CHECK" : "PILOT TRAINING FIT"
    jp, us = "#006d69", "#ac4518"
    constrained = first(rows).band
    all(r -> r.band == constrained, rows) || error("expected one constrained band")
    ordered = sort(rows; by=r -> r.target)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="730"
        viewBox="0 0 1080 730" font-family="DejaVu Sans, sans-serif" fill="#183146">
        <title>$kind · Japan and US neural weather responses relative to mild weather</title>
        <desc>Each row shows both country means relative to mild weather and the loss
        in penalised training log likelihood under a constraint on their difference.</desc>
        <rect width="1080" height="730" fill="white"/>""")
    function label(x, y, value; size=15, bold=false, anchor="start", colour="#183146")
        weight = bold ? 700 : 400
        println(io, """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor" fill="$colour">$value</text>""")
    end
    function marker(x, y, japan)
        if japan
            println(io, """<circle cx="$x" cy="$y" r="5.5" fill="$jp"/>""")
        else
            println(io, """<rect x="$(x-5)" y="$(y-5)" width="10" height="10" fill="$us"/>""")
        end
    end
    fmt(x) = string(round(x; digits=3))
    label(40, 35, "$kind   /   2013–2016", bold=true)
    label(40, 76, "How do the fitted responses change from mild weather?", size=26, bold=true)
    label(40, 110, "Mild reference   10 to below 20 °C   ·   $(length(groups.mild)) shared cells")
    marker(785, 104, true)
    label(800, 110, "Japan", bold=true, colour=jp)
    marker(900, 104, false)
    label(915, 110, "US", bold=true, colour=us)
    label(40, 155, "Fixed $(constrained) gap", bold=true)
    label(462, 155, "Change in log weather multiplier", bold=true, anchor="middle")
    label(838, 155, "Japan − US", bold=true, anchor="end")
    label(1030, 155, "Penalised loss", bold=true, anchor="end")
    shown = [saved; filter(r -> r.qualified, rows)]
    extent = maximum(abs(r.estimates[b][f]) for r in shown for b in (:cold, :warm) for f in (:japan, :us))
    limit = max(0.1, ceil(10extent) / 10)
    xpos(x) = 462 + 215x / limit
    for (band, title, y) in ((:cold, "Cold   ·   below 10 °C", 201), (:warm, "Warm   ·   20 °C and above", 430))
        println(io, """<rect x="32" y="$(y-23)" width="1010" height="33" rx="4" fill="#e9f0f3"/>""")
        status = band == constrained ? "constrained in refits" : "free in refits"
        label(42, y, "$title   ·   $(length(groups[band])) shared cells   ·   $status", bold=true)
        for v in range(-limit, limit; length=5)
            x = xpos(v)
            colour = iszero(v) ? "#7e919c" : "#dfe7eb"
            println(io, """<path d="M $x $(y+20) v 141" stroke="$colour"/>""")
            label(x, y+182, fmt(v), anchor="middle", size=13)
        end
        for (i, r) in enumerate([saved; ordered])
            cy = y + 36i
            label(42, cy+5, i == 1 ? "Saved" : fmt(r.target), bold=i==1)
            if r.qualified
                e = r.estimates[band]
                marker(xpos(e.japan), cy-5, true)
                marker(xpos(e.us), cy+6, false)
                label(838, cy+5, fmt(e.difference), anchor="end")
                label(1030, cy+5, fmt(r.objective - saved.objective), anchor="end")
            else
                label(1030, cy+5, "Gradient check failed", anchor="end")
            end
        end
    end
    label(40, 660, "Each cell has at least ten location-days per country. Both curves use the same observed weather pairs.")
    label(40, 687, "Both panels show the same fits. Negative loss indicates a better penalised objective than the saved fit.")
    println(io, "</svg>")
end

function write_band_tables(dir, grid, groups, rows)
    open(joinpath(dir, "support.csv"), "w") do io
        csv(io, "band", "temperature_lower_c", "humidity_lower_g_kg", IDS...)
        for (band, indices) in pairs(groups), i in indices
            c = grid.cells[i]
            csv(io, band, c.key..., c.counts...)
        end
    end
    open(joinpath(dir, "profile.csv"), "w") do io
        csv(io, "constraint", "target", "cold_japan", "cold_us", "cold_difference",
            "warm_japan", "warm_us", "warm_difference", "log_likelihood", "penalty", "objective",
            "max_abs_gradient", "qualified", ("log_likelihood_$(r.id)" for r in first(rows).scores)...)
        for row in rows
            csv(io, row.band, row.target, row.estimates.cold..., row.estimates.warm...,
                row.total, row.penalty, row.objective, row.gradient, row.qualified,
                (r.log_likelihood for r in row.scores)...)
        end
    end
end

function run_band_profile(output, band, panel, grid, parameters, source, locations_text, provenance;
                          truth=nothing, equality_only=false)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    source["l2_penalty"] == 0.1 && source["deviation_l2_penalty"] == 0.4 &&
        HISTORY_MAX == 0.02 || throw(ArgumentError("expected M2 penalties and history cap"))
    source["synthetic"] == !isnothing(truth) || throw(ArgumentError("label synthetic inputs"))
    started = now(UTC)
    groups = weather_bands(grid)
    initial = cell_seed(parameters, [row.id for row in panel])
    decode = training_decoder(20, length(panel), true, true)
    match = check_fixed_hidden_seed(panel, source["selected_fit"], plain_csv(locations_text),
                                    initial, z -> cell_loss(panel, decode(z)), decode)
    fit = (; decode(initial)..., score=-match.objective, gradient_maximum=match.gradient)
    baseline = band_endpoint(panel, grid, groups, fit, :saved, "")
    println("Saved ", baseline.estimates)
    rows, diagnostics = fit_band_profiles(panel, grid, groups, initial, band; equality_only)
    record = Dict{String,Any}(
        "commit" => haskey(ENV, "RSV_SOURCE_COMMIT") ? ENV["RSV_SOURCE_COMMIT"] :
                    readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !ispath(joinpath(ROOT, ".git")) ||
                             !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => started, "synthetic" => source["synthetic"], "training_only" => true,
        "source_fit" => source, "locations" => [r.id for r in panel], provenance...,
        "source_fit_locations_sha256" => bytes2hex(sha256(locations_text)),
        "saved_seed_sha256" => band_coordinate_digest(initial),
        "saved_seed_match" => Dict(string(k) => v for (k, v) in pairs(match)),
        "weeks" => [length(r.weeks) for r in panel], "cell_widths_c_g_kg" => [2, 1],
        "minimum_days_per_country" => CELL_MIN_DAYS, "temperature_edges_c" => collect(BAND_EDGES),
        "weighting" => "equal cells within band, equal countries within cell, equal days within country",
        "band" => string(band), "targets" => [r.target for r in rows], "starts" => 8, "maximum_iterations" => 1000,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "gradient_tolerance" => FIXED_HIDDEN_GRADIENT_TOL, "weight_guard" => CLIMATE_GUARD,
        "seed" => SEED, "threads" => Threads.nthreads(), "fits" => diagnostics)
    if !isnothing(truth)
        generated = band_estimates(grid, groups, truth)
        record["generating_contrasts"] = Dict(string(k) => Dict(string(f) => x for (f,x) in pairs(v))
                                               for (k,v) in pairs(generated))
        println("Generating ", generated)
    end
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do dir
        output_dir = mkdir(joinpath(dir, "profile"))
        write_band_tables(output_dir, grid, groups, [baseline; rows])
        open(joinpath(output_dir, "figure.svg"), "w") do io
            write_band_figure(io, groups, baseline, rows, source["synthetic"])
        end
        record["output_sha256"] = Dict(name => digest(joinpath(output_dir, name))
                                        for name in ("profile.csv", "support.csv", "figure.svg"))
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(output_dir, "run.toml"), "w")
        mv(output_dir, destination)
    end
    return baseline, rows
end

function run_neural_band_profile(fit_directory, training_csv, demography, weather_path, band, output)
    data = mixed_profile_inputs(fit_directory, training_csv, demography, weather_path)
    data.source["synthetic"] === false || throw(ArgumentError("expected the pilot fit"))
    provenance = Dict(data.inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
                      "source_fit_run_sha256" => bytes2hex(sha256(data.fit_text)),
                      "source_fit_parameters_sha256" => bytes2hex(sha256(data.parameters_text)))
    return run_band_profile(output, Symbol(band), data.panel, mixed_weather_cells(data.weather), data.parameters,
                            data.source, data.locations_text, provenance)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) == 6 || throw(ArgumentError(
        "usage: pilot_neural_band_profile.jl FIT_DIRECTORY TRAINING_CSV DEMOGRAPHY REGIONAL_WEATHER_CSV cold|warm NEW_OUTPUT"))
    run_neural_band_profile(ARGS...)
end
