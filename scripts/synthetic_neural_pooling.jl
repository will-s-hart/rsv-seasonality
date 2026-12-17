#!/usr/bin/env julia
# How much of a neural response difference survives fitting weekly counts?
include("pilot_recovery_null_refit.jl")
include("pilot_recovery_observations.jl")
using .PilotRecoveryObservations: draw_pilot_recovery_observations
module PoolingFixture
include("synthetic_two_country.jl")
end

const POOL_WEATHER_SEED = 202612170
const POOL_MODES = ("shared", "country", "local")
const POOL_WIDTH = 4
const POOL_L2 = 0.1
const POOL_DEVIATION_L2 = 0.4
const POOL_RADIUS = 0.1
const POOL_EXPOSURES = (140, 34, 300, 1600)
const POOL_SHAPE = 12.0
const POOL_CONCENTRATION = 350.0

function pooling_weather(seed)
    rng = Xoshiro(seed)
    return Dict(id => begin
        w = PoolingFixture.synthetic_weather(rng, location)
        Dict(day => (w.temperature[i], w.humidity[i])
             for (i, day) in enumerate(PoolingFixture.DATES) if Geo.opening(id) <= day <= last(TUNING_PERIOD))
    end for (id, location) in zip(IDS, PoolingFixture.LOCATIONS))
end

function pooling_design(weather)
    ref = Geo.weather_reference(weather, IDS)
    panel = map(IDS, PoolingFixture.LOCATIONS, POOL_EXPOSURES) do id, location, exposure
        days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
        z = (Geo.weather_matrix(weather[id], days) .- ref.centre) ./ ref.scale
        demo = constant_demography(location.population, length(days);
                                   births_per_day=location.population * location.births_per_year / 365.25)
        weeks = [i:i+6 for i in 1:7:length(days)-6
                 if any(period -> days[i] in period && days[i+6] in period, (Geo.REFERENCE, TUNING_PERIOD))]
        japan = Geo.is_japan(id)
        template = japan ? JapanObservation(0, SentinelSites(exposure, ReportingUnknown)) :
                           USObservation(PCR, 0, ReportedTests(PCR, exposure))
        rows = [Dict("location_id"=>id, "week_start"=>string(days[first(w)]),
                     "week_end"=>string(days[last(w)]), "strict_period"=>days[first(w)] in Geo.REFERENCE ? "train" : "tune")
                for w in weeks]
        (; id, days, demo, weeks, rows, observations=fill(template, length(weeks)),
           features=z, standardised_weather=z)
    end
    return panel, ref
end

# A common nonlinear curve, plus or minus the same output-weight perturbation.
# With local truth, both country averages coincide on every common weather point.
function pooling_teacher(mode)
    signs = mode == "shared" ? (0, 0, 0, 0) : mode == "country" ? (1, 1, -1, -1) :
            mode == "local" ? (1, -1, 1, -1) : throw(ArgumentError("unknown teacher"))
    hidden = [0.9 0.3 0.7; 0.5 0.7 -0.9; 0.8 -0.5 0.2; -0.3 0.9 -0.2]
    common = [-0.19, 0.14, -0.07, -0.04]
    delta = [0.045, 0.035, 0.02, -0.015]
    return [vec(hcat(hidden, common .+ s .* delta)) for s in signs]
end

function pooling_nuisance(i)
    loc = PoolingFixture.LOCATIONS[i]
    scale = Geo.is_japan(IDS[i]) ? loc.ascertainment / POOL_EXPOSURES[i] : loc.ascertainment
    return [loc.intercept, 0.55, log(1e-4), log(scale)]
end

