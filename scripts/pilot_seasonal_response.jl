#!/usr/bin/env julia
# M4 sensitivity. Compare daily weather with the same 365-day profile every year.
include("synthetic_linear_promotion.jl")

# One shared curve with cold and warm shoulders. Columns are temperature,
# specific humidity, hidden bias and readout on the daily training scale.
const SEASONAL_TEACHER = [
    1.3  0.4   1.2  -0.14
    0.4  0.9   0.6  -0.06
    0.9  0.7  -1.9   0.11
    0.2  1.1  -1.3   0.06
]
const RESPONSE_MODELS = ("no_climate", "linear", "shared_neural", "country_mixed_neural", "local_neural")

# Average on the original standardised scale. No tuning day enters the profile.
function calendar_average(days, x)
    size(x, 2) == length(days) || throw(DimensionMismatch("expected one column per day"))
    first(days) <= first(Geo.REFERENCE) && last(days) >= last(Geo.REFERENCE) ||
        throw(ArgumentError("need all four training years"))
    index(d) = Dates.value(d - first(days)) + 1
    function average(d)
        cols = [index(Date(y, month(d), day(d))) for y in 2013:2016]
        vec(mean(view(x, :, cols); dims=2))
    end
    profile = Dict(monthday(d) => average(d) for d in TUNING_PERIOD)
    profile[(2, 29)] = (profile[(2, 28)] + profile[(3, 1)]) / 2
    return reduce(hcat, [profile[monthday(d)] for d in days])
end

function seasonal_inputs(row, arm)
    arm == "daily" && return row
    arm in ("repeat", "switch") || throw(ArgumentError("unknown weather arm"))
    z = calendar_average(row.days, row.standardised_weather)
    if arm == "switch"
        train = findall(<(first(TUNING_PERIOD)), row.days)
        z[:, train] .= row.standardised_weather[:, train]
    end
    return (; row..., standardised_weather=z)
end

function response_panel(panel, reference, model)
    model in RESPONSE_MODELS || throw(ArgumentError("unknown model"))
    variant = model == "local_neural" ? "shared_neural" : model
    rows = training_fit_panel(panel, variant; hidden_units=4, reference)
    model == "local_neural" || return rows
    # The country likelihoods factorise. Give each location its own network
    # whilst keeping one fitted dispersion per country and the same reference.
    return map(enumerate(rows)) do (i, row)
        (; row..., weights=(16i-15):16i)
    end
end

function response_draw(fixture, truth, seed)
    rows = [seasonal_inputs(row, truth) for row in fixture.panel]
    design = mapreduce(vcat, enumerate(response_panel(rows, fixture.reference, "shared_neural"))) do (i, row)
        location = Illustration.LOCATIONS[i]
        scale = location.ascertainment / (Geo.is_japan(row.id) ? SYNTHETIC_SITES[i] : 1)
        nuisance = [location.intercept, 0.45, log(1e-5), log(scale)]
        means, trajectory = fit_expected_reports(row, vec(SEASONAL_TEACHER), nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("Teacher imbalance")
        map(row.weeks, row.observations, means) do w, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
    end
    sample = only(draw_pilot_recovery_observations(seed, design;
        japan_shape=15, pcr_concentration=350, replicates=1))
    panel = map(fixture.panel) do row
        observations = [w.observation for w in sample if w.location_id == row.id]
        (; row..., observations, constants=synthetic_mass_constant.(observations))
    end
    # The signal attached to the departure from the repeating seasonal profile.
    signal = Dict(row.id => climate_response(SEASONAL_TEACHER, row.standardised_weather, fixture.reference) .-
        climate_response(SEASONAL_TEACHER, seasonal_inputs(row, "repeat").standardised_weather, fixture.reference)
        for row in rows)
    return (; panel, reference=fixture.reference, signal, design)
end

function response_fit(inputs, reference, model)
    full = response_panel(inputs, reference, model)
    training = response_panel(recovery_training_row.(inputs), reference, model)
    starts = model == "no_climate" ? 24 : NULL_REFIT_STARTS
    l2_penalty = endswith(model, "_neural") ? 0.1 : 0.0
    deviation_l2_penalty = model == "country_mixed_neural" ? 0.4 : 0.0
    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts, iterations=NULL_REFIT_ITERATIONS, l2_penalty, deviation_l2_penalty)
    penalty = fit_penalty(fit.weights, first(full).features, l2_penalty, deviation_l2_penalty)
    scores = recovery_scores(full, fit, model)
    replay = sum(s.training_log_likelihood for s in scores) - penalty
    isapprox(replay, fit.score; atol=1e-6, rtol=0) || error("Objective replay failed")
    ordered = sort([-r.score for r in runs])
    passed = fit.gradient_maximum <= NULL_REFIT_GRADIENT
    diagnostics = Dict("model" => model, "weather" => "daily", "locations" => [r.id for r in full],
        "starts" => starts, "l2" => l2_penalty, "deviation_l2" => deviation_l2_penalty,
        "objective" => -fit.score, "penalty" => penalty, "gradient_maximum" => fit.gradient_maximum,
        "converged" => passed, "best_three_spread" => ordered[3] - ordered[1],
        "parameters" => fit.z, "start_diagnostics" => [Dict("objective" => -r.score,
            "gradient_maximum" => r.gradient_maximum, "iterations" => r.iterations) for r in runs])
    return (; full, fit, scores, diagnostics, passed)
