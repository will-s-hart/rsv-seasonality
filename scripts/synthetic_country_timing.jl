#!/usr/bin/env julia
# A shared response, with an extra week of reporting delay in Japan only.
include("pilot_lag_timing.jl")

const COUNTRY_TIMINGS = ("baseline", "japan_report", "japan_weather")
const COUNTRY_MODELS = ("shared_neural", "country_mixed_neural", "local_neural")

function timing_group(model, group)
    model in COUNTRY_MODELS || throw(ArgumentError("expected a neural model"))
    if model == "local_neural"
        group == "jp" && return IDS[1:2]
        group == "us" && return IDS[3:4]
    elseif group == "all"
        return IDS
    end
    throw(ArgumentError("use jp or us for local fits and all for pooled fits"))
end

country_directory(root, draw, model, timing, group) =
    joinpath(root, join((model, timing, group, draw), '-'))

function country_fit(root, draw, model, timing, group)
    ids = timing_group(model, group)
    timing in COUNTRY_TIMINGS || throw(ArgumentError("unknown country timing"))
    group == "us" && timing != "baseline" && error("the separate US fit is common to all timings")
    dest = country_directory(root, draw, model, timing, group)
    run_timing(dest, model, ["japan_report", string(draw)]; timings=(timing,), groups=(ids,))
end

# Each location contributes all its own training days within radius of
# at least one day in every location. Retain repeated weather points.
function common_weather(blocks, radius)
    radius > 0 || throw(ArgumentError("radius must be positive"))
    nearby(x, b) = any(j -> (x[1] - b[1,j])^2 + (x[2] - b[2,j])^2 <= radius^2, axes(b, 2))
    kept = map(blocks) do block
        block[:, [all(b -> nearby(x, b), blocks) for x in eachcol(block)]]
    end
    counts = [size(b, 2) for b in kept]
    minimum(counts) > 0 || error("empty common support")
    return (; points=reduce(hcat, kept), counts)
end

function country_contrast(curves)
    jp = (curves["JP-01"] .+ curves["JP-47"]) ./ 2
    us = (curves["hhs1"] .+ curves["hhs5"]) ./ 2
    difference = jp .- us
    return difference .- mean(difference)
end

# Evaluate conditional mean score loss against the generating distribution
# on each tuning week. Keep the whole beta-binomial support. For this NB2
# teacher (shape 15), check both tail truncation and numerical precision.
function predictive_logs(obs::JapanObservation, expected, shape, limit)
    return [training_logmass(JapanObservation(y, obs.sites), expected, 0, shape, nothing)
            for y in 0:limit]
end

function predictive_logs(obs::USObservation, expected, concentration, limit)
    n = obs.denominator.tests
    a, b = expected * concentration, (1 - expected) * concentration
    return [loggamma(n+1) - loggamma(y+1) - loggamma(n-y+1) +
            logbeta(a+y, b+n-y) - logbeta(a, b) for y in 0:limit]
end

function timing_loss(obs, truth, prediction, dispersion)
    japan = obs isa JapanObservation
    limit = japan ? ceil(Int, 120 + 12truth) : obs.denominator.tests
    generating = predictive_logs(obs, truth, japan ? 15.0 : 350.0, limit)
    fitted = predictive_logs(obs, prediction, dispersion, limit)
    probabilities = exp.(generating)
    isapprox(sum(probabilities), 1; atol=1e-9, rtol=0) || error("incomplete count support")
    target = japan ? truth : truth * limit
    isapprox(dot(0:limit, probabilities), target; atol=1e-9, rtol=1e-9) || error("count mean mismatch")
    return dot(probabilities, generating - fitted)
end

