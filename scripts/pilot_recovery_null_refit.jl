#!/usr/bin/env julia
# Run with --project=environments/pilot-profile on the fitted pilot scenarios.
include("pilot_tuning_score.jl")

const NULL_REFIT_VARIANTS = ("no_climate", "linear")
const NULL_REFIT_STARTS = 8
const NULL_REFIT_ITERATIONS = 1000
const NULL_REFIT_GRADIENT = 1e-4
const LINEAR_TEACHER_REFITS = ("linear_teacher_ladder", "linear_teacher_neural")

recovery_week_key(week) = (week["location_id"], Date(week["week_start"]),
                           Date(week["week_end"]), week["strict_period"])

function load_null_replicates(scenarios, replicates; teacher_variant="no_climate")
    record = TOML.parsefile(joinpath(scenarios, "run.toml"))
    labels = teacher_variant == "no_climate" ? ("fitted", "japan_reporting_shift") : ("fitted",)
    record["synthetic"] && record["scenario"] in labels &&
        record["source_fit"]["variant"] == teacher_variant ||
        throw(ArgumentError("synthetic scenario does not match the requested generating model"))
    record["japan_law"] == "nb2_offset" && record["pcr_law"] == "beta_binomial" &&
        record["screen"] == "baseline" && record["lag_days"] == 0 &&
        Set(record["locations"]) == Set(IDS) ||
        throw(ArgumentError("expected the provisional four-location design"))
    1 <= first(replicates) <= last(replicates) <= record["replicates"] ||
        throw(ArgumentError("requested replicate numbers are outside the scenario run"))

    content = read(joinpath(scenarios, "weeks.csv"), String)
    bytes2hex(sha256(content)) == record["weeks_sha256"] || error("Synthetic weekly digest disagrees")
    draws = Dict(id => Dict{Tuple{String,Date,Date,String},Tuple{String,Int,Int}}() for id in replicates)
    for week in plain_csv(content)
        id = parse(Int, week["replicate"])
        id in replicates || continue
        key = recovery_week_key(week)
        haskey(draws[id], key) && error("Duplicate synthetic week $key for replicate $id")
        draws[id][key] = (week["denominator_kind"], parse(Int, week["denominator"]),
                          parse(Int, week["count"]))
    end
    return draws, record
end

synthetic_observation(obs::JapanObservation, count) = JapanObservation(count, obs.sites)
synthetic_observation(obs::USObservation, count) = USObservation(PCR, count, obs.denominator)

function synthetic_mass_constant(obs::JapanObservation)
    y = obs.cases
    return observation_loglikelihood(obs, NB2(1.0, JAPAN_SHAPE)) -
        (y * log(1 / JAPAN_SHAPE) - (y + JAPAN_SHAPE) * log1p(1 / JAPAN_SHAPE))
end

synthetic_mass_constant(obs::USObservation) =
    observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)

function substitute_null_observations(panel, draws)
    length(draws) == sum(row -> length(row.rows), panel) || error("Synthetic week count disagrees with pilot design")
    return map(panel) do row
        synthetic_rows = map(row.rows) do week
            key = recovery_week_key(week)
            kind, denominator, count = draws[key]
            kind == week["denominator_kind"] && denominator == parse(Int, week["denominator"]) ||
                error("Synthetic exposure disagrees with pilot design for $key")
            merge(week, Dict("count" => string(count)))
        end
        observations = map(row.observations, synthetic_rows) do obs, week
            synthetic_observation(obs, parse(Int, week["count"]))
        end
        (; row..., rows=synthetic_rows, observations, constants=synthetic_mass_constant.(observations))
    end
end

function recovery_training_row(row)
    train = findall(week -> week["strict_period"] == "train", row.rows)
    isempty(train) && error("Missing training weeks for $(row.id)")
    last_day = maximum(last, row.weeks[train])
    demo = Demography(row.demo.population[1:last_day + 1], row.demo.births[1:last_day])
    return (; row..., days=row.days[1:last_day], demo, features=row.features[:, 1:last_day],
            standardised_weather=row.standardised_weather[:, 1:last_day], rows=row.rows[train],
            weeks=row.weeks[train], observations=row.observations[train], constants=row.constants[train])
