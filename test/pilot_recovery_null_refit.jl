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
    end
end

struct RecoveryConfigFixture{P,R}
    directory::String
    panel::P
    reference::R
end

Base.joinpath(fixture::RecoveryConfigFixture, file) = joinpath(fixture.directory, file)
load_panel(fixture::RecoveryConfigFixture, weather, screen, lag; tuning) =
    (fixture.panel, fixture.reference, nothing)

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
        fixture = RecoveryConfigFixture(directory, panel, reference)
        weekly_file = joinpath(directory, "weekly.csv")
        write(weekly_file, "synthetic fixture")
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
                      "weekly_sha256" => digest(weekly_file), "weather_sha256" => Geo.REGIONAL_SHA,
                      "demography_sha256" => Dict(id => "fixture-demography" for id in IDS))
        open(io -> TOML.print(io, source), joinpath(directory, "run.toml"), "w")
        config = Dict("mode" => "shared_neural", "hidden_units" => 2, "l2_penalty" => 1,
                      "first_replicate" => 1, "last_replicate" => 1, "optimizer_seed" => 707,
                      "starts" => 1, "maximum_iterations" => 5, "history_max" => HISTORY_MAX)
        path, output = joinpath.(directory, ("refit.toml", "configured"))
        open(io -> TOML.print(io, config), path, "w")
        run_configured_null_refit(fixture, nothing, directory, output, path)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["run_configuration"] == config
        @test record["run_configuration_sha256"] == digest(path)
        @test record["optimizer_seed"] == 707 && record["maximum_iterations"] == 5
        @test record["replicates"] == [1] && record["starts"] == 1
        @test length(only(record["fit_diagnostics"])["starts"]) == 1
        @test length(readlines(joinpath(output, "locations.csv"))) == 5

        for changed in (Dict("mode" => "teacher_ladder"), Dict("last_replicate" => 0), Dict("starts" => true),
                        Dict("history_max" => 0.005), Dict("l2_penalty" => -1), Dict("extra" => "value"))
            open(io -> TOML.print(io, merge(config, changed)), path, "w")
            @test_throws ArgumentError run_configured_null_refit(fixture, nothing, directory, output * "-invalid", path)
            @test !ispath(output * "-invalid")
        end
    end
end