# Decode a saved unrestricted fit. Replaying the actual tuning log score
# checks the weight blocks, fitted dispersion and shifted weekly indices.
function country_replay(data, model, timing, ids, record, support)
    diag = only(record["fit_diagnostics"])
    settings = data.settings
    record["variant"] == model && diag["locations"] == collect(ids) && diag["timing"] == timing &&
        all(record[k] == settings[k] for k in ("teacher", "weather_seed", "observation_seed",
            "teacher_weights", "teacher_shape", "teacher_concentration")) &&
        record["history_max"] == HISTORY_MAX || error("incompatible timing run")
    native = filter(r -> r.id in ids, data.panel)
    rows = timing_model(timing_panel(native, data.weather, data.ref, timing), model, data.ref.standardised)
    z = diag["optimum"]
    nw = maximum(last(r.weights) for r in rows)
    weights = z[1:nw]
    has_japan = any(Geo.is_japan, ids)
    has_us = any(id -> !Geo.is_japan(id), ids)
    shape = has_japan ? exp(bounded(z[nw+4length(ids)+1], log.(JAPAN_SHAPE_BOUNDS)...)) : nothing
    concentration = has_us ? exp(bounded(z[end], log.(KAPPA_BOUNDS)...)) : nothing
    fit = (; shape, concentration)
    return map(enumerate(rows)) do (i, row)
        japan = Geo.is_japan(row.id)
        nuisance = decode_local(z[nw+4i-3:nw+4i])
        means, _ = fit_expected_reports(row, weights, nuisance, true)
        design = filter(r -> r.location_id == row.id, data.design)
        tune = findall(r -> r["strict_period"] == "tune", row.rows)
        length(tune) == 52 || error("incomplete tuning weeks")
        loss = sum(tune) do j
            obs = row.observations[j]
            value = japan ? means[j] : conditional_test_positivity(means[j], obs.denominator.tests)
            timing_loss(obs, design[j].expected, value, japan ? shape : concentration)
        end
        score = sum(exact_training_mass(row.observations[j], means[j], fit) for j in tune)
        shared = SharedNeuralWeather(support, data.ref.standardised)
        features = model == "country_mixed_neural" ?
            CountryMixedNeuralWeather(shared, japan ? 1 : -1) : shared
        curve = weather_contribution((; features), model, weights[row.weights], axes(support, 2))
        (; id=row.id, curve, score, loss, gradient=diag["gradient_maximum"])
    end
end

function country_summary(root, draw; radius=0.1, timings=COUNTRY_TIMINGS, models=COUNTRY_MODELS)
    data = timing_fixture("japan_report", draw)
    blocks = [r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)] for r in data.panel]
    support = common_weather(blocks, radius)
    println("Common training points by location ", support.counts)
    println("model,timing,qualified,country_rms,id,tuning_score,expected_loss,local_rmse,gradient,spread")
    contrasts = Dict()
    for model in models, timing in timings
        groups = model == "local_neural" ? ("jp", "us") : ("all",)
        results = mapreduce(vcat, groups) do group
            option = group == "us" ? "baseline" : timing
            dir = country_directory(root, draw, model, option, group)
            record = TOML.parsefile(joinpath(dir, "run.toml"))
            rows = country_replay(data, model, option, timing_group(model, group), record, support.points)
            scores = split.(readlines(joinpath(dir, "scores.csv"))[2:end], ',')
            map(rows) do r
                saved = only(s for s in scores if s[3] == r.id)
                abs(r.score - parse(Float64, saved[8])) < 1e-6 || error("tuning replay failed")
                (; r..., rmse=parse(Float64, saved[9]),
                   spread=only(record["fit_diagnostics"])["best_three_spread"])
            end
        end
        contrast = country_contrast(Dict(r.id => r.curve for r in results))
        rms = sqrt(mean(abs2, contrast))
        qualified = all(r -> r.gradient <= NULL_REFIT_GRADIENT, results)
        qualified && (contrasts[(model, timing)] = contrast)
        for r in results
            csv(stdout, model, timing, qualified, rms, r.id, r.score, r.loss, r.rmse, r.gradient, r.spread)
        end
    end
    # A similar RMS can conceal a different shape. Compare the centred
    # differences on precisely the same points before and after correction.
    for model in models, timing in ("baseline", "japan_weather")
        model == "shared_neural" && continue
        haskey(contrasts, (model, timing)) && haskey(contrasts, (model, "japan_report")) || continue
        a, b = contrasts[(model, timing)], contrasts[(model, "japan_report")]
        println(stderr, model, " ", timing, " vs japan_report, contrast change RMS ",
                sqrt(mean(abs2, a - b)), ", correlation ", cor(a, b))
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) in (2, 5) || error("usage: ROOT DRAW [MODEL TIMING GROUP]")
    root, draw = ARGS[1], parse(Int, ARGS[2])
    if length(ARGS) == 5
        country_fit(root, draw, ARGS[3:end]...)
    else
        country_summary(root, draw)
    end
end