end

function weather_contribution(row, variant, weights, indices)
    variant == "no_climate" && return zeros(length(indices))
    coefficients, features = model_features(weights, row.features)
    return features[:, indices]' * coefficients
end

function centered_response_rmse(response, truth)
    return sqrt(mean(abs2, (response .- mean(response)) .- (truth .- mean(truth))))
end

function recovery_teacher(fit_directory, scenario, panel, ref; linear_refit=nothing)
    fit_file = joinpath(fit_directory, "run.toml")
    parameter_file = joinpath(fit_directory, "parameters.toml")
    source = scenario["source_fit"]
    digest(fit_file) == source["run_sha256"] && digest(parameter_file) == source["parameters_sha256"] ||
        throw(ArgumentError("teacher fit files do not match the synthetic scenario"))
    fit = TOML.parsefile(fit_file)
    variant = linear_refit === nothing ? "shared_neural" : "linear"
    fit["variant"] == variant && fit["training_only"] && fit["selected_fit"]["converged"] ||
        throw(ArgumentError("expected a converged training-only $variant teacher"))
    vec(ref.centre) ≈ fit["weather_mean"] && vec(ref.scale) ≈ fit["weather_sd"] ||
        throw(ArgumentError("teacher and refit use different weather scaling"))
    hidden_units, l2_penalty = linear_refit === nothing ?
        (fit["hidden_units"], fit["l2_penalty"]) : (linear_refit.hidden_units, linear_refit.l2_penalty)
    check_neural_settings("shared_neural", hidden_units, l2_penalty)
    parameters = TOML.parsefile(parameter_file)
    weights = parameters["weights"]
    expected_weights = variant == "linear" ? 2 : 4hidden_units
    length(weights) == expected_weights || throw(ArgumentError("teacher weights disagree with its architecture"))
    if variant == "linear"
        all(row -> parameters["locations"][row.id]["weights"] == weights, panel) ||
            throw(ArgumentError("expected common weights across the linear teacher locations"))
    end
    design = training_fit_panel(panel, variant; hidden_units, reference=ref.standardised)
    responses = Dict(row.id => weather_contribution(row, variant, weights,
                     findall(in(Geo.REFERENCE), row.days)) for row in design)
    return (; responses, hidden_units, l2_penalty)
end

function recovery_scores(panel, fit, variant; teacher_responses=nothing)
    return map(panel, fit.locals) do row, nuisance
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
        masses = [exact_training_mass(obs, mean, fit) for (obs, mean) in zip(row.observations, means)]
        train = findall(week -> week["strict_period"] == "train", row.rows)
        tune = findall(week -> week["strict_period"] == "tune", row.rows)
        isempty(tune) && error("Missing tuning weeks for $(row.id)")
        reference = findall(in(Geo.REFERENCE), row.days)
        # Location intercepts can absorb a constant contribution to log transmission.
        response = weather_contribution(row, variant, fit.weights[row.weights], reference)
        metric = teacher_responses === nothing ? (; null_response_sd=std(response; corrected=false)) :
                 (; weather_response_rmse=centered_response_rmse(response, teacher_responses[row.id]))
        (; location_id=row.id, training_weeks=length(train), training_log_likelihood=sum(masses[train]),
           tuning_weeks=length(tune), tuning_log_score=sum(masses[tune]),
           training_weather_days=length(reference), metric...)
    end
end

