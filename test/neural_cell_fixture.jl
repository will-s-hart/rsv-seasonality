# Full-calendar integration example for the M6 contrast, outside the fast test suite.
include("../scripts/pilot_neural_band_profile.jl")
include("../scripts/pilot_recovery_observations.jl")
module ExampleClimate
include("../scripts/synthetic_two_country.jl")
end

const CELL_WEATHER_SEED = 2026122101
const CELL_DRAW_SEED = 2026122102
# Columns are temperature, humidity, bias, common readout and signed deviation.
const CELL_TRUTH = vec([1.2  0.3 -0.8  0.13  0.06
                       -0.9 -0.5 -0.6  0.17 -0.05
                        0.4 -0.7  0.3  0.10  0.03
                       -0.5  0.8 -0.2 -0.08  0.02])

function cell_fixture(draw_seed=CELL_DRAW_SEED)
    rng = Xoshiro(CELL_WEATHER_SEED)
    weather = Dict(zip(IDS, map(ExampleClimate.LOCATIONS) do loc
        w = ExampleClimate.synthetic_weather(rng, loc)
        Dict(d => (w.temperature[i], w.humidity[i]) for (i, d) in enumerate(ExampleClimate.DATES)
             if Geo.opening("hhs1") <= d <= last(Geo.REFERENCE))
    end))
    grid = mixed_weather_cells(weather)
    ref = grid.ref
    raw = map(enumerate(IDS)) do (i, id)
        loc = ExampleClimate.LOCATIONS[i]
        starts = Geo.training_starts(id)
        days = Geo.opening(id):Day(1):last(starts)+Day(6)
        weeks = [k:k+6 for k in 8:7:length(days)]
        demo = constant_demography(loc.population, length(days);
            births_per_day=loc.population * loc.births_per_year / 365.25)
        observations = if Geo.is_japan(id)
            fill(JapanObservation(0, SentinelSites((140, 35)[i], ReportingUnknown)), length(weeks))
        else
            [USObservation(PCR, 0, ReportedTests(PCR, round(Int, loc.other_tests *
                (1 + 0.4 * ExampleClimate.seasonal(d, 15))))) for d in starts]
        end
        z = (Geo.weather_matrix(weather[id], days) .- ref.centre) ./ ref.scale
        (; id, demo, days, weeks, observations, standardised_weather=z)
    end
    design = training_fit_panel(raw, "country_mixed_neural"; hidden_units=4, reference=ref.standardised)
    expected = mapreduce(vcat, enumerate(design)) do (i, row)
        loc = ExampleClimate.LOCATIONS[i]
        scale = loc.ascertainment / (Geo.is_japan(row.id) ? (140, 35)[i] : 1)
        nuisance = [loc.intercept, 0.45, log(1e-5), log(scale)]
        means, _ = fit_expected_reports(row, CELL_TRUTH, nuisance, true)
        map(row.weeks, row.observations, means) do w, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
    end
    draw = only(PilotRecoveryObservations.draw_pilot_recovery_observations(draw_seed,
        expected; japan_shape=15, pcr_concentration=350, replicates=1))
    panel = map(design) do row
        observations = [w.observation for w in draw if w.location_id == row.id]
        constants = Geo.is_japan(row.id) ? zeros(length(observations)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2)
             for o in observations]
        (; row..., observations, constants)
    end
    return panel, grid
end

function compare_cell_draws(grid, first_fit, second_fit)
    maps = map(w -> mixed_weather_map(grid, w), (CELL_TRUTH, first_fit, second_fit))
    return map([first_fit, second_fit]) do w
        pair = cell_pair(grid, w)
        contrast(rows) = rows[pair.hi].contrast.paired - rows[pair.lo].contrast.paired
        values = collect(map(contrast, maps))
        println("Generating, draw 1, draw 2 ", values)
        Dict("high_cell" => collect(grid.cells[pair.hi].key),
             "low_cell" => collect(grid.cells[pair.lo].key),
             "truth_draw1_draw2" => values)
    end
end

# Use the same two byte sequences as the original #569 replay. Seeds alone
# do not establish that two Julia versions fitted the same inputs.
function cell_input_digests(panel, grid)
    weather = hcat(grid.ref.standardised, (r.standardised_weather for r in panel)...)
    counts(o) = o isa JapanObservation ? (o.cases, o.sites.network_sites) :
                                         (o.positives, o.denominator.tests)
    weeks = [join(counts(o), ',') for r in panel for o in r.observations]
    return Dict("standardised_weather_sha256" => bytes2hex(sha256(join(bitstring.(vec(weather))))),
                "counts_and_exposures_sha256" => bytes2hex(sha256(join(weeks, '\n'))))
end

