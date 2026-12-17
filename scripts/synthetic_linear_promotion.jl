#!/usr/bin/env julia
# Additional M3 stress test. All weather, demography, exposures and counts are synthetic.
include("pilot_recovery_grid_summary.jl")
include("pilot_recovery_observations.jl")
using .PilotRecoveryObservations: draw_pilot_recovery_observations

module Illustration
include("synthetic_two_country.jl")
end

const WEATHER_SEED = 202612150
const DRAW_SEED = 202612151
const LINEAR_TRUTH = [-0.10, -0.05]
const SYNTHETIC_SITES = (140, 35)

# Use the four illustrative climates in geographic order. Only the calendars
# and likelihoods come from the pilot. No pilot observations or ERA5 are read.
function illustrative_weather(weather_seed)
    rng = Xoshiro(weather_seed)
    return Dict(zip(IDS, map(Illustration.LOCATIONS) do location
        w = Illustration.synthetic_weather(rng, location)
        Dict(d => (w.temperature[i], w.humidity[i]) for (i, d) in enumerate(Illustration.DATES)
             if Geo.opening("hhs1") <= d <= last(TUNING_PERIOD))
    end))
end

function illustrative_panel(weather, reference)
    return map(enumerate(IDS)) do (i, id)
        location = Illustration.LOCATIONS[i]
        days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
        z = (Geo.weather_matrix(weather[id], days) .- reference.centre) ./ reference.scale
        demo = constant_demography(location.population, length(days);
            births_per_day=location.population * location.births_per_year / 365.25)
        weeks = [k:k+6 for k in 1:7:length(days)-6 if
                 any(period -> days[k] in period && days[k+6] in period, (Geo.REFERENCE, TUNING_PERIOD))]
        rows = [Dict("strict_period" => days[first(w)] in Geo.REFERENCE ? "train" : "tune") for w in weeks]
        observations = if Geo.is_japan(id)
            fill(JapanObservation(0, SentinelSites(SYNTHETIC_SITES[i], ReportingUnknown)), length(weeks))
        else
            [USObservation(PCR, 0, ReportedTests(PCR, round(Int, location.other_tests *
                (1 + 0.4 * Illustration.seasonal(days[first(w)], 15))))) for w in weeks]
        end
        (; id, days, weeks, rows, demo, observations, features=z, standardised_weather=z)
    end
end

function linear_fixture(weather_seed=WEATHER_SEED)
    weather = illustrative_weather(weather_seed)
    reference = Geo.weather_reference(weather, IDS)
    panel = illustrative_panel(weather, reference)
    design = mapreduce(vcat, enumerate(training_fit_panel(panel, "linear"))) do (i, row)
        location = Illustration.LOCATIONS[i]
        scale = location.ascertainment / (Geo.is_japan(row.id) ? SYNTHETIC_SITES[i] : 1)
        nuisance = [location.intercept, 0.45, log(1e-5), log(scale)]
        means, _ = fit_expected_reports(row, LINEAR_TRUTH, nuisance, true)
        map(row.weeks, row.observations, means) do w, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
    end
    return (; panel, design, reference=reference.standardised)
end

function linear_draw(fixture, replicate)
    seed = DRAW_SEED + replicate - 1
    draw = only(draw_pilot_recovery_observations(seed, fixture.design;
        japan_shape=15, pcr_concentration=350, replicates=1))
    return map(fixture.panel) do row
        observations = [w.observation for w in draw if w.location_id == row.id]
        (; row..., observations, constants=synthetic_mass_constant.(observations))
    end
end

function fit_linear_control(panel, reference, truth, variant, width, penalty)
    full = training_fit_panel(panel, variant; hidden_units=width, reference)
    training = training_fit_panel(recovery_training_row.(panel), variant; hidden_units=width, reference)
    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS, l2_penalty=penalty)
    scores = recovery_scores(full, fit, variant; teacher_responses=truth)
    replay = sum(row.training_log_likelihood for row in scores) - penalty * sum(abs2, fit.weights)
    isapprox(replay, fit.score; atol=1e-6, rtol=0) || error("Training objective replay failed")
    diagnostics = Dict("variant" => variant, "hidden_units" => something(width, 0), "l2_penalty" => penalty,
        "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
        "converged" => fit.gradient_maximum <= NULL_REFIT_GRADIENT,
        "starts" => [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum) for r in runs])
    return (; scores, diagnostics)
