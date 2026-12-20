#!/usr/bin/env julia
# M4 timing sensitivity. Only training and tuning observations enter this script.
include("synthetic_linear_promotion.jl")

const TIMINGS = ("baseline", "weather", "report")
const TIMING_MODELS = ("linear", "shared_neural", "country_mixed_neural", "local_neural", "fixed_hidden")
const TIMING_TEACHER = [1.2 0.3 0.7 -0.19
                        0.5 1.0 -1.1 0.16
                        0.8 -0.4 -0.3 -0.07
                        -0.3 0.6 0.2 -0.05]

# Keep the native calendar and exposure attached to the observation. Reading
# the earlier seven daily reports is exactly a seven-day shift of the delay law.
function timing_panel(panel, weather, ref, timing)
    japan_only = timing in ("japan_weather", "japan_report")
    timing in TIMINGS || japan_only || throw(ArgumentError("unknown timing"))
    map(panel) do row
        local_timing = japan_only ? (Geo.is_japan(row.id) ? split(timing, '_')[2] : "baseline") : timing
        lag = local_timing == "weather" ? 7 : 0
        days = row.days .- Day(lag)
        z = (Geo.weather_matrix(weather[row.id], days) .- ref.centre) ./ ref.scale
        weeks = local_timing == "report" ? [first(w)-7:last(w)-7 for w in row.weeks] : row.weeks
        first(first(weeks)) >= 1 || error("delay reaches before available daily reports")
        (; row..., standardised_weather=z, weeks)
    end
end

function timing_fixture(truth, draw)
    weather_seed = 2026122000 + draw
    observation_seed = 2026122100 + draw + 100 * findfirst(==(truth), (TIMINGS..., "japan_report"))
    fixture = linear_fixture(weather_seed)
    ref = Geo.weather_reference(fixture.weather, IDS)
    shifted = timing_panel(fixture.panel, fixture.weather, ref, truth)
    generating = training_fit_panel(shifted, "shared_neural"; hidden_units=4, reference=ref.standardised)
    design = mapreduce(vcat, enumerate(generating)) do (i, row)
        location = Illustration.LOCATIONS[i]
        scale = location.ascertainment / (Geo.is_japan(row.id) ? SYNTHETIC_SITES[i] : 1)
        nuisance = [location.intercept, 0.45, log(1e-5), log(scale)]
        means, _ = fit_expected_reports(row, vec(TIMING_TEACHER), nuisance, true)
        map(fixture.panel[i].weeks, row.observations, means) do w, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
    end
    simulated = only(draw_pilot_recovery_observations(observation_seed, design;
        japan_shape=15, pcr_concentration=350, replicates=1))
    panel = map(fixture.panel) do row
        draws = filter(w -> w.location_id == row.id, simulated)
        getproperty.(draws, :week_start) == first.(getindex.(Ref(row.days), row.weeks)) ||
            error("native keys changed")
        observations = getproperty.(draws, :observation)
        (; row..., observations, constants=synthetic_mass_constant.(observations))
    end
    settings = Dict("synthetic" => true, "teacher" => truth, "draw" => draw,
        "weather_seed" => weather_seed, "observation_seed" => observation_seed,
        "teacher_weights" => vec(TIMING_TEACHER), "teacher_shape" => 15,
        "teacher_concentration" => 350, "sites" => collect(SYNTHETIC_SITES),
        "fixture_sha256" => digest(joinpath(@__DIR__, "synthetic_linear_promotion.jl")),
        "climate_generator_sha256" => digest(joinpath(@__DIR__, "synthetic_two_country.jl")))
    return (; panel, fixture.weather, ref, settings, design)
end