end

# Switch only the 2017 forcing. The two calendar controls differ for nonlinear
# models: apply f to average weather, or average f over actual training years.
function switch_forcings(row, switched, fit, model)
    dates = findall(in(TUNING_PERIOD), row.days)
    weights = fit.weights[row.weights]
    daily = weather_contribution(row, model, weights, eachindex(row.days))
    average_input = weather_contribution(switched, model, weights, eachindex(row.days))
    average_output = copy(daily)
    average_output[dates] .= vec(calendar_average(row.days, reshape(daily, 1, :)))[dates]
    return (; daily, average_input, average_output, dates)
end

function forcing_means(row, nuisance, forcing)
    fixed = (; row..., features=reshape(forcing, 1, :), weights=1:1)
    means, trajectory = fit_expected_reports(fixed, [1], nuisance, true)
    population_balance_error(trajectory, row.demo) < 1e-10 || error("Switch imbalance")
    return means
end

function switch_scores(row, nuisance, fit, model, switched, signal)
    (; daily, average_input, average_output, dates) = switch_forcings(row, switched, fit, model)
    weeks = findall(w -> w["strict_period"] == "tune", row.rows)
    function score(f)
        means = forcing_means(row, nuisance, f)
        return sum(exact_training_mass(row.observations[k], means[k], fit) for k in weeks)
    end
    difference = daily[dates] - average_input[dates]
    rms(x) = sqrt(mean(abs2, x))
    return (; input_score=score(average_input), output_score=score(average_output),
        anomaly_rms=rms(difference), averaging_rms=rms(average_input[dates] - average_output[dates]),
        signal_rms=isnothing(signal) ? missing : rms(signal[dates]),
        anomaly_rmse=isnothing(signal) ? missing : rms(difference - signal[dates]))
end