function pooling_draw(panel, reference, teacher, seed)
    data = training_fit_panel(panel, "shared_neural"; hidden_units=POOL_WIDTH, reference)
    design = mapreduce(vcat, eachindex(data)) do i
        row = data[i]
        means, _ = fit_expected_reports(row, teacher[i], pooling_nuisance(i), true)
        map(row.weeks, row.observations, means) do w, obs, mu
            exposure = obs isa JapanObservation ? obs.sites : obs.denominator
            expected = obs isa JapanObservation ? mu : conditional_test_positivity(mu, exposure.tests)
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
    end
    draw = only(draw_pilot_recovery_observations(seed, design; replicates=1,
                japan_shape=POOL_SHAPE, pcr_concentration=POOL_CONCENTRATION))
    by_key = Dict((week.location_id, week.week_start) => week.observation for week in draw)
    return map(panel) do row
        observations = [by_key[(row.id, row.days[first(w)])] for w in row.weeks]
        (; row..., observations, constants=synthetic_mass_constant.(observations))
    end
end

# With separate networks the objective factorises by country. Within a country
# the two networks still share one fitted observation dispersion.
function pooling_panel(panel, reference, mode)
    mode in POOL_MODES || throw(ArgumentError("unknown pooling mode"))
    variant = mode == "country" ? "country_mixed_neural" : "shared_neural"
    data = training_fit_panel(panel, variant; hidden_units=POOL_WIDTH, reference)
    mode == "local" || return data
    n = 4 * POOL_WIDTH
    return [(; row..., weights=(i-1)*n+1:i*n) for (i, row) in enumerate(data)]
end

# Recover the effective four-column network in each location, including
# the signed deviation for the mixed readout. Hidden units need no alignment.
function pooling_network(row, weights)
    w = weights[row.weights]
    row.features isa CountryMixedNeuralWeather || return w
    h = POOL_WIDTH
    return vcat(w[1:3h], w[3h+1:4h] .+ row.features.country_sign .* w[4h+1:5h])
end

function pooling_fit(panel, reference, mode, teacher; starts=8, iterations=1000)
    groups = mode == "local" ? (1:2, 3:4) : (1:4,)
    truth = Dict(row.id => climate_response(reshape(w, :, 4),
                 row.standardised_weather[:, findall(in(Geo.REFERENCE), row.days)], reference)
                 for (row, w) in zip(panel, teacher))
    diagnostics, networks, scores = Dict{String,Any}[], Vector{eltype(reference)}[], NamedTuple[]
    for group in groups
        subset = panel[group]
        training = pooling_panel(recovery_training_row.(subset), reference, mode)
        full = pooling_panel(subset, reference, mode)
        deviation = mode == "country" ? POOL_DEVIATION_L2 : 0.0
        fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                    starts, iterations, seed=SEED, l2_penalty=POOL_L2, deviation_l2_penalty=deviation)
        rows = recovery_scores(full, fit, mode; teacher_responses=truth)
        penalty = fit_penalty(fit.weights, first(training).features, POOL_L2, deviation)
        total = sum(row -> row.training_log_likelihood, rows)
        isapprox(total - penalty, fit.score; atol=1e-6, rtol=0) || error("Training replay failed")
        append!(scores, rows)
        append!(networks, [pooling_network(row, fit.weights) for row in full])
        objectives = sort([-r.score for r in runs])
        push!(diagnostics, Dict{String,Any}(
            "mode"=>mode, "locations"=>[row.id for row in full], "weights"=>fit.weights,
            "local_parameters"=>fit.locals, "penalty"=>penalty, "objective"=>-fit.score,
            "gradient_maximum"=>fit.gradient_maximum, "converged"=>fit.gradient_maximum <= 1e-4,
            "best_three_spread"=>objectives[min(3, end)] - objectives[1],
            "iterations"=>fit.iterations,
            "dispersion"=>Dict(key=>v for (key, v) in (("shape", fit.shape), ("concentration", fit.concentration)) if v !== nothing),
            "starts"=>[Dict("start"=>i, "objective"=>-r.score, "gradient_maximum"=>r.gradient_maximum,
                            "iterations"=>r.iterations) for (i,r) in enumerate(runs)]))
        println(mode, " ", group, " gradient ", fit.gradient_maximum, " spread ", last(diagnostics)["best_three_spread"])
        flush(stdout)
    end
    return (; networks, scores, diagnostics)
