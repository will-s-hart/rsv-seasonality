#!/usr/bin/env julia
# M4 sensitivity only. Never replace a configured fit or borrow another fold's starts.
include("pilot_recovery_null_refit.jl")

# The harmonic likelihood factorises by location conditional on the two
# dispersions. For each possible shared dispersion, choose the best local
# trajectory at every location, then pick the best sum in that country.
# Row and column indices refer to the same ordered list of candidate fits.
function harmonic_sources(scores)
    by_dispersion = [sum(maximum(view(s, :, d)) for s in scores) for d in axes(first(scores), 2)]
    dispersion = argmax(by_dispersion)
    trajectories = [argmax(view(s, :, dispersion)) for s in scores]
    intact = maximum(sum(s[d, d] for s in scores) for d in axes(first(scores), 2))
    return (; dispersion, trajectories, score=by_dispersion[dispersion], intact)
end

function harmonic_start(panel, selected, runs)
    n = length(panel)
    japan = findall(row -> Geo.is_japan(row.id), panel)
    us = findall(row -> !Geo.is_japan(row.id), panel)
    !isempty(japan) && !isempty(us) &&
        all(row.weights == (4i-3:4i) for (i, row) in enumerate(panel)) ||
        throw(ArgumentError("expected location-specific harmonics with both countries retained"))
    # Source 0 is the polished selection. Preserve the original start numbers.
    candidates = [selected; runs]
    good = findall(c -> isfinite(c.score) && maximum(abs, c.weights) <= CLIMATE_GUARD, candidates)
    1 in good || error("selected harmonic fit is outside the guard")
    fits = candidates[good]
    z = copy(selected.z)
    length(z) == 8n + 2 || throw(ArgumentError("expected fitted NB2 shape and PCR concentration"))
    sources = Dict{String,Int}()
    intact_score = assembled_score = zero(selected.score)
    for (indices, field, coordinate) in ((japan, "shape", 8n+1), (us, "concentration", 8n+2))
        scores = map(indices) do i
            row = panel[i]
            means = [first(fit_expected_reports(row, fit.weights, fit.locals[i], true)) for fit in fits]
            [sum(training_logmass(obs, mu, k, d.shape, d.concentration)
                 for (obs, mu, k) in zip(row.observations, m, row.constants)) for m in means, d in fits]
        end
        choice = harmonic_sources(scores)
        intact_score += choice.intact
        assembled_score += choice.score
        z[coordinate] = fits[choice.dispersion].z[coordinate]
        sources[field] = good[choice.dispersion] - 1
        for (i, source) in zip(indices, choice.trajectories)
            w = panel[i].weights
            z[w] = fits[source].z[w]
            z[w .+ 4n] = fits[source].z[w .+ 4n]
            sources[panel[i].id] = good[source] - 1
        end
    end
    decode = training_decoder(4n, n, true, true)
    objective(x) = training_objective(panel, decode(x), true)
    isapprox(-objective(z), assembled_score; atol=1e-6, rtol=0) || error("assembled score mismatch")
    assembled_score >= intact_score - 1e-6 && intact_score >= selected.score - 1e-6 ||
        error("lost a feasible harmonic candidate")
    return (; z, sources, intact_score, assembled_score, objective, decode)
end

function harmonic_sensitivity(panel, config)
    config["variant"] == "no_climate" && config["japan_law"] == "nb2_offset" &&
        config["pcr_law"] == "beta_binomial" && config["history_max"] == HISTORY_MAX &&
        config["screen"] == "baseline" && config["lag_days"] == 0 &&
        collect(row.id for row in panel) == config["locations"] ||
        throw(ArgumentError("expected the retained baseline harmonic design"))
    all(all(w["strict_period"] == "train" for w in row.rows) for row in panel) ||
        throw(ArgumentError("only training weeks may select starts"))
    iterations = config["maximum_iterations"]
    selected, runs = unrestricted_training_fit(panel, config["japan_law"], config["pcr_law"];
        starts=config["starts"], iterations, seed=config["seed"])
    start = harmonic_start(panel, selected, runs)
    polished, extra = fit_model(start.objective, start.decode, [start.z]; iterations)
    polished.score >= start.assembled_score - 1e-6 || error("refinement lost training likelihood")
    return (; selected, runs, start, polished, extra)
end

module IllustrativePanel
include("synthetic_two_country.jl")
end
include("pilot_recovery_observations.jl")
using .PilotRecoveryObservations: draw_pilot_recovery_observations

const START_FOLDS = ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
const START_TEACHERS = (
    harmonic=[0.06 0.13 0.03 -0.05; -0.04 -0.10 0.05 0.02;
              0.07 0.16 -0.03 -0.02; 0.08 0.14 0.02 -0.03],
    neural=[1.0 0.3 0.9 -0.16; 0.2 1.0 -1.2 0.13;
            0.6 0.7 0.0 -0.08; -0.7 0.4 0.5 0.04],
)

