#!/usr/bin/env julia
# M4 sensitivity only. Simulated source observations, no target observations.
include("synthetic_linear_promotion.jl")

const TRANSFER_VARIANTS = ("no_climate", "linear", "shared_neural")
const TRANSFER_NETWORK = [1.1 0.2 -0.8 0.20; 1.1 0.2 0.8 -0.20;
                          0.2 1.0 -0.6 0.14; 0.2 1.0 0.6 -0.14]
const TRANSFER_L2 = 0.1
const TRANSFER_SEED = 2026121700

# True forcing uses a single physical surface across directions. Only the
# simulator sees this all-location reference. Each fit gets new donor scaling.
function transfer_truth(weather, teacher)
    teacher in ("linear", "shared_neural") || throw(ArgumentError("unknown teacher"))
    ref = Geo.weather_reference(weather, IDS)
    panel = illustrative_panel(weather, ref)
    weights = teacher == "linear" ? LINEAR_TRUTH : vec(TRANSFER_NETWORK)
    rows = training_fit_panel(panel, teacher; hidden_units=4, reference=ref.standardised)
    return Dict(row.id => begin
        location = Illustration.LOCATIONS[i]
        scale = location.ascertainment / (Geo.is_japan(row.id) ? SYNTHETIC_SITES[i] : 1)
        nuisance = [location.intercept, 0.45, log(1e-5), log(scale)]
        means, trajectory = fit_expected_reports(row, weights, nuisance, true)
        # The weekly totals before site and reporting factors are the target
        # for the shape comparison. The fit only receives sampled donor counts.
        delay = Geo.is_japan(row.id) ? DELAYS.japan : DELAYS.us
        totals = weekly_totals(delayed_infections(trajectory, delay), row.weeks)
        design = map(row.weeks, row.observations, means) do w, obs, m
            exposure, expected = obs isa JapanObservation ? (obs.sites, m) :
                (obs.denominator, conditional_test_positivity(m, obs.denominator.tests))
            (; location_id=row.id, week_start=row.days[first(w)], exposure, expected)
        end
        (; totals, design, nuisance, forcing=weather_contribution(row, teacher, weights, eachindex(row.days)))
    end for (i, row) in enumerate(rows))
end

function transfer_fold(weather, truth, target, seed)
    target in ("japan", "us") || throw(ArgumentError("expected a country holdout"))
    donors = Geo.retained_locations(target)
    ref = Geo.weather_reference(weather, donors)
    rows = illustrative_panel(weather, ref)
    design = [w for id in donors for w in truth[id].design if w.week_start + Day(6) in Geo.REFERENCE]
    sample = only(draw_pilot_recovery_observations(seed, design;
        japan_shape=15, pcr_concentration=350, replicates=1))
    source = map(filter(row -> row.id in donors, rows)) do row
        training = recovery_training_row((; row..., constants=synthetic_mass_constant.(row.observations)))
        draws = filter(w -> w.location_id == row.id, sample)
        getproperty.(draws, :week_start) == [row.days[first(w)] for w in training.weeks] ||
            error("source dates differ")
        observations = getproperty.(draws, :observation)
        (; training..., observations, constants=synthetic_mass_constant.(observations))
    end
    targets = filter(row -> !(row.id in donors), rows)
    return (; source, targets, ref, donors)
end

# Average on physical scales. The optimiser's second coordinate is conditional
# on not being infected, and its third is log history per resident.
function donor_state(nuisance)
    return (; intercept=nuisance[1], susceptible_fraction=opening_susceptible_fraction(nuisance),
            prehistory_daily_fraction=exp(nuisance[3]))
end

function transfer_state(states)
    return (; intercept=mean(s.intercept for s in states),
            susceptible_fraction=mean(s.susceptible_fraction for s in states),
            prehistory_daily_fraction=mean(s.prehistory_daily_fraction for s in states))
end

