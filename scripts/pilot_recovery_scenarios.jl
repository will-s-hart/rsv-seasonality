#!/usr/bin/env julia
# Generate synthetic training and tuning observations from a saved pilot fit.
include("pilot_tuning_score.jl")
include("pilot_recovery_observations.jl")
using .PilotRecoveryObservations: draw_pilot_recovery_observations, REPORTING_SHIFT_START,
                                  REPORTING_SHIFT_MULTIPLIER, PCR_ODDS_SHIFT_MULTIPLIER

function fitted_recovery_design(panel, parameters, fit_record)
    return mapreduce(vcat, panel) do row
        prediction = fixed_fit_predictions(row, parameters, fit_record)
        map(row.rows, row.observations, prediction.means) do week, obs, expected_reports
            if obs isa JapanObservation
                exposure = obs.sites
                expected = expected_reports
            else
                exposure = obs.denominator
                expected = conditional_test_positivity(expected_reports, exposure.tests)
            end
            return (; location_id=row.id, week_start=Date(week["week_start"]), exposure, expected)
        end
    end
end

function write_recovery_weeks(path, draws)
    return open(path, "w") do io
        csv(io, "replicate", "location_id", "week_start", "week_end", "strict_period",
            "denominator_kind", "denominator", "count")
        for (replicate, weeks) in enumerate(draws), week in weeks
            obs = week.observation
            if obs isa JapanObservation
                denominator_kind, denominator, count = "paediatric_sentinel_sites", obs.sites.network_sites, obs.cases
            else
                denominator_kind, denominator, count = "reported_tests", obs.denominator.tests, obs.positives
            end
            csv(io, replicate, week.location_id, week.week_start, week.week_end, week.strict_period,
                denominator_kind, denominator, count)
        end
    end
end

function run_pilot_recovery_scenario(observations, weather, fit_directory, output, scenario, seed;
                                     replicates=10, configuration=nothing)
    scenario in ("fitted", "japan_reporting_shift", "us_pcr_odds_shift") ||
        throw(ArgumentError("unknown recovery scenario: $scenario"))
    seed >= 0 || throw(ArgumentError("seed must be nonnegative"))
    replicates > 0 || throw(ArgumentError("replicates must be positive"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    (; fit_record, parameters) = read_pilot_tuning_fit(fit_directory)
    us_shift = scenario == "us_pcr_odds_shift"
    us_shift && fit_record["variant"] != "no_climate" &&
        throw(ArgumentError("the US PCR odds shift requires a no-climate generating fit"))
    if configuration !== nothing
        for (configured, recorded) in (("source_variant", "variant"),
                                       ("source_hidden_units", "hidden_units"),
                                       ("source_l2_penalty", "l2_penalty"))
            if haskey(configuration.config, configured) &&
               configuration.config[configured] != get(fit_record, recorded, nothing)
                throw(ArgumentError("configured $configured does not match the generating fit"))
            end
        end
        Set(fit_record["locations"]) == Set(IDS) && fit_record["lag_days"] == 0 ||
            throw(ArgumentError("configured recovery requires the four pilot locations and zero weather lag"))
        if fit_record["variant"] == "shared_neural"
            selected = get(fit_record, "selected_fit", Dict())
            gradient = get(selected, "gradient_maximum", nothing)
            get(selected, "converged", false) === true && gradient isa Real &&
                !(gradient isa Bool) && 0 <= gradient <= 1e-4 ||
                throw(ArgumentError("configured recovery requires a converged shared-neural teacher with maximum absolute gradient at most 1e-4"))
        end
    end
    fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial" ||
        throw(ArgumentError("recovery scenarios require a fit with the provisional observation laws"))
    (; panel, observation_digests) = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    design = fitted_recovery_design(panel, parameters, fit_record)
    japan_shift = scenario == "japan_reporting_shift"
    japan_shape = get(parameters, "japan_nb2_shape", nothing)
    pcr_concentration = get(parameters, "pcr_concentration", nothing)
    draws = draw_pilot_recovery_observations(seed, design; japan_shape, pcr_concentration, replicates,
                                           japan_reporting_shift=japan_shift, us_pcr_odds_shift=us_shift)
    source_fit = Dict(key => fit_record[key] for key in
                      ("commit", "tracked_changes", "variant", "seed", "starts", "selected_fit", "start_diagnostics"))
    source_fit["run_sha256"] = digest(joinpath(fit_directory, "run.toml"))
    source_fit["parameters_sha256"] = digest(joinpath(fit_directory, "parameters.toml"))
    run = Dict{String,Any}(
        observation_digests...,
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "synthetic" => true, "scenario" => scenario, "seed" => seed, "replicates" => replicates,
        "weeks_per_replicate" => length(design), "source_fit" => source_fit,
        "tuning_bounds" => [string(first(TUNING_PERIOD)), string(last(TUNING_PERIOD))],
        "started_at_utc" => started_at,
    )
    for key in ("training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law",
                "weather_sha256", "demography_sha256")
        run[key] = fit_record[key]
    end
    japan_shape !== nothing && (run["japan_nb2_shape"] = japan_shape)
    pcr_concentration !== nothing && (run["pcr_concentration"] = pcr_concentration)
    if japan_shift
        run["japan_reporting_shift"] = Dict("first_week_start" => string(REPORTING_SHIFT_START),
                                           "mean_multiplier" => REPORTING_SHIFT_MULTIPLIER)
    end
    if us_shift
        run["us_pcr_odds_shift"] = Dict("first_week_start" => string(REPORTING_SHIFT_START),
                                       "odds_multiplier" => PCR_ODDS_SHIFT_MULTIPLIER)
    end
    if configuration === nothing
        run["run_configuration"] = Dict("scenario" => scenario, "source_variant" => fit_record["variant"],
                                        "seed" => seed, "replicates" => replicates)
    else
        run["run_configuration"] = configuration.config
        run["run_configuration_sha256"] = configuration.sha256
    end
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "recovery"))
        weeks_file = joinpath(result, "weeks.csv")
        write_recovery_weeks(weeks_file, draws)
        run["weeks_sha256"] = digest(weeks_file)
        run["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, run; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return dest
end

function run_configured_recovery_scenario(observations, weather, fit_directory, output, path)
    configuration = read_pilot_run_config(path, (scenario=String, source_variant=String, seed=Int, replicates=Int);
                                         optional=(source_hidden_units=Int, source_l2_penalty=Real))
    config = configuration.config
    return run_pilot_recovery_scenario(observations, weather, fit_directory, output, config["scenario"], config["seed"];
                                       replicates=config["replicates"], configuration)
end

if abspath(PROGRAM_FILE) == @__FILE__
    observations, args = fit_observation_args(ARGS; tuning=true)
    if length(args) == 5 && args[4] == "--config"
        run_configured_recovery_scenario(observations, args[1:3]..., args[5])
    else
        length(args) in 5:6 && args[4] != "--config" || error(
            "usage: pilot_recovery_scenarios.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV} " *
            "WEATHER FIT_DIR NEW_OUTPUT " *
            "{--config RUN.toml | SCENARIO SEED [REPLICATES]}")
        replicates = length(args) == 6 ? parse(Int, args[6]) : 10
        run_pilot_recovery_scenario(observations, args[1:4]..., parse(Int, args[5]); replicates)
    end
end
