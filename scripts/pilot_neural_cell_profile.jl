#!/usr/bin/env julia
# M6. Profile a difference of paired log ratios on the original map's weather.
include("pilot_fixed_hidden_country_profile.jl")
include("pilot_mixed_weather_cells.jl")
include("pilot_neural_cell_svg.jl")

const CELL_SCALES = (0.5, 0.0, -0.5)
const CELL_MIN_DAYS = 10
const CELL_MIN_LOCATION_DAYS = 10
const CELL_MIN_SEPARATION = (4, 2)

function common_support_cells(grid)
    eligible = findall(c -> minimum(c.counts) >= CELL_MIN_LOCATION_DAYS, grid.cells)
    length(eligible) >= 2 || throw(ArgumentError("need two cells with ten days at each location"))
    rank(i) = (-minimum(grid.cells[i].counts), -sum(grid.cells[i].counts), grid.cells[i].key)
    first = argmin(rank, eligible)
    t, q = grid.cells[first].key
    separated = filter(eligible) do i
        ti, qi = grid.cells[i].key
        abs(ti - t) >= CELL_MIN_SEPARATION[1] && abs(qi - q) >= CELL_MIN_SEPARATION[2]
    end
    isempty(separated) && throw(ArgumentError("no eligible cell at least 4 °C and 2 g/kg from the best-supported cell"))
    second = argmin(rank, separated)
    return t < grid.cells[second].key[1] ? (first, second) : (second, first)
end

function cell_pair(grid, weights; common_support=false)
    weather_pair = common_support ? common_support_cells(grid) : nothing
    rows = mixed_weather_map(grid, weights)
    eligible = findall(r -> r.support >= CELL_MIN_DAYS, rows)
    length(eligible) >= 2 || throw(ArgumentError("need two cells with ten days per country"))
    contrast(i) = rows[i].contrast.paired
    lo, hi = common_support ? weather_pair : (argmin(contrast, eligible), argmax(contrast, eligible))
    span = contrast(hi) - contrast(lo)
    common_support || span > 1e-10 || throw(ArgumentError("no distinct fitted cell contrasts"))
    # Each paired log ratio is twice the deviation dotted with the balanced
    # hidden mean. The 2 cancels the half-weight for each country.
    z = grid.ref.standardised
    samples(i) = (z[:, grid.cells[i].jp], z[:, grid.cells[i].us])
    return (; lo, hi, span, eligible, low=samples(lo), high=samples(hi))
end

function cell_direction(hidden, pair)
    units = reshape(hidden, 4, 3)
    return map(eachrow(units)) do unit
        a, b, c = unit
        average(x) = sum(p -> tanh(a * p[1] + b * p[2] + c), eachcol(x)) / size(x, 2)
        sum(average, pair.high) - sum(average, pair.low)
    end
end

# For a unit four-vector q, the three columns below together with q form
# an orthonormal basis (quaternion multiplication). This avoids a pivot
# switch or a redundant parameter as the hidden layer changes.
function cell_frame(direction)
    a, b, c, d = direction ./ norm(direction)
    return [-b -c -d
             a -d  c
             d  a -b
            -c  b  a]
end

function cell_coordinates(full, pair, fixed)
    g = cell_direction(full[1:12], pair)
    norm(g) > 1e-10 || throw(ArgumentError("cell means coincide on this basis"))
    free = cell_frame(g)' * full[17:20]
    return vcat(full[(fixed ? 13 : 1):16], free, full[21:end])
end

function cell_decoder(pair, target, fixed_hidden, nlocations)
    decode = training_decoder(20, nlocations, true, true)
    fixed = !isnothing(fixed_hidden)
    fixed_g = fixed ? cell_direction(fixed_hidden, pair) : nothing
    return function(z)
        hidden = fixed ? fixed_hidden : z[1:12]
        g = fixed ? fixed_g : cell_direction(hidden, pair)
        k = fixed ? 4 : 16
        # A saturated trial cannot realise a non-zero contrast. Send it
        # outside the existing climate guard, including at target zero,
        # where this parametrisation would lose rank.
        deviation = if sum(abs2, g) <= 1e-20
            fill(2CLIMATE_GUARD * one(first(z)), 4)
        else
            g .* (target / sum(abs2, g)) + cell_frame(g) * z[k+1:k+3]
        end
        return decode(vcat(hidden, z[k-3:k], deviation, z[k+4:end]))
    end
end

function cell_diagnostics(grid, pair, weights, target)
    rows = mixed_weather_map(grid, weights)
    paired(i) = rows[i].contrast.paired
    observed = paired(pair.hi) - paired(pair.lo)
    isapprox(observed, target; atol=1e-8, rtol=0) || error("paired map did not reproduce the constraint")
    low, high = extrema(paired, pair.eligible)
    return (; observed, range=high-low)