function transfer_totals(row, forcing, state)
    delay = Geo.is_japan(row.id) ? DELAYS.japan : DELAYS.us
    unit = one(state.intercept)
    result = training_reports([unit], reshape(forcing, 1, :), row.demo, MODEL, delay;
        state..., log_reporting=zero(unit), waning=WANING, importation_fraction=IMPORTATION_FRACTION,
        prehistory_days=HISTORY_DAYS)
    population_balance_error(result.trajectory, row.demo) < 1e-10 || error("population balance failed")
    return weekly_totals(result.daily, row.weeks)
end

# Removing a constant in log space is equivalent to optimising over every
# positive reporting multiplier. The 2017 optimum is a diagnostic lower bound.
function transfer_errors(predicted, truth, train, tune)
    residual = log.(predicted) .- log.(truth)
    shift = mean(residual[train])
    return (; training_shift=shift, tuning_shift=mean(residual[tune]),
            training_adjusted=sqrt(mean(abs2, residual[tune] .- shift)),
            shape_floor=std(residual[tune]; corrected=false))
end

function transfer_fit(fold, variant)
    panel = training_fit_panel(fold.source, variant; hidden_units=4, reference=fold.ref.standardised)
    l2 = variant == "shared_neural" ? TRANSFER_L2 : 0.0
    fit, starts = unrestricted_training_fit(panel, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS, l2_penalty=l2)
    scores = map(panel, fit.locals) do row, nuisance
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("population balance failed")
        sum(exact_training_mass(obs, m, fit) for (obs, m) in zip(row.observations, means))
    end
    isapprox(sum(scores) - l2 * sum(abs2, fit.weights), fit.score; atol=1e-6, rtol=0) ||
        error("training objective replay failed")
    objectives = sort([-s.score for s in starts])
    record = Dict("variant" => variant, "donors" => collect(fold.donors),
        "weather_centre" => vec(fold.ref.centre), "weather_scale" => vec(fold.ref.scale),
        "training_weeks" => length.(getproperty.(panel, :weeks)), "training_scores" => scores,
        "local_parameters" => fit.locals, "weights" => fit.weights, "l2" => l2,
        "dispersion" => something(fit.shape, fit.concentration),
        "objective" => -fit.score, "gradient_maximum" => fit.gradient_maximum,
        "converged" => fit.gradient_maximum <= NULL_REFIT_GRADIENT,
        "best_three_spread" => objectives[3] - objectives[1],
        "starts" => [Dict("objective" => -s.score, "gradient_maximum" => s.gradient_maximum,
                          "iterations" => s.iterations) for s in starts])
    return (; fit, record)
end

