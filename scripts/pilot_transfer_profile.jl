#!/usr/bin/env julia
# Profile a contrast of a transported response on target weather, without
# target reports. The only data entering the likelihood are source weeks.
include("synthetic_linear_promotion.jl")

const PROFILE_WEATHER_SEED = 202612182
const PROFILE_GRID = (-0.10, 0.0, 0.10)

function temperature_groups(weather)
    n = size(weather, 2)
    n == length(Geo.REFERENCE) || throw(ArgumentError("need all target training dates"))
    order = sortperm(weather[1, :])
    k = n ÷ 10
    start = (n - k) ÷ 2
    return (; warm=order[end-k+1:end], mild=order[start+1:start+k])
end

# Distance in the same two standardised coordinates used by the fit.
function nearest_distance(x, y, reference, skip=0)
    d2 = Inf
    for j in axes(reference, 2)
        if skip == 0 || year(Geo.REFERENCE[mod1(j, length(Geo.REFERENCE))]) != skip
            d2 = min(d2, abs2(reference[1, j] - x) + abs2(reference[2, j] - y))
        end
    end
    return sqrt(d2)
end

function support_cutoff(reference)
    distances = [nearest_distance(reference[1, j], reference[2, j], reference,
                 year(Geo.REFERENCE[mod1(j, length(Geo.REFERENCE))])) for j in axes(reference, 2)]
    return quantile(distances, 0.95)
end

function target_contrast(weather, reference, cutoff)
    groups = temperature_groups(weather)
    warm, mild = weather[:, groups.warm], weather[:, groups.mild]
    outside(points) = count(p -> nearest_distance(p[1], p[2], reference) > cutoff, eachcol(points))
    return (; warm, mild, warm_outside=outside(warm), mild_outside=outside(mild))
end

# The reference centre cancels in the difference. At each optimiser step,
# project the readout onto the plane that gives the requested difference.
# This leaves the hidden weights, biases, and orthogonal readout free.
function contrast_axis(weights, contrast)
    if length(weights) == 2
        return vec(mean(contrast.warm; dims=2) - mean(contrast.mild; dims=2))
    end
    w = reshape(weights, :, 4)
    hidden(i, points) = mean(tanh(w[i, 1] * points[1, j] + w[i, 2] * points[2, j] + w[i, 3])
                             for j in axes(points, 2))
    return [hidden(i, contrast.warm) - hidden(i, contrast.mild) for i in axes(w, 1)]
end

function response_difference(weights, contrast)
    axis = contrast_axis(weights, contrast)
    return dot(axis, weights[end-length(axis)+1:end])
end

function constrain_response(weights, contrast, value)
    axis = contrast_axis(weights, contrast)
    norm2 = sum(abs2, axis)
    # A line search can saturate every tanh. Reject that trial before
    # division. The same high cost is used outside the fit's weight guard.
    norm2 > 1e-24 || return nothing
    n = length(weights) - length(axis)
    out = weights[n+1:end]
    return vcat(weights[1:n], out .+ ((value - dot(axis, out)) / norm2) .* axis)
end

# Exactly two retained locations in one country, with one dispersion.
function profile_decode(z, japan, contrast, value)
    n = length(z) - 9
    weights = constrain_response(z[1:n], contrast, value)
    isnothing(weights) && return nothing
    locals = [decode_local(view(z, n+4i-3:n+4i)) for i in 1:2]
    bounds = japan ? JAPAN_SHAPE_BOUNDS : KAPPA_BOUNDS
    dispersion = exp(bounded(z[end], log.(bounds)...))
    return (; weights, locals, shape=japan ? dispersion : nothing,
            concentration=japan ? nothing : dispersion)
end

function constrained_fit(training, contrast, value, initial, penalty)
    japan = Geo.is_japan(first(training).id)
    decode(z) = profile_decode(z, japan, contrast, value)
    function f(z)
        fit = decode(z)
        isnothing(fit) && return 1e12 + sum(abs2, z)
        return training_objective(training, fit, japan; l2_penalty=penalty)
    end
    return fit_model(f, decode, initial; iterations=NULL_REFIT_ITERATIONS)
end