function cell_selection(grid, weights)
    pair = cell_pair(grid, weights)
    return Dict("high_cell" => collect(grid.cells[pair.hi].key),
                "low_cell" => collect(grid.cells[pair.lo].key),
                "fitted_difference" => pair.span,
                "generating_difference" => dot(cell_direction(CELL_TRUTH[1:12], pair), CELL_TRUTH[17:20]))
end

# Give each of the original starts the same final polish as the winner.
# Still select on the *pre-polish* objective, exactly as fit_model does.
function cell_start_replay(panel, grid, initial, record)
    decode = training_decoder(20, length(panel), true, true)
    loss(z) = cell_loss(panel, decode(z))
    results = fetch.([Threads.@spawn fit_model(loss, decode, [z]; iterations=record["maximum_iterations"])
                      for z in initial])
    runs = [only(raw) for (_, raw) in results]
    winner = argmax([r.score for r in runs])
    fit = first(results[winner])
    pair = cell_pair(grid, fit.weights)
    record["polished_starts"] = map(eachindex(results)) do i
        candidate = first(results[i])
        total = sum(r.log_likelihood for r in fixed_hidden_scores(panel, candidate))
        penalty = fit_penalty(candidate.weights, first(panel).features, 0.1, 0.4)
        isapprox(penalty - total, -candidate.score; atol=1e-6, rtol=0) || error("native scores disagree")
        w = candidate.weights
        fixed = dot(cell_direction(w[1:12], pair), w[17:20])
        cell_diagnostics(grid, pair, w, fixed)
        Dict("start" => i, "objective" => -candidate.score, "log_likelihood" => total,
             "gradient_maximum" => candidate.gradient_maximum, "iterations" => candidate.iterations,
             "qualified" => candidate.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL,
             "weights" => w, "on_selected_pair" => fixed, "selection" => cell_selection(grid, w))
    end
    return fit, runs
end

function fit_cell_fixture(output; first_fit=nothing, by_start=false)
    ispath(output) && error("choose a new fit directory")
    started = now(UTC)
    draw_seed = isnothing(first_fit) ? CELL_DRAW_SEED : CELL_DRAW_SEED + 1
    panel, grid = cell_fixture(draw_seed)
    record = Dict{String,Any}(
        "synthetic" => true, "training_only" => true, "julia" => string(VERSION),
        "commit" => haskey(ENV, "RSV_SOURCE_COMMIT") ? ENV["RSV_SOURCE_COMMIT"] :
                    readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !ispath(joinpath(ROOT, ".git")) ||
                             !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "fixture_sha256" => digest(@__FILE__), "weather_seed" => CELL_WEATHER_SEED,
        "draw_seed" => draw_seed, "generating_weights" => CELL_TRUTH,
        "generating_shape" => 15, "generating_concentration" => 350,
        "locations" => collect(IDS), "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "variant" => "country_mixed_neural", "hidden_units" => 4, "lag_days" => 0,
        "screen" => "baseline", "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "history_max" => HISTORY_MAX, "l2_penalty" => 0.1, "deviation_l2_penalty" => 0.4,
        "seed" => SEED, "starts" => 8, "maximum_iterations" => 1000, "threads" => Threads.nthreads(),
        "started_at_utc" => started)
    merge!(record, cell_input_digests(panel, grid))
    initial = training_starts(panel, 20, true, true; starts=record["starts"], seed=SEED)
    record["initial_coordinates_sha256"] = bytes2hex(sha256(join(bitstring.(reduce(vcat, initial)))))
    record["blas_threads"] = BLAS.get_num_threads()
    record["gradient_tolerance"] = FIXED_HIDDEN_GRADIENT_TOL
    fit, runs = if by_start
        cell_start_replay(panel, grid, initial, record)
    else
        unrestricted_training_fit(panel, "nb2_offset", "beta_binomial";
            starts=record["starts"], iterations=record["maximum_iterations"],
            l2_penalty=0.1, deviation_l2_penalty=0.4)
    end
    record["selected_start"] = argmax([r.score for r in runs])
    record["selection"] = cell_selection(grid, fit.weights)
    if !isnothing(first_fit)
        path = joinpath(first_fit, "run.toml")
        run = TOML.parsefile(path)
        run["synthetic"] && run["draw_seed"] == CELL_DRAW_SEED &&
            run["weather_seed"] == CELL_WEATHER_SEED && run["generating_weights"] == CELL_TRUTH ||
            error("expected the original constructed training fit")
        parameters = joinpath(first_fit, "parameters.toml")
        record["first_fit_sha256"] = digest(path)
        record["first_parameters_sha256"] = digest(parameters)
        record["cross_draw"] = compare_cell_draws(grid, TOML.parsefile(parameters)["weights"], fit.weights)
    end
    record["finished_at_utc"] = now(UTC)
    total = write_training_fit(mkpath(output), panel, fit, runs, record)
    @assert isapprox(total - record["selected_fit"]["penalty"], fit.score; atol=1e-6, rtol=0)
    println("Synthetic mixed fit ", (total, -fit.score, fit.gradient_maximum))
    return fit