# Generate one fixed panel before subsetting folds. No observed values enter.
function start_fixture(teacher, seed)
    syn = IllustrativePanel
    rng = Xoshiro(202612170)
    weather = Dict(map(IDS, Tuple(syn.LOCATIONS)) do id, loc
        w = syn.synthetic_weather(rng, loc)
        id => Dict(d => (w.temperature[t], w.humidity[t]) for (t, d) in enumerate(syn.DATES)
                   if Geo.opening(id) <= d <= last(TUNING_PERIOD))
    end)
    ref = Geo.weather_reference(weather, IDS)
    weights = START_TEACHERS[teacher]
    rows = map(enumerate(IDS)) do (i, id)
        loc = syn.LOCATIONS[i]
        days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
        starts = [d for d in days[1:7:end] if d in Geo.REFERENCE && d+Day(6) in Geo.REFERENCE ||
                                                 d in TUNING_PERIOD && d+Day(6) in TUNING_PERIOD]
        weeks = [t:t+6 for t in Dates.value.(starts .- first(days)) .+ 1]
        demo = constant_demography(loc.population, length(days);
                                    births_per_day=loc.population * loc.births_per_year / 365.25)
        raw = Geo.weather_matrix(weather[id], days)
        z = (raw .- ref.centre) ./ ref.scale
        exposure = Geo.is_japan(id) ? SentinelSites(i == 1 ? 140 : 34, ReportingUnknown) :
                                     ReportedTests(PCR, Int(loc.other_tests))
        row = (; id, days, weeks, demo)
        coefs, features = if teacher == :harmonic
            weights[i, :], only(training_fit_panel([row], "no_climate")).features
        else
            [1], reshape(climate_response(weights, z, ref.standardised), 1, :)
        end
        nuisance = [loc.intercept, 0.55, log(1e-4), log(loc.ascertainment)]
        means, _ = local_predictions(row, coefs, nuisance, features)
        design = [(; location_id=id, week_start=d, exposure,
                   expected=Geo.is_japan(id) ? m : conditional_test_positivity(m, exposure.tests))
                  for (d, m) in zip(starts, means)]
        return (; row..., raw, design)
    end
    design = reduce(vcat, [r.design for r in rows])
    draw = only(draw_pilot_recovery_observations(seed, design; japan_shape=10.0,
                pcr_concentration=120.0, replicates=1))
    panel = map(rows) do row
        weeks = filter(w -> w.location_id == row.id, draw)
        observations = [w.observation for w in weeks]
        labels = [Dict("strict_period" => w.strict_period) for w in weeks]
        (; id=row.id, days=row.days, weeks=row.weeks, demo=row.demo, raw=row.raw,
           rows=labels, observations, constants=synthetic_mass_constant.(observations))
    end
    return (; panel, weather, draw)
end

function fixture_fold(fixture, ids)
    ref = Geo.weather_reference(fixture.weather, ids)
    return map(filter(row -> row.id in ids, fixture.panel)) do row
        z = (row.raw .- ref.centre) ./ ref.scale
        (; row..., features=z, standardised_weather=z)
    end
end

function start_diagnostics(fit)
    return Dict("objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
                "iterations" => fit.iterations, "converged" => fit.gradient_maximum <= 1e-4)
end

function start_comparison(panel, harmonic, linear)
    train = recovery_training_row.(panel)
    main = harmonic_sensitivity(training_fit_panel(train, "no_climate"), harmonic)
    linear["variant"] == "linear" && all(harmonic[k] == linear[k] for k in
        ("locations", "screen", "history_max", "lag_days", "japan_law", "pcr_law")) ||
        throw(ArgumentError("linear settings disagree with harmonic design"))
    comparison, linear_runs = unrestricted_training_fit(training_fit_panel(train, "linear"),
        linear["japan_law"], linear["pcr_law"]; starts=linear["starts"],
        iterations=linear["maximum_iterations"], seed=linear["seed"])
    diagnostics = Dict{String,Any}("sources" => main.start.sources,
        "intact_country_objective" => -main.start.intact_score,
        "assembled_objective" => -main.start.assembled_score)
    scores = map((("harmonic", main.selected, main.runs), ("recombined", main.polished, main.extra),
                  ("linear", comparison, linear_runs))) do (label, fit, runs)
        variant = label == "linear" ? "linear" : "no_climate"
        scored = recovery_scores(training_fit_panel(panel, variant), fit, variant)
        isapprox(sum(s.training_log_likelihood for s in scored), fit.score; atol=1e-6, rtol=0) ||
            error("training objective disagrees with recurrence")
        diagnostics[label] = Dict("selected" => start_diagnostics(fit),
            "starts" => start_diagnostics.(runs), "coordinates" => fit.z)
        if length(runs) >= 3
            objectives = sort([-r.score for r in runs])
            diagnostics[label]["best_three_spread"] = objectives[3] - objectives[1]
        end
        scored
    end
    return (; diagnostics, scores)