function source_inputs(panel, target)
    retained = Geo.retained_locations(target)
    source = filter(row -> row.id in retained, panel)
    length(source) == 2 || throw(ArgumentError("expected one source country"))
    # The fixture is supplied on the all-location scale. Re-standardising
    # cancels that affine transformation before any fit or penalty.
    reference = reduce(hcat, [r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)] for r in source])
    centre = mean(reference; dims=2)
    scale = std(reference; dims=2, corrected=false)
    standardise(x) = (x .- centre) ./ scale
    rows = map(source) do row
        z = standardise(row.standardised_weather)
        (; row..., standardised_weather=z, features=z)
    end
    targets = Dict(r.id => standardise(r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)])
                   for r in panel if !(r.id in retained))
    return (; rows, reference=standardise(reference), targets, centre, scale)
end

function synthetic_inputs(target, draw)
    fixture = linear_fixture(PROFILE_WEATHER_SEED)
    panel = linear_draw(fixture, draw)
    data = source_inputs(panel, target)
    metadata = Dict("synthetic" => true, "weather_seed" => PROFILE_WEATHER_SEED,
        "observation_seed" => DRAW_SEED + draw - 1, "teacher_weights" => LINEAR_TRUTH,
        "teacher_shape" => 15, "teacher_concentration" => 350, "sites" => collect(SYNTHETIC_SITES),
        "fixture_sha256" => digest(joinpath(@__DIR__, "synthetic_linear_promotion.jl")),
        "generator_sha256" => digest(joinpath(@__DIR__, "synthetic_two_country.jl")),
        "reference_units" => "standardised illustrative four-location weather")
    return (; data..., truth=LINEAR_TRUTH .* vec(data.scale), metadata)
end

function retained_inputs(target, demography, training, tuning, regional)
    locations = Geo.retained_locations(target)
    inputs = fit_observations(RetainedObservationFiles(demography, training, tuning),
                              "baseline", locations; tuning=true)
    weather = Geo.read_weather(regional)
    rows, ref = build_pilot_panel(inputs, weather, 0, locations; tuning=true)
    targets = Dict(id => (Geo.weather_matrix(weather[id], Geo.REFERENCE) .- ref.centre) ./ ref.scale
                   for id in setdiff(IDS, locations))
    metadata = Dict{String,Any}("synthetic" => false, "regional_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in rows),
        "reference_units" => "degrees Celsius and g/kg", inputs.digests...)
    return (; rows, reference=ref.standardised, targets, ref.centre, ref.scale, truth=nothing, metadata)
end

function profile_result(full, fit, runs, variant, penalty, contrast, fixed)
    scores = recovery_scores(full, fit, variant)
    likelihood = sum(row.training_log_likelihood for row in scores)
    cost = penalty * sum(abs2, fit.weights)
    abs(likelihood - cost - fit.score) < 1e-6 || error("training objective replay failed")
    difference = response_difference(fit.weights, contrast)
    fixed === nothing || abs(difference - fixed) < 1e-9 || error("contrast missed")
    objectives = sort([-r.score for r in runs])
    spread = objectives[3] - objectives[1]
    return (; difference, likelihood, cost, objective=-fit.score, gradient=fit.gradient_maximum,
            passed=fit.gradient_maximum <= NULL_REFIT_GRADIENT, spread,
            tune1=scores[1].tuning_log_score, tune2=scores[2].tuning_log_score)
end

function record_fit(variant, id, fixed, fit, runs)
    return Dict("variant" => variant, "target_location" => id, "contrast" => something(fixed, "free"),
        "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
        "converged" => fit.gradient_maximum <= NULL_REFIT_GRADIENT, "weights" => fit.weights,
        "locals" => fit.locals, "dispersion" => something(fit.shape, fit.concentration),
        "starts" => [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum) for r in runs])
end