end

# Retain the same weather, draws and selected fits as the two-cell example.
function profile_band_fixture(fitdir, band, output; equality_only=false)
    file(name) = joinpath(fitdir, name)
    source = TOML.parsefile(file("run.toml"))
    source["synthetic"] === true && source["weather_seed"] == CELL_WEATHER_SEED &&
        source["generating_weights"] == CELL_TRUTH || error("expected the mixed synthetic fixture")
    panel, grid = cell_fixture(source["draw_seed"])
    all(source[k] == v for (k, v) in cell_input_digests(panel, grid)) ||
        error("generated inputs differ from the saved training panel")
    parameters = TOML.parsefile(file("parameters.toml"))
    provenance = Dict("source_fit_run_sha256" => digest(file("run.toml")),
                      "source_fit_parameters_sha256" => digest(file("parameters.toml")),
                      "fixture_sha256" => digest(@__FILE__))
    return run_band_profile(output, Symbol(band), panel, grid, parameters, source,
                            read(file("locations.csv"), String), provenance; truth=CELL_TRUTH, equality_only)
end

function profile_cell_fixture(fitdir, output)
    panel, grid = cell_fixture()
    file(name) = joinpath(fitdir, name)
    source = TOML.parsefile(file("run.toml"))
    source["synthetic"] === true || error("expected a synthetic fit")
    parameters = TOML.parsefile(file("parameters.toml"))
    pair = cell_pair(grid, parameters["weights"])
    truth = dot(cell_direction(CELL_TRUTH[1:12], pair), CELL_TRUTH[17:20])
    println("Saved and generating differences ", (pair.span, truth))
    provenance = Dict("source_fit_run_sha256" => digest(file("run.toml")),
                      "source_fit_parameters_sha256" => digest(file("parameters.toml")),
                      "generating_difference" => truth)
    return run_cell_profile(output, panel, grid, parameters, source,
                            read(file("locations.csv"), String), provenance; starts=4)
end

# Check whether approaching zero from the negative solution changes the
# profile. Also fit the exact generating difference on the same selected pair.
function continue_cell_fixture(fitdir, profile, output)
    ispath(output) && error("choose a new continuation directory")
    path = joinpath(profile, "run.toml")
    original = TOML.parsefile(path)
    original["synthetic"] === true &&
        original["source_fit_run_sha256"] == digest(joinpath(fitdir, "run.toml")) &&
        original["source_fit_parameters_sha256"] == digest(joinpath(fitdir, "parameters.toml")) ||
        error("expected the matching synthetic profile")
    panel, grid = cell_fixture()
    saved = TOML.parsefile(joinpath(fitdir, "parameters.toml"))["weights"]
    pair = cell_pair(grid, saved)
    truth = mixed_weather_map(grid, CELL_TRUTH)
    difference = truth[pair.hi].contrast.paired - truth[pair.lo].contrast.paired
    @assert isapprox(difference, original["generating_difference"]; atol=1e-10)
    truth_span = cell_pair(grid, CELL_TRUTH).span
    println("Generating span and selected difference ", (truth_span, difference))
    free = filter(r -> r["basis"] == "free", original["fits"])
    seed(scale) = only(r for r in free if r["scale"] == scale)["selected_coordinates"]
    record = Dict{String,Any}("synthetic" => true, "started_at_utc" => now(UTC),
        "julia" => string(VERSION),
        "commit" => haskey(ENV, "RSV_SOURCE_COMMIT") ? ENV["RSV_SOURCE_COMMIT"] :
                    readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !ispath(joinpath(ROOT, ".git")) ||
                             !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "fixture_sha256" => digest(@__FILE__), "profile_sha256" => digest(path),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_fit" => original["source_fit"], "threads" => Threads.nthreads(),
        "generating_span" => truth_span, "generating_difference" => difference,
        "start_scales" => [-0.5, 0.0, 0.5], "maximum_iterations" => 1000)
    record["fits"] = map([0.0, difference, pair.span / 2]) do target
        decode = cell_decoder(pair, target, nothing, length(panel))
        # The three perpendicular coordinates retain their meaning at all targets.
        fit, runs = fit_model(z -> cell_loss(panel, decode(z)), decode,
                              seed.([-0.5, 0.0, 0.5]); iterations=1000)
        total = sum(r.log_likelihood for r in fixed_hidden_scores(panel, fit))
        penalty = fit_penalty(fit.weights, first(panel).features, 0.1, 0.4)
        @assert isapprox(-fit.score, penalty-total; atol=1e-6, rtol=0)
        check = cell_diagnostics(grid, pair, fit.weights, target)
        println("Continuation ", (target, total, -fit.score, fit.gradient_maximum, check.range))
        Dict("target" => target, "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
             "reselected_span" => check.range, "log_likelihood" => total, "weights" => fit.weights,
             "coordinates" => fit.z, "starts" => [Dict("objective" => -s.score,
             "gradient_maximum" => s.gradient_maximum, "iterations" => s.iterations) for s in runs])
    end
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(mkpath(output), "run.toml"), "w")
end