function timing_inputs(demography, training, tuning, regional)
    files = RetainedObservationFiles(demography, training, tuning)
    inputs = fit_observations(files, "baseline", IDS; tuning=true)
    weather = Geo.read_weather(regional)
    panel, ref = build_pilot_panel(inputs, weather, 0, IDS; tuning=true)
    settings = Dict{String,Any}("synthetic" => false, "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(r.id => r.demography_sha256 for r in panel), inputs.digests...)
    return (; panel, weather, ref, settings)
end

function timing_model(rows, model, reference)
    model in TIMING_MODELS || throw(ArgumentError("unknown model"))
    if model == "fixed_hidden"
        # Positive control with the generating hidden layer supplied. Only
        # its four output weights and the usual nuisance parameters are free.
        return map(rows) do row
            columns = map(1:4) do i
                unit = hcat(TIMING_TEACHER[i:i, 1:3], [1])
                climate_response(unit, row.standardised_weather, reference)
            end
            (; row..., features=permutedims(hcat(columns...)), weights=1:4)
        end
    end
    variant = model == "local_neural" ? "shared_neural" : model
    prepared = training_fit_panel(rows, variant; hidden_units=4, reference)
    model == "local_neural" || return prepared
    # Disjoint weights, retaining one fitted dispersion for the pair.
    return [(; row..., weights=16i-15:16i) for (i, row) in enumerate(prepared)]
end

function timing_fit(data, ids, model, timing)
    (; panel, weather, ref) = data
    native = filter(r -> r.id in ids, panel)
    # Truncate on native endpoints before shifting the observation indices.
    prepare(rows) = timing_model(timing_panel(rows, weather, ref, timing), model, ref.standardised)
    train = prepare(recovery_training_row.(native))
    full = prepare(native)
    l2 = model == "linear" ? 0.0 : 0.1
    deviation = model == "country_mixed_neural" ? 0.4 : 0.0
    fit, runs = unrestricted_training_fit(train, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS,
        l2_penalty=l2, deviation_l2_penalty=deviation)
    rows = map(full, fit.locals, native) do row, nuisance, original
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("population balance failed")
        masses = exact_training_mass.(row.observations, means, Ref(fit))
        training = findall(r -> r["strict_period"] == "train", row.rows)
        tuning = findall(r -> r["strict_period"] == "tune", row.rows)
        n = length(training)
        n == (Geo.is_japan(row.id) ? 207 : 208) && length(tuning) == 52 ||
            error("incomplete comparison calendar")
        # Compare curves on the same unlagged training-weather points.
        at_reference = only(timing_model([original], model == "country_mixed_neural" ?
            "shared_neural" : model, ref.standardised))
        features = model == "country_mixed_neural" ?
            CountryMixedNeuralWeather(at_reference.features, Geo.is_japan(row.id) ? 1 : -1) :
            at_reference.features
        ix = findall(in(Geo.REFERENCE), original.days)
        response = weather_contribution((; features), model, fit.weights[row.weights], ix)
        rmse = data.settings["synthetic"] ? centered_response_rmse(response,
            climate_response(TIMING_TEACHER, original.standardised_weather[:, ix], ref.standardised)) : missing
        (; timing, model, id=row.id, training_weeks=n, train=sum(masses[training]),
           first13=sum(masses[training[1:13]]), tuning_weeks=length(tuning), tune=sum(masses[tuning]),
           response_rmse=rmse, gradient=fit.gradient_maximum)
    end
    penalty = fit_penalty(fit.weights, first(train).features, l2, deviation)
    abs(sum(r.train for r in rows) - penalty - fit.score) <= 1e-6 || error("objective replay failed")
    objectives = sort([-r.score for r in runs])
    diagnostics = Dict("timing" => timing, "locations" => collect(ids),
        "weather_lag_days" => timing in ("weather", "japan_weather") ? 7 : 0,
        "extra_report_days" => timing in ("report", "japan_report") ? 7 : 0,
        "shift_scope" => startswith(timing, "japan_") ? "Japan only" : "all",
        "l2" => l2, "deviation_l2" => deviation, "objective" => -fit.score,
        "gradient_maximum" => fit.gradient_maximum, "converged" => fit.gradient_maximum <= NULL_REFIT_GRADIENT,
        "best_three_spread" => objectives[3] - objectives[1], "optimum" => fit.z,
        "starts" => [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum) for r in runs])
    return (; rows, diagnostics)
end

function run_timing(output, model, args; timings=TIMINGS, groups=nothing)
    ispath(output) && throw(ArgumentError("choose a fresh output directory"))
    started = now(UTC)
    data = if length(args) == 2
        truth, draw = args[1], parse(Int, args[2])
        truth in (TIMINGS..., "japan_report") && 1 <= draw <= 99 || throw(ArgumentError("invalid teacher or draw"))
        timing_fixture(truth, draw)
    elseif length(args) == 4
        model == "fixed_hidden" && error("the generating hidden layer is a synthetic control only")
        timing_inputs(args...)
    else
        error("supply TRUTH DRAW or DEMOGRAPHY_DIR TRAINING_CSV TUNING_CSV REGIONAL_WEATHER")
    end
    isnothing(groups) && (groups = model == "local_neural" ? (IDS[1:2], IDS[3:4]) : (IDS,))
    archived = !ispath(joinpath(ROOT, ".git"))
    commit = archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit()
    fits = [timing_fit(data, ids, model, timing) for timing in timings for ids in groups]
    records = [f.diagnostics for f in fits]
    record = Dict{String,Any}("commit" => commit, "tracked_changes" => archived || Illustration.git_dirty(),
        "julia" => string(VERSION), "threads" => Threads.nthreads(), "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "variant" => model, "hidden_units" => model == "linear" ? 0 : 4,
        "screen" => "baseline", "history_max" => HISTORY_MAX, "japan_law" => "nb2_offset",
        "pcr_law" => "beta_binomial", "training" => ["2013-01-01", "2016-12-31"],
        "tuning" => ["2017-01-01", "2017-12-31"], "optimizer_seed" => SEED,
        "starts" => NULL_REFIT_STARTS, "maximum_iterations" => NULL_REFIT_ITERATIONS,
        "gradient_tolerance" => NULL_REFIT_GRADIENT, "fit_diagnostics" => records,
        "started_at_utc" => started, "finished_at_utc" => now(UTC), data.settings...)
    mkpath(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, keys(first(first(fits).rows))...)
        for f in fits, row in f.rows
            csv(io, values(row)...)
        end
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
    println(model, " gradients ", [r["gradient_maximum"] for r in records])
    flush(stdout)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) >= 4 || error("usage: pilot_lag_timing.jl OUTPUT MODEL TRUTH DRAW")
    run_timing(ARGS[1], ARGS[2], ARGS[3:end])
end