end

function start_record()
    if haskey(ENV, "RSV_SOURCE_COMMIT")
        commit = ENV["RSV_SOURCE_COMMIT"]
        occursin(r"^[0-9a-f]{40}$", commit) || error("invalid snapshot commit")
        dirty = true
    else
        commit = readchomp(`git -C $ROOT rev-parse HEAD`)
        dirty = !isempty(readchomp(`git -C $ROOT status --porcelain`))
    end
    return Dict{String,Any}(
        "commit" => commit, "tracked_changes" => dirty, "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "threads" => Threads.nthreads(), "started_at_utc" => now(UTC),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "gradient_tolerance" => 1e-4, "diagnostic_only" => true,
        "source_index_zero" => "polished configured fit", "folds" => Dict{String,Any}())
end

function compare_starts(output, teacher, seed, folds=START_FOLDS; optimiser_seed=nothing)
    ispath(output) && throw(ArgumentError("choose a fresh directory"))
    all(in(START_FOLDS), folds) && allunique(folds) && !isempty(folds) ||
        throw(ArgumentError("supply distinct temporal or same-country folds"))
    record = start_record()
    if optimiser_seed !== nothing
        optimiser_seed >= 0 || throw(ArgumentError("negative optimiser seed"))
        record["optimiser_seed_override"] = optimiser_seed
    end
    fixture = start_fixture(teacher, seed)
    merge!(record, Dict("synthetic" => true, "weather_seed" => 202612170,
        "observation_seed" => seed, "teacher" => string(teacher),
        "teacher_weights" => collect(eachrow(START_TEACHERS[teacher])),
        "japan_shape" => 10.0, "pcr_concentration" => 120.0, "site_counts" => [140, 34],
        "opening_share" => 0.55, "prehistory_rate" => 1e-4))
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "comparison"))
        weeks = joinpath(result, "weeks.csv")
        open(weeks, "w") do io
            csv(io, "location_id", "week_start", "exposure", "count")
            for w in fixture.draw
                o = w.observation
                exposure, count = o isa JapanObservation ? (o.sites.network_sites, o.cases) :
                                                          (o.denominator.tests, o.positives)
                csv(io, w.location_id, w.week_start, exposure, count)
            end
        end
        record["weeks_sha256"] = digest(weeks)
        open(joinpath(result, "locations.csv"), "w") do io
            csv(io, "fold", "location_id", "training_weeks", "tuning_weeks",
                "harmonic_train", "recombined_train", "linear_train",
                "harmonic_tune", "recombined_tune", "linear_tune")
            for fold in folds
                configs = [read_training_fit_configuration(joinpath(ROOT, "configs", "m4", "$m-$fold.toml"))
                           for m in ("harmonic", "linear")]
                panel = fixture_fold(fixture, configs[1].config["locations"])
                # Keep the original recipe and its digest distinct from any sensitivity override.
                settings = [optimiser_seed === nothing ? c.config : merge(c.config, Dict("seed" => optimiser_seed))
                            for c in configs]
                (; diagnostics, scores) = start_comparison(panel, settings...)
                diagnostics["effective_seeds"] = [s["seed"] for s in settings]
                diagnostics["configurations"] = [c.config for c in configs]
                diagnostics["configuration_sha256"] = [c.sha256 for c in configs]
                record["folds"][fold] = diagnostics
                for (a, b, c) in zip(scores...)
                    csv(io, fold, a.location_id, a.training_weeks, a.tuning_weeks,
                        a.training_log_likelihood, b.training_log_likelihood, c.training_log_likelihood,
                        a.tuning_log_score, b.tuning_log_score, c.tuning_log_score)
                end
                gain = diagnostics["harmonic"]["selected"]["objective"] -
                       diagnostics["recombined"]["selected"]["objective"]
                println(fold, " harmonic training gain = ", gain, " sources = ", diagnostics["sources"])
                flush(stdout)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    override = length(ARGS) >= 2 && ARGS[1] == "--optimiser-seed"
    optimiser_seed = override ? parse(Int, ARGS[2]) : nothing
    args = override ? ARGS[3:end] : ARGS
    length(args) >= 3 || error("usage: pilot_harmonic_starts.jl [--optimiser-seed N] NEW_OUTPUT harmonic|neural SEED [FOLD ...]")
    compare_starts(args[1], Symbol(args[2]), parse(Int, args[3]),
                   length(args) == 3 ? START_FOLDS : args[4:end]; optimiser_seed)
end