end

function run_linear_control(output, replicate; weather_seed=WEATHER_SEED)
    dest = joinpath(output, "replicate-$replicate")
    ispath(dest) && throw(ArgumentError("choose a new replicate directory"))
    started = now(UTC)
    fixture = linear_fixture(weather_seed)
    panel = linear_draw(fixture, replicate)
    truth = Dict(row.id => vec(LINEAR_TRUTH' * row.standardised_weather[:, findall(in(Geo.REFERENCE), row.days)])
                 for row in panel)
    settings = (("no_climate", nothing, 0), ("linear", nothing, 0),
                (("shared_neural", w, p) for (w, p) in RECOVERY_GRID)...)
    fits = map(settings) do (variant, width, penalty)
        fit = fit_linear_control(panel, fixture.reference, truth, variant, width, penalty)
        println("Draw $replicate $variant $width $penalty gradient ", fit.diagnostics["gradient_maximum"])
        flush(stdout)
        fit
    end
    scores = [row.tuning_log_score for fit in fits for row in fit.scores]
    matrix = reshape(scores, length(IDS), :)
    gains = matrix[:, 3:end] .- maximum(matrix[:, 1:2]; dims=2)
    statistic = recovery_grid_gains(gains).both_countries
    passed = all(f -> f.diagnostics["converged"], fits)
    archived = !ispath(joinpath(ROOT, ".git"))
    commit = archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit()
    record = Dict("synthetic" => true, "scenario" => "illustrative-linear", "commit" => commit,
        "tracked_changes" => archived || Illustration.git_dirty(), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "script_sha256" => digest(@__FILE__), "fixture_sha256" => digest(joinpath(@__DIR__, "synthetic_two_country.jl")),
        "weather_seed" => weather_seed, "observation_seed" => DRAW_SEED + replicate - 1,
        "replicate" => replicate, "teacher_weights" => LINEAR_TRUTH, "teacher_shape" => 15,
        "teacher_concentration" => 350, "sites" => collect(SYNTHETIC_SITES),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "locations" => collect(IDS), "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "threads" => Threads.nthreads(),
        "starts" => NULL_REFIT_STARTS, "optimizer_seed" => SEED, "maximum_iterations" => NULL_REFIT_ITERATIONS,
        "gradient_tolerance" => NULL_REFIT_GRADIENT, "fit_diagnostics" => [f.diagnostics for f in fits],
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "all_converged" => passed,
        "same_setting_both_countries_gain" => statistic)
    mkpath(dest)
    open(joinpath(dest, "locations.csv"), "w") do io
        csv(io, "variant", "width", "l2", "location_id", "training_weeks", "training_log_likelihood",
            "tuning_weeks", "tuning_log_score", "training_weather_days", "weather_response_rmse")
        for ((variant, width, penalty), fit) in zip(settings, fits), row in fit.scores
            csv(io, variant, something(width, 0), penalty, values(row)...)
        end
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(dest, "run.toml"), "w")
    println("Draw $replicate all converged $passed, two-country gain $statistic")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (3, 4) || error("usage: synthetic_linear_promotion.jl OUTPUT FIRST_REPLICATE LAST_REPLICATE [WEATHER_SEED]")
    weather_seed = length(ARGS) == 4 ? parse(Int, ARGS[4]) : WEATHER_SEED
    weather_seed >= 0 || error("Invalid weather seed")
    first_draw, last_draw = parse.(Int, ARGS[2:3])
    1 <= first_draw <= last_draw || error("Invalid replicate range")
    BLAS.set_num_threads(1)
    for replicate in first_draw:last_draw
        run_linear_control(ARGS[1], replicate; weather_seed)
    end
end