function run_null_refit(observations, weather, scenarios, output, replicates; configuration=nothing,
                        teacher_directory=nothing, shared_null=nothing, country_mixed=nothing)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    if shared_null !== nothing
        teacher_directory === nothing && country_mixed === nothing ||
            throw(ArgumentError("a shared-neural null refit cannot be combined with a teacher or country-mixed refit"))
        check_neural_settings("shared_neural", shared_null.hidden_units, shared_null.l2_penalty)
    end
    if country_mixed !== nothing
        check_neural_settings("country_mixed_neural", country_mixed.hidden_units, country_mixed.l2_penalty,
                              country_mixed.deviation_l2_penalty)
    end
    config = configuration === nothing ? Dict{String,Any}() : configuration.config
    starts = get(config, "starts", NULL_REFIT_STARTS)
    iterations = get(config, "maximum_iterations", NULL_REFIT_ITERATIONS)
    seed = get(config, "optimizer_seed", SEED)
    history_max = get(config, "history_max", HISTORY_MAX)
    starts > 0 && iterations > 0 || throw(ArgumentError("starts and iterations must be positive"))
    seed >= 0 || throw(ArgumentError("optimizer_seed must be nonnegative"))
    history_max == HISTORY_MAX ||
        throw(ArgumentError("history_max must match the active opening cap ($HISTORY_MAX); check RSV_PROFILE_HISTORY_MAX"))
    started_at = now(UTC)
    commit = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
    mode = get(config, "mode", "")
    linear_refit = mode in LINEAR_TEACHER_REFITS ?
        (; hidden_units=config["hidden_units"], l2_penalty=config["l2_penalty"]) : nothing
    teacher_variant = "no_climate"
    if teacher_directory !== nothing
        teacher_variant = linear_refit === nothing ? "shared_neural" : "linear"
    end
    draws, scenario = load_null_replicates(scenarios, replicates; teacher_variant)
    pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
    weekly_pin = get(scenario, "weekly_sha256", nothing)
    (weekly_pin === nothing || weekly_pin == pins["weekly_panel_sha256"]) && scenario["weather_sha256"] == Geo.REGIONAL_SHA ||
        throw(ArgumentError("scenario does not match the pinned pilot panel and weather"))
    inputs = fit_observations(observations, "baseline", IDS; tuning=true)
    if weekly_pin === nothing
        for key in ("training_observations_sha256", "tuning_observations_sha256")
            get(scenario, key, nothing) == inputs.digests[key] ||
                throw(ArgumentError("scenario and refit $key digests disagree"))
        end
    end
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
    all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel) ||
        throw(ArgumentError("scenario and refit demography digests disagree"))

    teacher = teacher_directory === nothing ? nothing :
        recovery_teacher(teacher_directory, scenario, panel, ref; linear_refit)
    variants, neural_settings = if country_mixed !== nothing
        (("country_mixed_neural",), country_mixed)
    elseif shared_null !== nothing
        (("shared_neural",), shared_null)
    elseif mode == "linear_teacher_neural"
        (("shared_neural",), teacher)
    elseif teacher !== nothing
        ((NULL_REFIT_VARIANTS..., "shared_neural"), teacher)
    else
        (NULL_REFIT_VARIANTS, nothing)
    end
    deviation_l2_penalty = country_mixed === nothing ? 0 : country_mixed.deviation_l2_penalty
    metric = teacher === nothing ? "null_response_sd" : "weather_response_rmse"
    teacher_responses = teacher === nothing ? nothing : teacher.responses
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "recovery"))
        diagnostics = Dict{String,Any}[]
        open(joinpath(result, "locations.csv"), "w") do locations
            csv(locations, "replicate", "variant", "location_id", "training_weeks", "training_log_likelihood",
                "tuning_weeks", "tuning_log_score", "training_weather_days", metric,
                "training_converged", "training_gradient_maximum")
            for replicate in replicates
                synthetic = substitute_null_observations(panel, draws[replicate])
                training_rows = recovery_training_row.(synthetic)
                for variant in variants
                    neural = variant in NEURAL_VARIANTS
                    hidden_units = neural ? neural_settings.hidden_units : nothing
                    l2_penalty = neural ? neural_settings.l2_penalty : 0
                    complete = training_fit_panel(synthetic, variant; hidden_units, reference=ref.standardised)
                    training = training_fit_panel(training_rows, variant; hidden_units, reference=ref.standardised)
                    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                                                         starts, iterations, seed,
                                                         l2_penalty, deviation_l2_penalty)
                    scores = recovery_scores(complete, fit, variant; teacher_responses)
                    converged = fit.gradient_maximum <= NULL_REFIT_GRADIENT
                    for loc in scores
                        csv(locations, replicate, variant, values(loc)..., converged, fit.gradient_maximum)
                    end
                    total = sum(loc -> loc.training_log_likelihood, scores)
                    penalty = fit_penalty(fit.weights, first(training).features, l2_penalty, deviation_l2_penalty)
                    isapprox(total - penalty, fit.score; atol=1e-6, rtol=0) ||
                        error("Fixed-fit replay disagrees with the training objective: $(penalty - total) versus $(-fit.score)")
                    diagnostic = Dict(
                        "replicate" => replicate, "variant" => variant, "objective" => -fit.score,
                        "gradient_maximum" => fit.gradient_maximum, "converged" => converged,
                        "iterations" => fit.iterations,
                        "starts" => [Dict("start" => i, "objective" => -run.score,
                                          "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations)
                                     for (i, run) in enumerate(runs)],
                    )
                    neural_settings === nothing || (diagnostic["penalty"] = penalty)
                    push!(diagnostics, diagnostic)
                    println("Replicate $replicate $variant: training log likelihood $total, maximum gradient $(fit.gradient_maximum)")
                    flush(stdout)
                end
            end
        end
        record = Dict{String,Any}(
            inputs.digests...,
            "synthetic" => true, "scenario" => scenario["scenario"],
            "commit" => commit, "tracked_changes" => tracked_changes,
            "julia" => string(VERSION), "threads" => Threads.nthreads(),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "scenario_run_sha256" => digest(joinpath(scenarios, "run.toml")),
            "scenario_weeks_sha256" => scenario["weeks_sha256"], "scenario_seed" => scenario["seed"],
            "weather_sha256" => scenario["weather_sha256"],
            "observation_input" => observations isa RetainedObservationFiles ? "retained" : "staged_panel",
            "demography_sha256" => scenario["demography_sha256"], "locations" => collect(IDS),
            "screen" => "baseline", "lag_days" => 0, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
            "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
            "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
            "starts" => starts, "optimizer_seed" => seed, "maximum_iterations" => iterations,
            "history_max" => history_max,
            "gradient_tolerance" => NULL_REFIT_GRADIENT, "replicates" => collect(replicates),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC), "fit_diagnostics" => diagnostics,
        )
        if weekly_pin !== nothing
            record["weekly_sha256"] = weekly_pin
        end
        if teacher !== nothing
            record["scenario_commit"] = scenario["commit"]
            record["teacher_fit"] = scenario["source_fit"]
        end
        if neural_settings !== nothing
            record["hidden_units"] = neural_settings.hidden_units
            record["l2_penalty"] = neural_settings.l2_penalty
        end
        if country_mixed !== nothing
            record["deviation_l2_penalty"] = deviation_l2_penalty
        end
        if configuration === nothing
            mode = if length(variants) == 1
                only(variants)
            elseif teacher !== nothing
                "teacher_ladder"
            else
                "simple"
            end
            record["run_configuration"] = Dict{String,Any}("mode" => mode,
                "first_replicate" => first(replicates), "last_replicate" => last(replicates),
                "starts" => starts, "optimizer_seed" => seed, "maximum_iterations" => iterations,
                "history_max" => history_max)
            if length(variants) == 1
                for key in ("hidden_units", "l2_penalty", "deviation_l2_penalty")
                    haskey(record, key) && (record["run_configuration"][key] = record[key])
                end
            end
        else
            record["run_configuration"] = config
            record["run_configuration_sha256"] = configuration.sha256
        end
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

