using Test

include(joinpath(@__DIR__, "..", "scripts", "pilot_recovery_null_refit.jl"))

@testset "Harmonic null observation replacement and tuning split" begin
    days = Date(2016, 12, 25):Day(1):Date(2017, 1, 14)
    weeks = [1:7, 8:14, 15:21]
    tests = ReportedTests(PCR, 100)
    weather = [sin(i * j / 20) for i in 1:2, j in eachindex(days)]
    rows = [Dict("location_id" => "hhs1", "week_start" => string(days[first(week)]),
                 "week_end" => string(days[last(week)]), "strict_period" => (i == 1 ? "train" : "tune"),
                 "denominator_kind" => "reported_tests", "denominator" => "100", "count" => "80")
            for (i, week) in enumerate(weeks)]
    original = (; id="hhs1", days, weeks, rows, standardised_weather=weather,
                 demo=constant_demography(1000, length(days)), observations=fill(USObservation(PCR, 80, tests), 3),
                 constants=fill(-1.0, 3))
    draws = Dict(recovery_week_key(row) => ("reported_tests", 100, n)
                 for (row, n) in zip(rows, (2, 11, 20)))
    panel = training_fit_panel(substitute_null_observations([original], draws), "linear")
    training = recovery_training_row(only(panel))
    @test only(training.observations).positives == 2
    @test training.demo.population == fill(1000, 8)
    @test length(training.days) == size(training.features, 2) == 7
    @test training.constants ≈ [log(100 * 99 / 2)]
    @test panel[1].rows[2]["count"] == "11"
    @test original.rows[2]["count"] == "80"
    @test original.observations[1].positives == 80

    bad_draws = merge(draws, Dict(recovery_week_key(rows[1]) => ("reported_tests", 101, 2)))
    @test_throws ErrorException substitute_null_observations([original], bad_draws)
    bad_draws = merge(draws, Dict(recovery_week_key(rows[1]) => ("reported_tests", 100, 101)))
    @test_throws ArgumentError substitute_null_observations([original], bad_draws)

    fit = (; weights=[0.1, 0.2], locals=[[log(1.3), 0.5, log(1e-4), -3.0]], shape=nothing, concentration=100.0)
    score = only(recovery_scores(panel, fit, "linear"))
    fit_means, _ = fit_expected_reports(training, fit.weights, only(fit.locals), true)
    @test score.training_weeks == 1 && score.tuning_weeks == 2
    @test score.training_log_likelihood == exact_training_mass(only(training.observations), only(fit_means), fit)
    @test score.training_weather_days == 7
    @test score.null_response_sd ≈ std(vec(fit.weights' * weather[:, 1:7]); corrected=false)
    @test only(recovery_scores(panel, fit, "no_climate")).null_response_sd == 0.0

    # Change only tuning draws. The neural training panel and its loss are invariant.
    changed_tuning = merge(draws, Dict(recovery_week_key(rows[2]) => ("reported_tests", 100, 21)))
    refit_training = map((draws, changed_tuning)) do draw
        synthetic = only(substitute_null_observations([merge(original, (; features=weather))], draw))
        return only(training_fit_panel([recovery_training_row(synthetic)], "shared_neural";
                                       hidden_units=2, reference=weather[:, 1:7]))
    end
    @test all(row -> length(row.observations) == 1 && length(row.days) == 7, refit_training)
    @test all(row -> row.features.weather == weather[:, 1:7] && row.features.reference == weather[:, 1:7],
              refit_training)
    neural_fit = merge(fit, (; weights=[0.3, 0.2, 0.1, -0.2, 0.0, 0.2, 1.0, -0.4]))
    @test training_objective([refit_training[1]], neural_fit, true; l2_penalty=1) ==
          training_objective([refit_training[2]], neural_fit, true; l2_penalty=1)

    neural = training_fit_panel([original], "shared_neural"; hidden_units=2, reference=weather[:, 1:7])
    known = climate_response(reshape(neural_fit.weights, 2, 4), weather[:, 1:7], weather[:, 1:7])
    truth = Dict("hhs1" => known .+ 1.0)
    @test only(recovery_scores(neural, neural_fit, "shared_neural")).null_response_sd ≈ std(known; corrected=false)
    @test only(recovery_scores(neural, neural_fit, "shared_neural"; teacher_responses=truth)).weather_response_rmse ≈ 0 atol=1e-12
    @test only(recovery_scores(panel, fit, "no_climate"; teacher_responses=truth)).weather_response_rmse ≈ std(known; corrected=false)
end

@testset "Shared-neural null refit arguments" begin
    paths = ["bundle", "weather", "scenario", "output"]
    original = recovery_refit_arguments([paths; "1"])
    @test original.replicates == 1:1 && original.shared_null === nothing && original.teacher_directory === nothing
    teacher = recovery_refit_arguments([paths; "2"; "3"; "--teacher"; "fit"])
    @test teacher.replicates == 2:3 && teacher.shared_null === nothing && teacher.teacher_directory == "fit"
    candidate = recovery_refit_arguments([paths; "1"; "3"; "--shared-null"; "4"; "0.1"])
    @test candidate.paths == paths && candidate.replicates == 1:3 && candidate.teacher_directory === nothing
    @test candidate.shared_null == (; hidden_units=4, l2_penalty=0.1)
    @test_throws ErrorException recovery_refit_arguments([paths; "1"; "--teacher"; "fit"; "--shared-null"; "4"; "0.1"])

    mktempdir() do scratch
        output = joinpath(scratch, "new-output")
        @test_throws ArgumentError run_null_refit("bundle", "weather", "scenario", output, 1:1;
                                                  teacher_directory="fit", shared_null=candidate.shared_null)
        @test_throws ArgumentError run_null_refit("bundle", "weather", "scenario", output, 1:1;
                                                  shared_null=(; hidden_units=1, l2_penalty=0.1))
    end
end

@testset "Retained recovery refit inputs" begin
    option = recovery_refit_arguments(["--retained-observations", "demo", "training", "tuning",
        "weather", "scenario", "output", "10", "--country-mixed", "4", "0.1", "0.4"])
    observations = first(option.paths)
    @test observations isa RetainedObservationFiles
    @test (observations.demography, observations.training, observations.tuning) == ("demo", "training", "tuning")
    @test option.paths[2:end] == ["weather", "scenario", "output"]
    @test option.replicates == 10:10
    @test option.country_mixed == (; hidden_units=4, l2_penalty=0.1, deviation_l2_penalty=0.4)
    @test_throws ArgumentError recovery_refit_arguments(["--retained-observations", "demo", "training"])
end

@testset "Country-mixed recovery" begin
    paths = ["bundle", "weather", "scenario", "output"]
    flags = ["--country-mixed", "2", "0.25", "0.75"]
    null_options = recovery_refit_arguments([paths; "1"; flags])
    teacher_options = recovery_refit_arguments([paths; "2"; "4"; flags; "--teacher"; "fit"])
    settings = (; hidden_units=2, l2_penalty=0.25, deviation_l2_penalty=0.75)
    @test null_options.paths == paths && null_options.replicates == 1:1
    @test null_options.country_mixed == settings && null_options.teacher_directory === nothing
    @test teacher_options.country_mixed == settings && teacher_options.teacher_directory == "fit"
    @test teacher_options.replicates == 2:4 && teacher_options.shared_null === nothing
    @test_throws ErrorException recovery_refit_arguments([paths; "1"; flags[1:3]])
    mktempdir() do scratch
        output = joinpath(scratch, "output")
        @test_throws ArgumentError run_null_refit("bundle", "weather", "scenario", output, 1:1;
            shared_null=(; hidden_units=2, l2_penalty=0.25), country_mixed=settings)
        @test_throws ArgumentError run_null_refit("bundle", "weather", "scenario", output, 1:1;
            country_mixed=merge(settings, (; deviation_l2_penalty=0.25)))
    end

    japan = JapanObservation(7, SentinelSites(10, ReportingUnknown))
    us = USObservation(PCR, 7, ReportedTests(PCR, 100))
    weather = [sin(i * day / 10) for i in 1:2, day in 1:21]
    reference = weather[:, 1:7]
    raw = map((("JP-01", Date(2016, 12, 19), 15:21, japan),
               ("hhs1", Date(2016, 12, 25), 8:14, us))) do (id, start, tune, observation)
        (; id, days=start:Day(1):(start + Day(20)), weeks=[1:7, tune], features=weather,
           rows=[Dict("strict_period" => period) for period in ("train", "tune")],
           demo=constant_demography(1000, 21), standardised_weather=weather,
           observations=fill(observation, 2), constants=fill(synthetic_mass_constant(observation), 2))
    end
    panel = training_fit_panel(raw, "country_mixed_neural"; settings.hidden_units, reference)
    training = training_fit_panel(recovery_training_row.(raw), "country_mixed_neural";
                                  settings.hidden_units, reference)
    weights = [0.3, 0.2, 0.1, -0.2, 0.0, 0.2, 1.0, -0.4, 0.2, -0.5]
    fit = (; weights, locals=fill([log(1.3), 0.5, log(1e-4), -3.0], 2),
           shape=8.0, concentration=100.0)
    null_scores = recovery_scores(panel, fit, "country_mixed_neural")
    common = reshape(weights[1:8], 2, 4)
    shared_truth = Dict(map(panel) do row
        indices = findall(in(Geo.REFERENCE), row.days)
        row.id => climate_response(common, weather[:, indices], reference)
    end)
    teacher_scores = recovery_scores(panel, fit, "country_mixed_neural"; teacher_responses=shared_truth)
    for (row, sign, null_score, teacher_score) in zip(panel, (1, -1), null_scores, teacher_scores)
        indices = findall(in(Geo.REFERENCE), row.days)
        signed = copy(common)
        signed[:, 4] .+= sign .* weights[9:10]
        expected = climate_response(signed, weather[:, indices], reference)
        @test weather_contribution(row, "country_mixed_neural", weights, indices) ≈ expected
        @test null_score.null_response_sd ≈ std(expected; corrected=false)
        @test teacher_score.weather_response_rmse ≈ std(expected .- shared_truth[row.id]; corrected=false)
        @test teacher_score.training_weeks == teacher_score.tuning_weeks == 1
    end
    penalty = settings.l2_penalty * sum(abs2, weights[1:8]) +
              settings.deviation_l2_penalty * sum(abs2, weights[9:10])
    @test fit_penalty(weights, first(training).features, settings.l2_penalty, settings.deviation_l2_penalty) ≈ penalty
    @test training_objective(training, fit, true; settings.l2_penalty, settings.deviation_l2_penalty) ≈
          penalty - sum(score.training_log_likelihood for score in null_scores)
end

@testset "Harmonic null and reporting-shift scenario inputs" begin
    mktempdir() do scenario_dir
        weeks = joinpath(scenario_dir, "weeks.csv")
        write(weeks, "replicate,location_id,week_start,week_end,strict_period,denominator_kind,denominator,count\n" *
                     "1,hhs1,2017-01-01,2017-01-07,tune,reported_tests,100,10\n")
        record = Dict{String,Any}(
            "synthetic" => true, "source_fit" => Dict("variant" => "no_climate"),
            "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "screen" => "baseline",
            "lag_days" => 0, "locations" => collect(IDS), "replicates" => 1, "weeks_sha256" => digest(weeks),
        )
        for label in ("fitted", "japan_reporting_shift")
            record["scenario"] = label
            open(io -> TOML.print(io, record), joinpath(scenario_dir, "run.toml"), "w")
            draws, source = load_null_replicates(scenario_dir, 1:1)
            @test source["scenario"] == label
            @test draws[1][("hhs1", Date(2017, 1, 1), Date(2017, 1, 7), "tune")] ==
                ("reported_tests", 100, 10)
        end
        record["source_fit"]["variant"] = "shared_neural"
        open(io -> TOML.print(io, record), joinpath(scenario_dir, "run.toml"), "w")
        @test_throws ArgumentError load_null_replicates(scenario_dir, 1:1; teacher_variant="shared_neural")
        record["scenario"] = "fitted"
        open(io -> TOML.print(io, record), joinpath(scenario_dir, "run.toml"), "w")
        @test_throws ArgumentError load_null_replicates(scenario_dir, 1:1)
        _, source = load_null_replicates(scenario_dir, 1:1; teacher_variant="shared_neural")
        @test source["source_fit"]["variant"] == "shared_neural"

        record["source_fit"]["variant"] = "no_climate"
        record["weekly_sha256"] = "wrong-panel-pin"
        record["weather_sha256"] = Geo.REGIONAL_SHA
        open(io -> TOML.print(io, record), joinpath(scenario_dir, "run.toml"), "w")
        retained = RetainedObservationFiles("unopened-demo", "unopened-training", "unopened-tuning")
        output = joinpath(scenario_dir, "new-output")
        @test_throws ArgumentError("scenario does not match the pinned pilot panel and weather") run_null_refit(
            retained, "unopened-weather", scenario_dir, output, 1:1)
        @test !ispath(output)
    end
end

struct RecoveryConfigFixture{P,R}
    panel::P
    reference::R
    digests::Dict{String,String}
end

fit_observations(fixture::RecoveryConfigFixture, screen, locations; tuning) = (; fixture.digests)
Geo.read_weather(fixture::RecoveryConfigFixture) = fixture
build_pilot_panel(inputs, fixture::RecoveryConfigFixture, lag, locations; tuning) = (fixture.panel, fixture.reference)

@testset "Configured synthetic recovery refit" begin
    days = Date(2016, 12, 18):Day(1):Date(2017, 1, 15)
    weather = [sin(i * day / 10) for i in 1:2, day in eachindex(days)]
    reference = (; standardised=weather[:, days .<= last(Geo.REFERENCE)], centre=[0.0, 0.0], scale=[1.0, 1.0])
    panel = map(IDS) do id
        japan = Geo.is_japan(id)
        obs = japan ? JapanObservation(7, SentinelSites(30, ReportingUnknown)) :
              USObservation(PCR, 7, ReportedTests(PCR, 100))
        weeks = japan ? (2:8, 16:22) : (8:14, 15:21)
        denominator_kind = japan ? "paediatric_sentinel_sites" : "reported_tests"
        denominator = japan ? 30 : 100
        rows = [Dict("location_id" => id, "week_start" => string(days[first(week)]),
                     "week_end" => string(days[last(week)]), "strict_period" => period,
                     "denominator_kind" => denominator_kind, "denominator" => string(denominator), "count" => "7")
                for (week, period) in zip(weeks, ("train", "tune"))]
        (; id, days, rows, weeks=collect(weeks), features=weather, standardised_weather=weather,
           demo=constant_demography(100_000, length(days)), observations=fill(obs, 2),
           constants=fill(synthetic_mass_constant(obs), 2), demography_sha256="fixture-demography")
    end
    mktempdir() do directory
        digests = Dict("training_observations_sha256" => "fixture-training", "tuning_observations_sha256" => "fixture-tuning")
        fixture = RecoveryConfigFixture(panel, reference, digests)
        pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
        weeks = joinpath(directory, "weeks.csv")
        open(weeks, "w") do io
            fields = ("location_id", "week_start", "week_end", "strict_period", "denominator_kind", "denominator", "count")
            csv(io, "replicate", fields...)
            for row in panel, week in row.rows
                csv(io, 1, (week[field] for field in fields)...)
            end
        end
        source = Dict("synthetic" => true, "source_fit" => Dict("variant" => "no_climate"),
                      "scenario" => "fitted", "seed" => 202612141, "replicates" => 1,
                      "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "screen" => "baseline",
                      "lag_days" => 0, "locations" => collect(IDS), "weeks_sha256" => digest(weeks),
                      "weekly_sha256" => pins["weekly_panel_sha256"], "weather_sha256" => Geo.REGIONAL_SHA,
                      "demography_sha256" => Dict(id => "fixture-demography" for id in IDS))
        source_path = joinpath(directory, "run.toml")
        open(io -> TOML.print(io, source), source_path, "w")
        config = Dict("mode" => "shared_neural", "hidden_units" => 2, "l2_penalty" => 1,
                      "first_replicate" => 1, "last_replicate" => 1, "optimizer_seed" => 707,
                      "starts" => 1, "maximum_iterations" => 5, "history_max" => HISTORY_MAX)
        path, output = joinpath.(directory, ("refit.toml", "configured"))
        open(io -> TOML.print(io, config), path, "w")
        run_configured_null_refit(fixture, fixture, directory, output, path)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["run_configuration"] == config
        @test record["run_configuration_sha256"] == digest(path)
        @test record["optimizer_seed"] == 707 && record["maximum_iterations"] == 5
        @test record["replicates"] == [1] && record["starts"] == 1
        @test record["weekly_sha256"] == pins["weekly_panel_sha256"]
        @test length(only(record["fit_diagnostics"])["starts"]) == 1
        @test length(readlines(joinpath(output, "locations.csv"))) == 5

        delete!(source, "weekly_sha256")
        merge!(source, digests)
        open(io -> TOML.print(io, source), source_path, "w")
        mixed = merge(config, Dict("mode" => "country_mixed_neural", "deviation_l2_penalty" => 2))
        open(io -> TOML.print(io, mixed), path, "w")
        run_configured_null_refit(fixture, fixture, directory, output * "-mixed", path)
        mixed_record = TOML.parsefile(joinpath(output * "-mixed", "run.toml"))
        @test mixed_record["run_configuration"] == mixed
        @test mixed_record["run_configuration_sha256"] == digest(path)
        @test all(mixed_record[key] == value for (key, value) in digests)
        @test !haskey(mixed_record, "weekly_sha256")
        @test only(mixed_record["fit_diagnostics"])["variant"] == "country_mixed_neural"
        @test mixed_record["deviation_l2_penalty"] == 2

        for key in keys(digests)
            changed = merge(source, Dict(key => "different-export"))
            open(io -> TOML.print(io, changed), source_path, "w")
            @test_throws ArgumentError("scenario and refit $key digests disagree") run_configured_null_refit(
                fixture, fixture, directory, output * "-invalid-digest", path)
            @test !ispath(output * "-invalid-digest")
        end
        open(io -> TOML.print(io, source), source_path, "w")

        for changed in (Dict("mode" => "teacher_ladder"), Dict("last_replicate" => 0), Dict("starts" => true),
                        Dict("history_max" => 0.005), Dict("l2_penalty" => -1), Dict("extra" => "value"))
            open(io -> TOML.print(io, merge(config, changed)), path, "w")
            @test_throws ArgumentError run_configured_null_refit(fixture, fixture, directory, output * "-invalid", path)
            @test !ispath(output * "-invalid")
        end

        teacher_fit = mkpath(joinpath(directory, "linear-teacher"))
        teacher_run_path, parameters_path = joinpath.(teacher_fit, ("run.toml", "parameters.toml"))
        open(teacher_run_path, "w") do io
            TOML.print(io, Dict("variant" => "linear", "training_only" => true,
                "selected_fit" => Dict("converged" => true),
                "weather_mean" => reference.centre, "weather_sd" => reference.scale))
        end
        weights = [0.2, -0.1]
        open(parameters_path, "w") do io
            TOML.print(io, Dict("weights" => weights,
                "locations" => Dict(id => Dict("weights" => weights) for id in IDS)))
        end
        source["source_fit"] = Dict("variant" => "linear", "run_sha256" => digest(teacher_run_path),
            "parameters_sha256" => digest(parameters_path))
        source["commit"] = "fixture-commit"
        open(io -> TOML.print(io, source), source_path, "w")
        linear_ladder = merge(config, Dict("mode" => "linear_teacher_ladder"))
        open(io -> TOML.print(io, linear_ladder), path, "w")
        @test_throws ArgumentError run_configured_null_refit(fixture, fixture, directory, output * "-no-teacher", path)
        fitted_responses = recovery_teacher(teacher_fit, source, panel, reference;
            linear_refit=(; hidden_units=2, l2_penalty=1)).responses
        context = findall(in(Geo.REFERENCE), days)
        expected_response = weather[:, context]' * weights
        @test all(response -> response ≈ expected_response, values(fitted_responses))
        linear_output = output * "-linear-teacher"
        run_configured_null_refit(fixture, fixture, directory, linear_output, path; teacher_directory=teacher_fit)
        linear_record = TOML.parsefile(joinpath(linear_output, "run.toml"))
        @test linear_record["teacher_fit"]["variant"] == "linear"
        @test linear_record["run_configuration"] == linear_ladder
        @test [row["variant"] for row in linear_record["fit_diagnostics"]] ==
              ["no_climate", "linear", "shared_neural"]
        rows = plain_csv(read(joinpath(linear_output, "locations.csv"), String))
        @test length(rows) == 12 && all(row -> haskey(row, "weather_response_rmse"), rows)
        linear_neural = merge(linear_ladder, Dict("mode" => "linear_teacher_neural"))
        open(io -> TOML.print(io, linear_neural), path, "w")
        neural_output = output * "-linear-teacher-neural"
        @test_throws ArgumentError run_configured_null_refit(fixture, fixture, directory, neural_output, path)
        run_configured_null_refit(fixture, fixture, directory, neural_output, path; teacher_directory=teacher_fit)
        neural_record = TOML.parsefile(joinpath(neural_output, "run.toml"))
        @test neural_record["run_configuration"] == linear_neural
        @test neural_record["fit_diagnostics"] == linear_record["fit_diagnostics"][end:end]
        neural_rows = plain_csv(read(joinpath(neural_output, "locations.csv"), String))
        @test neural_rows == filter(row -> row["variant"] == "shared_neural", rows)
        altered = merge(source, Dict("source_fit" => merge(source["source_fit"], Dict("run_sha256" => "wrong"))))
        @test_throws ArgumentError recovery_teacher(teacher_fit, altered, panel, reference;
            linear_refit=(; hidden_units=2, l2_penalty=1))
    end
end