function run_response_comparison(output, data, settings, started, models)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    HISTORY_MAX == 0.02 || error("use the default opening ceiling")
    (; panel, reference, signal) = data
    for row in panel
        train = recovery_training_row(row)
        length(train.weeks) == (Geo.is_japan(row.id) ? 207 : 208) &&
            length(row.weeks) == length(train.weeks) + 52 || error("Incomplete baseline calendar")
    end
    diagnostics = Dict[]
    archived = !ispath(joinpath(ROOT, ".git"))
    record = Dict{String,Any}(settings..., "commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "code_sha256" => Dict(f => digest(joinpath(@__DIR__, f)) for f in
            (basename(@__FILE__), "synthetic_linear_promotion.jl", "synthetic_two_country.jl",
             "pilot_training_fit.jl", "pilot_training_profile.jl", "pilot_recovery_observations.jl")),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "locations" => collect(IDS), "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "pcr_background" => "reported_tests",
        "threads" => Threads.nthreads(), "hidden_units_per_network" => 4, "optimizer_seed" => SEED,
        "maximum_iterations" => NULL_REFIT_ITERATIONS, "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "weather_reference" => "four locations, daily 2013-2016 in both arms",
        "calendar" => "month-day training mean, 29 February interpolated between adjacent means",
        "started_at_utc" => started, "fit_diagnostics" => diagnostics)
    mkpath(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, "model", "location", "passed", "train_weeks", "train_score", "tune_weeks", "tune_score",
            "input_score", "output_score", "anomaly_rms", "averaging_rms", "signal_rms", "anomaly_rmse")
        for model in models
            groups = model == "local_neural" ? (panel[1:2], panel[3:4]) : (panel,)
            for group in groups
                result = response_fit(group, reference, model)
                (; full, fit, scores, passed) = result
                push!(diagnostics, result.diagnostics)
                println(model, " ", join((r.id for r in group), ','),
                    " gradient ", fit.gradient_maximum, " at ", now(UTC))
                flush(stdout)
                switches = model != "no_climate" ?
                    response_panel([seasonal_inputs(r, "switch") for r in group], reference, model) : nothing
                for (i, s) in enumerate(scores)
                    extra = if isnothing(switches)
                        ntuple(_ -> missing, 6)
                    else
                        values(switch_scores(full[i], fit.locals[i], fit, model, switches[i],
                            isnothing(signal) ? nothing : signal[s.location_id]))
                    end
                    csv(io, model, s.location_id, passed, s.training_weeks, s.training_log_likelihood,
                        s.tuning_weeks, s.tuning_log_score, extra...)
                end
                flush(io)
            end
        end
    end
    record["finished_at_utc"] = now(UTC)
    record["scores_sha256"] = digest(joinpath(output, "scores.csv"))
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

function response_models(block)
    block == "joint" && return RESPONSE_MODELS[1:4]
    block == "local" && return RESPONSE_MODELS[5:5]
    throw(ArgumentError("choose joint or local fits"))
end

function seasonal_experiment(output, draw, truth, block)
    1 <= draw <= 99 || throw(ArgumentError("choose a draw in 1:99"))
    weather_seed = 2026121900 + draw
    fixture = linear_fixture(weather_seed)
    i = findfirst(==(truth), ("repeat", "daily"))
    isnothing(i) && throw(ArgumentError("choose repeat or daily truth"))
    models = response_models(block)
    started = now(UTC)
    seed = 2026122000 + 100i + draw
    data = response_draw(fixture, truth, seed)
    settings = Dict("synthetic" => true, "truth" => truth, "draw" => draw,
        "weather_seed" => weather_seed, "observation_seed" => seed,
        "teacher_weights" => collect.(eachrow(SEASONAL_TEACHER)), "teacher_shape" => 15,
        "teacher_concentration" => 350, "sites" => collect(SYNTHETIC_SITES))
    println("Draw ", draw, ", ", truth, " truth")
    run_response_comparison(joinpath(output, "draw-$draw", truth, block), data, settings, started, models)
end

function seasonal_pilot(output, block, demography, training, tuning, weather)
    started = now(UTC)
    inputs = fit_observations(RetainedObservationFiles(demography, training, tuning), "baseline", IDS; tuning=true)
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
    settings = Dict("synthetic" => false, inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale))
    run_response_comparison(joinpath(output, block), (; panel, reference=ref.standardised, signal=nothing),
        settings, started, response_models(block))
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if length(ARGS) == 4
        seasonal_experiment(ARGS[1], parse(Int, ARGS[2]), ARGS[3], ARGS[4])
    elseif length(ARGS) == 6
        seasonal_pilot(ARGS...)
    else
        error("usage: pilot_seasonal_response.jl OUTPUT {DRAW TRUTH BLOCK | BLOCK DEMOGRAPHY TRAINING_CSV TUNING_CSV WEATHER}")
    end
end