function profile_variant(io, diagnostics, data, contrasts, variant)
    neural = variant == "shared_neural"
    penalty = neural ? 0.1 : 0.0
    design(rows) = training_fit_panel(rows, variant; hidden_units=neural ? 4 : nothing, reference=data.reference)
    full = design(data.rows)
    training = design(recovery_training_row.(data.rows))
    free, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS, l2_penalty=penalty)
    push!(diagnostics, record_fit(variant, "both", nothing, free, runs))
    # One projected start for each seeded source fit. Keep the selected polish.
    initial = [copy(r.z) for r in runs]
    initial[argmax([r.score for r in runs])] = copy(free.z)
    for id in sort(collect(keys(contrasts)))
        contrast = contrasts[id]
        truth = isnothing(data.truth) ? "" : response_difference(data.truth, contrast)
        seeds = copy(initial)
        for fixed in (nothing, PROFILE_GRID...)
            fit, starts = isnothing(fixed) ? (free, runs) :
                          constrained_fit(training, contrast, fixed, seeds, penalty)
            # Include the previous constrained optimum for continuation.
            # Replace the least successful free start to keep eight starts.
            if !isnothing(fixed)
                continued = copy(fit.z)
                continued[1:length(fit.weights)] .= fit.weights
                seeds[argmin([r.score for r in runs])] = continued
            end
            isnothing(fixed) || push!(diagnostics, record_fit(variant, id, fixed, fit, starts))
            result = profile_result(full, fit, starts, variant, penalty, contrast, fixed)
            csv(io, variant, id, something(fixed, "free"), truth, contrast.warm_outside,
                contrast.mild_outside, values(result)..., free.score - fit.score)
            flush(io)
            println(variant, " ", id, " ", something(fixed, "free"), " loss ", free.score - fit.score,
                    " gradient ", result.gradient)
            flush(stdout)
        end
    end
end

function run_transfer_profile(output, target, data)
    ispath(output) && throw(ArgumentError("choose a fresh output directory"))
    target in ("japan", "us") || throw(ArgumentError("target must be japan or us"))
    Tuple(r.id for r in data.rows) == Geo.retained_locations(target) || error("wrong source locations")
    started = now(UTC)
    archived = !ispath(joinpath(ROOT, ".git"))
    commit = archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit()
    cutoff = support_cutoff(data.reference)
    contrasts = Dict(id => target_contrast(w, data.reference, cutoff) for (id, w) in data.targets)
    diagnostics = Dict[]
    mkpath(output)
    path = joinpath(output, "profiles.csv")
    open(path, "w") do io
        csv(io, "variant", "target", "constraint", "truth", "warm_outside", "mild_outside",
            "contrast", "training_loglikelihood", "penalty", "objective", "gradient", "passed",
            "best_three_spread", "source_1_tuning", "source_2_tuning", "loss")
        for variant in ("linear", "shared_neural")
            profile_variant(io, diagnostics, data, contrasts, variant)
        end
    end
    record = Dict{String,Any}("commit" => commit, "tracked_changes" => archived || Illustration.git_dirty(),
        "julia" => string(VERSION), "threads" => Threads.nthreads(), "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_locations" => [r.id for r in data.rows], "target" => target,
        "training_weeks" => [length(recovery_training_row(r).weeks) for r in data.rows],
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "hidden_units" => 4,
        "neural_l2" => 0.1, "grid" => collect(PROFILE_GRID), "days_per_group" => length(Geo.REFERENCE) ÷ 10,
        "weather_mean" => vec(data.centre), "weather_sd" => vec(data.scale), "distance_p95" => cutoff,
        "optimizer_seed" => SEED, "starts" => NULL_REFIT_STARTS, "maximum_iterations" => NULL_REFIT_ITERATIONS,
        "gradient_tolerance" => NULL_REFIT_GRADIENT, "fit_diagnostics" => diagnostics,
        "profiles_sha256" => digest(path), "started_at_utc" => started, "finished_at_utc" => now(UTC))
    merge!(record, data.metadata)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (3, 6) || error("usage: pilot_transfer_profile.jl OUTPUT japan|us {DRAW | DEMOGRAPHY TRAINING TUNING WEATHER}")
    output, target = ARGS[1:2]
    target in ("japan", "us") || error("expected target japan or us")
    BLAS.set_num_threads(1)
    if length(ARGS) == 3
        draw = parse(Int, ARGS[3])
        draw > 0 || error("draw must be positive")
        data = synthetic_inputs(target, draw)
    else
        data = retained_inputs(target, ARGS[3:end]...)
    end
    run_transfer_profile(output, target, data)
end