recovery_refit_arguments(args) = recovery_refit_arguments(fit_observation_args(args; tuning=true)...)

function recovery_refit_arguments(observations, remaining)
    args = [observations; remaining]
    teacher_directory = nothing
    shared_null = nothing
    country_mixed = nothing
    if length(args) >= 7 && args[end-1] == "--teacher"
        teacher_directory = args[end]
        args = args[1:end-2]
    end
    if length(args) in 8:9 && args[end-2] == "--shared-null"
        shared_null = (; hidden_units=parse(Int, args[end-1]), l2_penalty=parse(Float64, args[end]))
        args = args[1:end-3]
    elseif length(args) in 9:10 && args[end-3] == "--country-mixed"
        country_mixed = (; hidden_units=parse(Int, args[end-2]), l2_penalty=parse(Float64, args[end-1]),
                          deviation_l2_penalty=parse(Float64, args[end]))
        args = args[1:end-4]
    end
    length(args) in 5:6 ||
        error("usage: pilot_recovery_null_refit.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV} " *
              "WEATHER SCENARIO_DIR NEW_OUTPUT " *
              "FIRST_REPLICATE [LAST_REPLICATE] [--teacher FIT_DIR | --shared-null HIDDEN_UNITS L2_PENALTY | " *
              "--country-mixed HIDDEN_UNITS L2_PENALTY DEVIATION_L2_PENALTY [--teacher FIT_DIR]]")
    first_replicate = parse(Int, args[5])
    last_replicate = length(args) == 6 ? parse(Int, args[6]) : first_replicate
    return (; paths=args[1:4], replicates=first_replicate:last_replicate, teacher_directory, shared_null, country_mixed)