end

# Keep actual training points within 'radius' of at least one day in EACH
# location. Evaluate all four curves at the very same points, including repeats.
function pooling_support(panel, radius)
    isfinite(radius) && radius >= 0 || throw(ArgumentError("invalid overlap radius"))
    blocks = [row.standardised_weather[:, findall(in(Geo.REFERENCE), row.days)] for row in panel]
    near(x, b) = any(i -> abs2(x[1] - b[1,i]) + abs2(x[2] - b[2,i]) <= radius^2, axes(b, 2))
    supported = [b[:, [all(other -> near(x, other), blocks) for x in eachcol(b)]] for b in blocks]
    counts = [size(s, 2) for s in supported]
    all(>(1), counts) || error("Insufficient overlap to compare centred curves")
    return (; weather=reduce(hcat, supported), counts)
end

function pooling_contrasts(networks, weather)
    # Remove arbitrary level differences absorbed by the fitted intercepts.
    j1, j2, u1, u2 = [climate_response(reshape(w, :, 4), weather, weather) for w in networks]
    return (; country=(j1 .+ j2 .- u1 .- u2) ./ 2, japan=j1 .- j2, us=u1 .- u2)
end

function contrast_metrics(truth, estimate)
    rms(x) = sqrt(mean(abs2, x))
    return (; truth_rms=rms(truth), fitted_rms=rms(estimate), error_rms=rms(estimate .- truth))
end

function pooling_source()
    if ispath(joinpath(ROOT, ".git"))
        return readchomp(`git -C $ROOT rev-parse HEAD`), !isempty(readchomp(`git -C $ROOT status --porcelain`))
    end
    commit = get(ENV, "RSV_SOURCE_COMMIT", "")
    occursin(r"^[0-9a-f]{40}$", commit) || error("Set RSV_SOURCE_COMMIT to the base commit outside Git")
    return commit, true
end

function pooling_problem(scenario, replicate; weather_file=nothing)
    scenario in POOL_MODES && replicate in 1:10 || throw(ArgumentError("expected shared|country|local and draw 1–10"))
    HISTORY_MAX == 0.02 || error("Use the default opening ceiling")
    started = now(UTC)
    commit, dirty = pooling_source()
    seed = 202612170 + 10 * (findfirst(==(scenario), POOL_MODES) - 1) + replicate
    weather = isnothing(weather_file) ? pooling_weather(POOL_WEATHER_SEED) : Geo.read_weather(weather_file)
    panel, ref = pooling_design(weather)
    teacher = pooling_teacher(scenario)
    draw = pooling_draw(panel, ref.standardised, teacher, seed)
    support = pooling_support(panel, POOL_RADIUS)
    truth = pooling_contrasts(teacher, support.weather)
    return (; scenario, replicate, weather_file, started, commit, dirty, seed, ref, teacher, draw, support, truth)
end

function pooling_run(dest, scenario, replicate; weather_file=nothing)
    ispath(dest) && throw(ArgumentError("choose a fresh output directory"))
    problem = pooling_problem(scenario, replicate; weather_file)
    fits = [pooling_fit(problem.draw, problem.ref.standardised, mode, problem.teacher) for mode in POOL_MODES]
    return write_pooling_run(dest, problem, fits)
end