# Keep a further trust-region continuation separate from the original search.
function polish_cell_fixture(fitdir, restarts, output; exact_step=false)
    ispath(output) && error("choose a new polish directory")
    path = joinpath(restarts, "run.toml")
    record = TOML.parsefile(path)
    record["synthetic"] === true || error("expected synthetic restarts")
    record["restarts_sha256"] = digest(path)
    record["started_at_utc"] = now(UTC)
    record["fixture_sha256"] = digest(@__FILE__)
    record["maximum_iterations"] = exact_step ? 1 : 200
    record["optimizer"] = exact_step ? "One positive-curvature Newton step" :
                                         "Newton trust region from each flagged restart"
    panel, grid = cell_fixture()
    parameters = joinpath(fitdir, "parameters.toml")
    record["source_fit_parameters_sha256"] = digest(parameters)
    pair = cell_pair(grid, TOML.parsefile(parameters)["weights"])
    @assert isapprox(dot(cell_direction(CELL_TRUTH[1:12], pair), CELL_TRUTH[17:20]),
                     record["generating_difference"]; atol=1e-10)
    function polish(row)
        decode = cell_decoder(pair, row["target"], nothing, length(panel))
        loss(z) = cell_loss(panel, decode(z))
        gradient!(g, z) = ForwardDiff.gradient!(g, loss, z)
        hessian!(h, z) = ForwardDiff.hessian!(h, loss, z)
        start = row["coordinates"]
        @assert isapprox(loss(start), row["objective"]; atol=1e-6, rtol=0)
        if exact_step
            curvature = cholesky(Symmetric(ForwardDiff.hessian(loss, start)))
            z = start - curvature \ ForwardDiff.gradient(loss, start)
            loss(z) <= loss(start) + 1e-8 || error("Newton step increased the objective")
            iterations = 1
        else
            solution = Optim.optimize(loss, gradient!, hessian!, start, Optim.NewtonTrustRegion(),
                                      Optim.Options(iterations=200, g_abstol=1e-5,
                                                    f_reltol=0.0, f_abstol=0.0))
            z, iterations = Optim.minimizer(solution), Optim.iterations(solution)
        end
        fit = decode(z)
        total = sum(r.log_likelihood for r in fixed_hidden_scores(panel, fit))
        penalty = fit_penalty(fit.weights, first(panel).features, 0.1, 0.4)
        @assert isapprox(loss(z), penalty-total; atol=1e-6, rtol=0)
        span = cell_diagnostics(grid, pair, fit.weights, row["target"]).range
        g = maximum(abs, ForwardDiff.gradient(loss, z))
        println("Polish ", (row["target"], loss(z), total, g, span, iterations))
        return Dict("target" => row["target"], "objective" => loss(z), "log_likelihood" => total,
                    "gradient_maximum" => g, "reselected_span" => span, "coordinates" => z,
                    "iterations" => iterations, "start_objective" => row["objective"],
                    "start_gradient_maximum" => row["gradient_maximum"])
    end
    failed = filter(r -> r["gradient_maximum"] > 1e-4, record["fits"])
    record["fits"] = fetch.([Threads.@spawn polish(r) for r in failed])
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(mkpath(output), "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if length(ARGS) == 4 && first(ARGS) in ("--bands", "--bands-equality")
        profile_band_fixture(ARGS[2:end]...; equality_only=first(ARGS) == "--bands-equality")
    elseif length(ARGS) == 4 && first(ARGS) in ("--polish", "--newton")
        polish_cell_fixture(ARGS[2:end]...; exact_step=first(ARGS) == "--newton")
    elseif length(ARGS) == 2 && first(ARGS) == "--by-start"
        fit_cell_fixture(ARGS[2]; by_start=true)
    elseif length(ARGS) == 3 && first(ARGS) == "--redraw"
        fit_cell_fixture(ARGS[3]; first_fit=ARGS[2])
    else
        length(ARGS) in 1:3 || error("usage: neural_cell_fixture.jl FIT_DIR [PROFILE_DIR [NEW_CHECK_DIR]]")
        (fit_cell_fixture, profile_cell_fixture, continue_cell_fixture)[length(ARGS)](ARGS...)
    end
end
