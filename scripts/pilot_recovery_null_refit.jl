#!/usr/bin/env julia
# Run with --project=environments/pilot-profile on the fitted harmonic null scenarios.
include("pilot_tuning_score.jl")

const NULL_REFIT_VARIANTS = ("no_climate", "linear")
const NULL_REFIT_STARTS = 8
const NULL_REFIT_ITERATIONS = 1000
const NULL_REFIT_GRADIENT = 1e-4

recovery_week_key(week) = (week["location_id"], Date(week["week_start"]),
                           Date(week["week_end"]), week["strict_period"])

function load_null_replicates(scenarios, replicates)
    record = TOML.parsefile(joinpath(scenarios, "run.toml"))
    record["synthetic"] && record["scenario"] in ("fitted", "japan_reporting_shift") &&
        record["source_fit"]["variant"] == "no_climate" ||
        throw(ArgumentError("expected replicates from the fitted harmonic null"))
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

function recovery_scores(panel, fit, variant)
    return map(panel, fit.locals) do row, nuisance
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
        masses = [exact_training_mass(obs, mean, fit) for (obs, mean) in zip(row.observations, means)]
        train = findall(week -> week["strict_period"] == "train", row.rows)
        tune = findall(week -> week["strict_period"] == "tune", row.rows)
        isempty(tune) && error("Missing tuning weeks for $(row.id)")
        reference = findall(in(Geo.REFERENCE), row.days)
        # A location intercept can absorb a constant climate response. Measure
        # the fitted variation about that location's training-weather mean.
        response_sd = if variant == "linear"
            response = row.standardised_weather[:, reference]' * fit.weights[row.weights]
            std(response; corrected=false)
        else
            0.0
        end
        (; location_id=row.id, training_weeks=length(train), training_log_likelihood=sum(masses[train]),
           tuning_weeks=length(tune), tuning_log_score=sum(masses[tune]),
           training_weather_days=length(reference), null_response_sd=response_sd)
    end
end

function run_null_refit(bundle, weather, scenarios, output, replicates)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    commit = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
    draws, scenario = load_null_replicates(scenarios, replicates)
    panel, ref, _ = load_panel(bundle, weather, "baseline", 0; tuning=true)
    (scenario["weekly_sha256"] == digest(joinpath(bundle, "weekly.csv")) &&
     scenario["weather_sha256"] == Geo.REGIONAL_SHA &&
     all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)) ||
        error("Scenario and refit do not use the same pilot inputs")

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "recovery"))
        diagnostics = Dict{String,Any}[]
        open(joinpath(result, "locations.csv"), "w") do locations
            csv(locations, "replicate", "variant", "location_id", "training_weeks", "training_log_likelihood",
                "tuning_weeks", "tuning_log_score", "training_weather_days", "null_response_sd",
                "training_converged", "training_gradient_maximum")
            for replicate in replicates
                synthetic = substitute_null_observations(panel, draws[replicate])
                for variant in NULL_REFIT_VARIANTS
                    complete = training_fit_panel(synthetic, variant)
                    training = recovery_training_row.(complete)
                    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                                                         starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS)
                    scores = recovery_scores(complete, fit, variant)
                    converged = fit.gradient_maximum <= NULL_REFIT_GRADIENT
                    for loc in scores
                        csv(locations, replicate, variant, values(loc)..., converged, fit.gradient_maximum)
                    end
                    total = sum(loc -> loc.training_log_likelihood, scores)
                    isapprox(total, fit.score; atol=1e-6, rtol=0) ||
                        error("Fixed-fit replay disagrees with the training likelihood: $total versus $(fit.score)")
                    push!(diagnostics, Dict(
                        "replicate" => replicate, "variant" => variant, "objective" => -fit.score,
                        "gradient_maximum" => fit.gradient_maximum, "converged" => converged,
                        "iterations" => fit.iterations,
                        "starts" => [Dict("start" => i, "objective" => -run.score,
                                          "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations)
                                     for (i, run) in enumerate(runs)],
                    ))
                    println("Replicate $replicate $variant: training log likelihood $total, maximum gradient $(fit.gradient_maximum)")
                    flush(stdout)
                end
            end
        end
        record = Dict{String,Any}(
            "synthetic" => true, "scenario" => scenario["scenario"],
            "commit" => commit, "tracked_changes" => tracked_changes,
            "julia" => string(VERSION), "threads" => Threads.nthreads(),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "scenario_run_sha256" => digest(joinpath(scenarios, "run.toml")),
            "scenario_weeks_sha256" => scenario["weeks_sha256"], "scenario_seed" => scenario["seed"],
            "weather_sha256" => scenario["weather_sha256"], "weekly_sha256" => scenario["weekly_sha256"],
            "demography_sha256" => scenario["demography_sha256"], "locations" => collect(IDS),
            "screen" => "baseline", "lag_days" => 0, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
            "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
            "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
            "starts" => NULL_REFIT_STARTS, "optimizer_seed" => SEED, "maximum_iterations" => NULL_REFIT_ITERATIONS,
            "gradient_tolerance" => NULL_REFIT_GRADIENT, "replicates" => collect(replicates),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC), "fit_diagnostics" => diagnostics,
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    5 <= length(ARGS) <= 6 ||
        error("usage: pilot_recovery_null_refit.jl BUNDLE WEATHER SCENARIO_DIR NEW_OUTPUT FIRST_REPLICATE [LAST_REPLICATE]")
    first_replicate = parse(Int, ARGS[5])
    last_replicate = length(ARGS) == 6 ? parse(Int, ARGS[6]) : first_replicate
    run_null_refit(ARGS[1:4]..., first_replicate:last_replicate)
end