end

function cell_seed(parameters, ids)
    weights = parameters["weights"]
    nuisance = fixed_hidden_saved_seed(parameters, ids)[5:end]
    return vcat(weights, nuisance)
end

function cell_loss(panel, fit)
    return training_objective(panel, fit, true; l2_penalty=0.1, deviation_l2_penalty=0.4)
end

function fit_cell_profiles(panel, grid, initial; starts=8, iterations=1000, seed=SEED,
                           common_support=false)
    starts >= 3 && iterations > 0 || throw(ArgumentError("need three starts and positive iterations"))
    weights = initial[1:20]
    pair = cell_pair(grid, weights; common_support)
    conditional = common_support ? nothing : fixed_hidden_country_panel(panel, weights)
    scales = common_support ? (0.0,) : CELL_SCALES
    bases = common_support ? (false,) : (true, false)
    rng = Xoshiro(seed)
    results = NamedTuple[]
    prior = Dict(true => initial, false => initial)
    for scale in scales, fixed in bases
        target = iszero(scale) ? 0.0 : scale * pair.span
        model = fixed ? conditional : panel
        decode = cell_decoder(pair, target, fixed ? weights[1:12] : nothing, length(panel))
        # Include the entire saved readout scaled as in #551. The flexible
        # search also starts at the same target's conditional optimum.
        ray = vcat(initial[1:16], scale .* initial[17:20], initial[21:end])
        anchors = [ray, prior[fixed], fixed ? initial : prior[true]]
        values = unique([cell_coordinates(anchor, pair, fixed) for anchor in anchors])
        n = length(values)
        for i in 1:(starts-n)
            jitter = i <= (starts-n) ÷ 2 ? 0.05 : 0.2
            push!(values, values[mod1(i, n)] .+ jitter .* randn(rng, length(first(values))))
        end
        loss(z) = cell_loss(model, decode(z))
        fit, runs = fit_model(loss, decode, values; iterations)
        maximum(abs, fit.weights) <= CLIMATE_GUARD || error("invalid selected weights")
        scores = fixed_hidden_scores(panel, fit)
        total = sum(r.log_likelihood for r in scores)
        penalty = fit_penalty(fit.weights, first(panel).features, 0.1, 0.4)
        isapprox(-fit.score, penalty-total; atol=1e-6, rtol=0) || error("native scores disagree")
        diagnostics = cell_diagnostics(grid, pair, fit.weights, target)
        spread = sort([-r.score for r in runs])[3] - minimum(-r.score for r in runs)
        label = fixed ? "fixed" : "free"
        prior[fixed] = vcat(fit.weights, fit.z[end-4length(panel)-1:end])
        push!(results, (; label, scale, target, fit, runs, scores, total, penalty, diagnostics, spread))
        println((label, scale, total, -fit.score, fit.gradient_maximum, diagnostics))
        flush(stdout)
    end
    return pair, results
end

function write_cell_profile(output, panel, grid, initial, pair, results, record)
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do temp
        dir = mkdir(joinpath(temp, "profile"))
        record["eligible_cells"] = length(pair.eligible)
        record["saved_span"] = pair.span
        for (key, i) in (("low", pair.lo), ("high", pair.hi))
            cell = grid.cells[i]
            record[key] = Dict("temperature_lower_c" => cell.key[1],
                               "humidity_lower_g_kg" => cell.key[2],
                               "counts_in_location_order" => collect(cell.counts))
        end
        record["fits"] = [Dict(
            "basis" => r.label, "scale" => r.scale, "target" => r.target,
            "weights" => r.fit.weights, "selected_coordinates" => r.fit.z,
            "reselected_span" => r.diagnostics.range, "training_log_likelihood" => r.total,
            "objective" => -r.fit.score, "gradient_maximum" => r.fit.gradient_maximum,
            "best_three_start_objective_spread" => r.spread, "iterations" => r.fit.iterations,
            "japan_nb2_shape" => r.fit.shape, "pcr_concentration" => r.fit.concentration,
            "starts" => [Dict("objective" => -s.score, "gradient_maximum" => s.gradient_maximum,
                              "iterations" => s.iterations) for s in r.runs]) for r in results]
        reference = training_decoder(20, length(panel), true, true)(initial)
        saved = record["source_fit"]["selected_fit"]
        baseline = (; label="saved", scale=1, target=pair.span,
                    diagnostics=cell_diagnostics(grid, pair, reference.weights, pair.span),
                    total=saved["log_likelihood"], penalty=saved["penalty"],
                    fit=(; score=-saved["objective"], gradient_maximum=saved["gradient_maximum"]),
                    scores=fixed_hidden_scores(panel, reference))
        if haskey(record, "pair_selection")
            record["saved_reselected_span"] = baseline.diagnostics.range
            for (fit_record, result) in zip(record["fits"], results)
                fit_record["penalty"] = result.penalty
                for (start_record, run) in zip(fit_record["starts"], result.runs)
                    maximum(abs, run.weights) <= CLIMATE_GUARD || continue
                    penalty = fit_penalty(run.weights, first(panel).features, 0.1, 0.4)
                    start_record["penalty"] = penalty
                    start_record["training_log_likelihood"] = run.score + penalty
                end
            end
        end
        open(joinpath(dir, "profile.csv"), "w") do io
            csv(io, "basis", "scale", "target", "paired_difference", "reselected_span",
                "training_log_likelihood", "penalty", "objective", "max_abs_gradient", "qualified",
                ("log_likelihood_$(row.id)" for row in panel)...)
            for r in (baseline, results...)
                csv(io, r.label, r.scale, r.target, r.diagnostics.observed, r.diagnostics.range,
                    r.total, r.penalty, -r.fit.score, r.fit.gradient_maximum,
                    r.fit.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL,
                    (score.log_likelihood for score in r.scores)...)
            end
        end
        open(io -> write_cell_profile_svg(io, record), joinpath(dir, "profile.svg"), "w")
        record["figure_sha256"] = digest(joinpath(dir, "profile.svg"))
        record["profile_sha256"] = digest(joinpath(dir, "profile.csv"))
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(dir, "run.toml"), "w")
        mv(dir, destination)
    end