function write_pooling_run(dest, problem, fits)
    (; scenario, replicate, weather_file, started, commit, dirty, seed, ref, teacher, draw, support, truth) = problem
    [first(fit.diagnostics)["mode"] for fit in fits] == collect(POOL_MODES) || error("Incomplete pooling comparison")
    diagnostics = reduce(vcat, [fit.diagnostics for fit in fits])
    qualified = all(d -> d["converged"], diagnostics)
    mktempdir(mkpath(dirname(abspath(dest)))) do scratch
        out = mkdir(joinpath(scratch, "draw"))
        open(joinpath(out, "locations.csv"), "w") do io
            csv(io, "mode", keys(first(first(fits).scores))...)
            for (mode, fit) in zip(POOL_MODES, fits), row in fit.scores
                csv(io, mode, values(row)...)
            end
        end
        open(joinpath(out, "contrasts.csv"), "w") do io
            csv(io, "mode", "contrast", "truth_rms", "fitted_rms", "error_rms")
            for (mode, fit) in zip(POOL_MODES, fits)
                estimates = pooling_contrasts(fit.networks, support.weather)
                for key in keys(truth)
                    csv(io, mode, key, values(contrast_metrics(truth[key], estimates[key]))...)
                end
            end
        end
        config = Dict{String,Any}(
            "scenario"=>scenario, "replicate"=>replicate, "observation_seed"=>seed,
            "teacher_weights"=>teacher, "teacher_local_parameters"=>pooling_nuisance.(1:4),
            "teacher_shape"=>POOL_SHAPE, "teacher_concentration"=>POOL_CONCENTRATION,
            "locations"=>collect(IDS), "exposures"=>collect(POOL_EXPOSURES),
            "training_bounds"=>string.([first(Geo.REFERENCE),last(Geo.REFERENCE)]),
            "tuning_bounds"=>string.([first(TUNING_PERIOD),last(TUNING_PERIOD)]),
            "variants"=>collect(POOL_MODES), "japan_law"=>"nb2_offset", "pcr_law"=>"beta_binomial",
            "pcr_background"=>"reported_tests", "screen"=>"baseline", "lag_days"=>0,
            "history_max"=>HISTORY_MAX, "overlap_radius"=>POOL_RADIUS, "hidden_units"=>POOL_WIDTH,
            "l2_penalty"=>POOL_L2, "deviation_l2_penalty"=>POOL_DEVIATION_L2,
            "starts"=>8, "maximum_iterations"=>1000, "optimizer_seed"=>SEED, "gradient_tolerance"=>1e-4)
        if isnothing(weather_file)
            config["weather_seed"] = POOL_WEATHER_SEED
        else
            config["regional_weather_sha256"] = Geo.REGIONAL_SHA
        end
        record = Dict{String,Any}(
            "synthetic"=>true, "commit"=>commit, "tracked_changes"=>dirty, "julia"=>string(VERSION),
            "threads"=>Threads.nthreads(), "started_at_utc"=>started, "finished_at_utc"=>now(UTC),
            "environment_sha256"=>digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "script_sha256"=>digest(@__FILE__), "fixture_sha256"=>digest(joinpath(@__DIR__, "synthetic_two_country.jl")),
            "weather_mean"=>vec(ref.centre), "weather_sd"=>vec(ref.scale), "overlap_days"=>support.counts,
            "weather_sha256"=>bytes2hex(sha256(reduce(vcat, [reinterpret(UInt8, vec(r.standardised_weather)) for r in draw]))),
            "observations_sha256"=>bytes2hex(sha256(join((o isa JapanObservation ? o.cases : o.positives
                                                         for row in draw for o in row.observations), ","))),
            "qualified"=>qualified, "run_configuration"=>config, "fit_diagnostics"=>diagnostics)
        open(io -> TOML.print(io, record; sorted=true), joinpath(out, "run.toml"), "w")
        mv(out, dest)
    end
    println("Synthetic ", scenario, " draw ", replicate, " qualified=", qualified, " support=", support.counts)
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) in 4:5 || error("usage: synthetic_neural_pooling.jl OUTPUT shared|country|local FIRST LAST [REGIONAL_WEATHER]")
    lo, hi = parse.(Int, ARGS[3:4])
    1 <= lo <= hi <= 10 || error("expected a draw range in 1:10")
    for i in lo:hi
        pooling_run(joinpath(ARGS[1], ARGS[2], string(i)), ARGS[2], i;
                    weather_file=length(ARGS) == 5 ? ARGS[5] : nothing)
    end
end