# For harmonics the half-weight sensitivity averages the two log forcings
# at a common calendar phase. Weather models already have one source curve.
function target_forcing(row, variant, weights, ref)
    if variant == "no_climate"
        terms = only(training_fit_panel([row], variant)).features
        return [terms' * b for b in eachcol(reshape(weights, 4, 2))]
    end
    design = only(training_fit_panel([row], variant; hidden_units=4, reference=ref.standardised))
    forcing = weather_contribution(design, variant, weights, eachindex(row.days))
    return [forcing, forcing]
end

function transfer_comparisons(row, truth, states, forcings, donors)
    train = findall(r -> r["strict_period"] == "train", row.rows)
    tune = findall(r -> r["strict_period"] == "tune", row.rows)
    length(tune) == 52 || error("incomplete tuning period")
    midpoint = transfer_state(states)
    average = (forcings[1] .+ forcings[2]) ./ 2
    choices = (("equal", midpoint, average), (donors[1], states[1], forcings[1]),
               (donors[2], states[2], forcings[2]))
    return map(choices) do (rule, state, forcing)
        predicted = transfer_totals(row, forcing, state)
        errors = transfer_errors(predicted, truth.totals, train, tune)
        (; location=row.id, rule, errors...)
    end
end

function run_transfer(output, teacher, replicate; regional=nothing)
    dest = joinpath(output, "$teacher-$replicate")
    ispath(dest) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    weather_seed = TRANSFER_SEED + 10replicate
    weather = isnothing(regional) ? illustrative_weather(weather_seed) : Geo.read_weather(regional)
    truth = transfer_truth(weather, teacher)
    diagnostics, comparisons = Dict[], NamedTuple[]
    for (i, target) in enumerate(("japan", "us"))
        seed = weather_seed + i
        fold = transfer_fold(weather, truth, target, seed)
        # Exact donor parameters isolate error due solely to transporting
        # local transmission and opening terms, even with the true curve.
        original = [donor_state(truth[id].nuisance) for id in fold.donors]
        for row in fold.targets
            for result in transfer_comparisons(row, truth[row.id], original,
                                               fill(truth[row.id].forcing, 2), fold.donors)
                push!(comparisons, (; target, variant="true_donors", result...))
            end
        end
        for variant in TRANSFER_VARIANTS
            fit, record = transfer_fit(fold, variant)
            record["observation_seed"] = seed
            record["target"] = target
            push!(diagnostics, record)
            for row in fold.targets
                forcings = target_forcing(row, variant, fit.weights, fold.ref)
                for result in transfer_comparisons(row, truth[row.id], donor_state.(fit.locals),
                                                   forcings, fold.donors)
                    push!(comparisons, (; target, variant, result...))
                end
            end
            println(teacher, " ", replicate, " ", target, " ", variant, " gradient ", fit.gradient_maximum)
            flush(stdout)
        end
    end
    archived = !ispath(joinpath(ROOT, ".git"))
    record = Dict("synthetic" => true, "teacher" => teacher, "replicate" => replicate,
        "commit" => archived ? ENV["RSV_SOURCE_COMMIT"] : Illustration.git_commit(),
        "tracked_changes" => archived || Illustration.git_dirty(), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "script_sha256" => digest(@__FILE__),
        "fixture_sha256" => Dict(f => digest(joinpath(@__DIR__, f)) for f in
            ("synthetic_two_country.jl", "synthetic_linear_promotion.jl", "pilot_recovery_observations.jl")),
        "weather" => isnothing(regional) ? "illustrative" : Geo.REGIONAL_SHA,
        "weather_seed" => isnothing(regional) ? weather_seed : "unused",
        "teacher_weights" => teacher == "linear" ? LINEAR_TRUTH : vec(TRANSFER_NETWORK),
        "teacher_locals" => Dict(id => truth[id].nuisance for id in IDS),
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "teacher_shape" => 15,
        "teacher_concentration" => 350, "sites" => collect(SYNTHETIC_SITES),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "lag_days" => 0, "screen" => "baseline", "history_max" => HISTORY_MAX,
        "history_days" => HISTORY_DAYS, "waning" => WANING, "importation_fraction" => IMPORTATION_FRACTION,
        "threads" => Threads.nthreads(), "optimizer_seed" => SEED, "starts" => NULL_REFIT_STARTS,
        "maximum_iterations" => NULL_REFIT_ITERATIONS, "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "fit_diagnostics" => diagnostics, "started_at_utc" => started, "finished_at_utc" => now(UTC))
    mkpath(dest)
    open(joinpath(dest, "errors.csv"), "w") do io
        csv(io, keys(first(comparisons))...)
        foreach(row -> csv(io, values(row)...), comparisons)
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(dest, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (3, 4) || error("usage: synthetic_country_transfer.jl OUT FIRST LAST [REGIONAL_WEATHER]")
    lo, hi = parse.(Int, ARGS[2:3])
    1 <= lo <= hi || error("invalid draw range")
    BLAS.set_num_threads(1)
    for replicate in lo:hi, teacher in ("linear", "shared_neural")
        run_transfer(ARGS[1], teacher, replicate; regional=get(ARGS, 4, nothing))
    end
end