end

function run_configured_null_refit(bundle, weather, scenarios, output, path; teacher_directory=nothing)
    required = (mode=String, first_replicate=Int, last_replicate=Int, starts=Int,
                maximum_iterations=Int, optimizer_seed=Int, history_max=Real)
    optional = (hidden_units=Int, l2_penalty=Real, deviation_l2_penalty=Real)
    configuration = read_pilot_run_config(path, required; optional)
    config = configuration.config
    mode = config["mode"]
    mode in ("simple", "shared_neural", "teacher_ladder", LINEAR_TEACHER_REFITS..., "country_mixed_neural") ||
        throw(ArgumentError("unknown recovery refit mode: $mode"))
    if mode in ("teacher_ladder", LINEAR_TEACHER_REFITS...)
        teacher_directory !== nothing || throw(ArgumentError("$mode mode requires --teacher FIT_DIR"))
    elseif mode != "country_mixed_neural"
        teacher_directory === nothing || throw(ArgumentError("--teacher FIT_DIR requires a teacher refit mode"))
    end
    hidden_units, l2_penalty, deviation_l2_penalty = (get(config, key, nothing) for key in
        ("hidden_units", "l2_penalty", "deviation_l2_penalty"))
    neural_variant = mode in LINEAR_TEACHER_REFITS ? "shared_neural" : mode
    check_neural_settings(neural_variant, hidden_units, l2_penalty, deviation_l2_penalty)
    shared_null = mode == "shared_neural" ? (; hidden_units, l2_penalty) : nothing
    country_mixed = mode == "country_mixed_neural" ? (; hidden_units, l2_penalty, deviation_l2_penalty) : nothing
    first_replicate, last_replicate = config["first_replicate"], config["last_replicate"]
    1 <= first_replicate <= last_replicate || throw(ArgumentError("invalid configured replicate range"))
    return run_null_refit(bundle, weather, scenarios, output, first_replicate:last_replicate;
                          configuration, teacher_directory, shared_null, country_mixed)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    observations, args = fit_observation_args(ARGS; tuning=true)
    if length(args) >= 4 && args[4] == "--config"
        length(args) == 5 || (length(args) == 7 && args[6] == "--teacher") ||
            error("usage: pilot_recovery_null_refit.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV} " *
                  "WEATHER SCENARIO_DIR NEW_OUTPUT " *
                  "--config RUN.toml [--teacher FIT_DIR]")
        teacher_directory = length(args) == 7 ? args[7] : nothing
        run_configured_null_refit(observations, args[1:3]..., args[5]; teacher_directory)
    else
        options = recovery_refit_arguments(observations, args)
        run_null_refit(options.paths..., options.replicates;
                       options.teacher_directory, options.shared_null, options.country_mixed)
    end
end