end

function run_cell_profile(output, panel, grid, parameters, source, locations_text, provenance;
                          starts=8, iterations=1000, seed=SEED, common_support=false)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    source["l2_penalty"] == 0.1 && source["deviation_l2_penalty"] == 0.4 &&
        HISTORY_MAX == 0.02 || throw(ArgumentError("expected the M2 penalties and history cap"))
    started = now(UTC)
    initial = cell_seed(parameters, [row.id for row in panel])
    decode = training_decoder(20, length(panel), true, true)
    match = check_fixed_hidden_seed(panel, source["selected_fit"], plain_csv(locations_text),
                                   initial, z -> cell_loss(panel, decode(z)), decode)
    pair, results = fit_cell_profiles(panel, grid, initial; starts, iterations, seed, common_support)
    record = Dict{String,Any}(
        "commit" => haskey(ENV, "RSV_SOURCE_COMMIT") ? ENV["RSV_SOURCE_COMMIT"] :
                    readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !ispath(joinpath(ROOT, ".git")) ||
                             !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "synthetic" => source["synthetic"], "training_only" => true, "started_at_utc" => started,
        "source_fit" => source, "locations" => [row.id for row in panel], provenance...,
        "source_fit_locations_sha256" => bytes2hex(sha256(locations_text)),
        "saved_seed_match" => Dict(string(k) => v for (k, v) in pairs(match)),
        "minimum_days_per_country" => CELL_MIN_DAYS, "cell_widths_c_g_kg" => [2, 1],
        "scales" => unique(r.scale for r in results), "starts" => starts, "maximum_iterations" => iterations,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "gradient_tolerance" => FIXED_HIDDEN_GRADIENT_TOL, "weight_guard" => CLIMATE_GUARD,
        "seed" => seed, "threads" => Threads.nthreads())
    if common_support
        record["pair_selection"] = "2013–2016 weather only, ordered by temperature"
        record["minimum_days_per_location"] = CELL_MIN_LOCATION_DAYS
        record["minimum_cell_separation_c_g_kg"] = collect(CELL_MIN_SEPARATION)
        record["cell_ranking"] = "descending minimum location count, descending total count, ascending cell key"
    end
    write_cell_profile(output, panel, grid, initial, pair, results, record)
    return pair, results
end

function run_neural_cell_profile(fit_directory, training_csv, demography, weather_path, output;
                                 common_support=false)
    data = mixed_profile_inputs(fit_directory, training_csv, demography, weather_path)
    provenance = Dict(data.inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
                      "source_fit_run_sha256" => bytes2hex(sha256(data.fit_text)),
                      "source_fit_parameters_sha256" => bytes2hex(sha256(data.parameters_text)))
    return run_cell_profile(output, data.panel, mixed_weather_cells(data.weather), data.parameters,
                            data.source, data.locations_text, provenance; common_support)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    common_support = !isempty(ARGS) && ARGS[1] == "--common-support"
    paths = common_support ? ARGS[2:end] : ARGS
    length(paths) == 5 || throw(ArgumentError(
        "usage: pilot_neural_cell_profile.jl [--common-support] FIT_DIRECTORY TRAINING_CSV DEMOGRAPHY REGIONAL_WEATHER_CSV NEW_OUTPUT"))
    run_neural_cell_profile(paths...; common_support)
end
