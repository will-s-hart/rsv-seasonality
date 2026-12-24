using Test
include("../scripts/pilot_fitted_weather_response.jl")

@testset "Tuning binds the fit to its training observations" begin
    retained = Dict("training_observations_sha256" => "export-digest",
                    "tuning_observations_sha256" => "tuning-digest")
    changed_training = merge(retained, Dict("training_observations_sha256" => "different-export"))
    bundled = merge(retained, Dict("weekly_sha256" => "weekly-digest"))
    changed_weekly = merge(bundled, Dict("weekly_sha256" => "different-release"))
    legacy_fit = Dict("weekly_sha256" => "weekly-digest")
    isolated_fit = Dict("training_observations_sha256" => "export-digest")
    @test check_tuning_training_input(legacy_fit, bundled) === nothing
    @test check_tuning_training_input(isolated_fit, retained) === nothing
    @test check_tuning_training_input(bundled, retained) === nothing
    @test_throws ArgumentError check_tuning_training_input(legacy_fit, retained)
    @test_throws ArgumentError check_tuning_training_input(isolated_fit, changed_training)
    @test_throws ArgumentError check_tuning_training_input(isolated_fit, bundled)
    @test_throws ArgumentError check_tuning_training_input(bundled, changed_weekly)
end

include("pilot_mixed_weather_map.jl")

struct FixtureWeather
    series::Dict{String,Dict{Date,NTuple{2,Float64}}}
end

Geo.read_weather(weather::FixtureWeather) = weather.series

@testset "Fit and tune from retained files without a weekly panel" begin
    id = "JP-01"
    opening = Geo.opening(id)
    days = opening:Day(1):last(TUNING_PERIOD)
    weather = FixtureWeather(Dict(id => Dict(day => (sin(i / 30), cos(i / 37)) for (i, day) in enumerate(days))))

    function write_fixture_weeks(path, starts, role)
        open(path, "w") do io
            csv(io, "location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end",
                "first_model_day", "last_model_day", "strict_period", "denominator_kind", "denominator", "count")
            for (i, start) in enumerate(starts)
                first_day = Dates.value(start - opening) + 1
                csv(io, id, "NESID", "fixture", "fixture", start, start + Day(6), first_day,
                    first_day + 6, role, "paediatric_sentinel_sites", 30, i + 2)
            end
        end
    end

    mktempdir() do directory
        demo = joinpath(directory, "$id.csv")
        open(demo, "w") do io
            csv(io, "date", "population", "births")
            for day in opening:Day(1):(last(days) + Day(1))
                csv(io, day, 100_000, 0)
            end
        end
        sidecar = Dict("output_sha256" => digest(demo))
        for kind in ("population", "births")
            sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "jp-$kind.csv"))
        end
        open(io -> TOML.print(io, sidecar), demo * ".toml", "w")
        training, tuning = joinpath.(directory, ("training.csv", "tuning.csv"))
        write_fixture_weeks(training, Date(2013, 1, 7):Week(1):Date(2013, 2, 25), "train")
        write_fixture_weeks(tuning, (Date(2017, 1, 2), Date(2017, 1, 9)), "tune")
        fit, score = joinpath.(directory, ("fit", "score"))
        run_training_fit(RetainedObservationFiles(directory, training, nothing), weather, fit;
                         variant="no_climate", japan_law="nb2_offset", pcr_law="beta_binomial",
                         lag=0, locations=[id], starts=1, iterations=5)
        fit_record = TOML.parsefile(joinpath(fit, "run.toml"))
        @test fit_record["training_observations_sha256"] == digest(training)
        @test !haskey(fit_record, "weekly_sha256")
        observations = RetainedObservationFiles(directory, training, tuning)
        run_tuning_score(observations, weather, score, [fit])
        score_record = TOML.parsefile(joinpath(score, "run.toml"))
        @test score_record["training_observations_sha256"] == digest(training)
        @test score_record["tuning_observations_sha256"] == digest(tuning)
        @test length(readlines(joinpath(score, "weeks.csv"))) == 3

        fit_config = joinpath(directory, "training.toml")
        score_config = joinpath(directory, "tuning.toml")
        write(score_config, "training_configurations = [\"training.toml\"]\n")
        settings = fit_record["run_configuration"]
        open(io -> TOML.print(io, settings), fit_config, "w")
        configured_score = run_configured_tuning_score(observations, weather, score * "-configured", score_config, [fit])
        @test read(joinpath(configured_score, "weeks.csv")) == read(joinpath(score, "weeks.csv"))
        configured_record = TOML.parsefile(joinpath(configured_score, "run.toml"))
        @test configured_record["run_configuration"] == TOML.parsefile(score_config)
        @test configured_record["run_configuration_sha256"] == digest(score_config)
        @test only(configured_record["fits"])["run_configuration"] == settings
        @test only(configured_record["fits"])["run_configuration_sha256"] == digest(fit_config)
        @test !haskey(fit_record, "run_configuration_sha256")
        @test fit_record["reproduction_number_floor"] == 1.05
        @test !haskey(settings, "reproduction_number_floor")
        legacy_record = copy(fit_record)
        delete!(legacy_record, "reproduction_number_floor")
        parameters = TOML.parsefile(joinpath(fit, "parameters.toml"))
        @test isnothing(check_pilot_tuning_fit(fit, legacy_record, parameters;
                            expected_config=read_training_fit_configuration(fit_config)))
        @test_throws ArgumentError run_configured_tuning_score(observations, weather, score * "-missing", score_config, [])

        second_fit = joinpath(directory, "second-fit")
        cp(fit, second_fit)
        second_config = joinpath(directory, "second-training.toml")
        settings["starts"] = 2
        open(io -> TOML.print(io, settings), second_config, "w")
        write(score_config, "training_configurations = [\"training.toml\", \"second-training.toml\"]\n")
        unopened = RetainedObservationFiles(directory, training, joinpath(directory, "missing-tuning.csv"))
        @test_throws ArgumentError("$second_fit does not match its tuning configuration: starts") run_configured_tuning_score(
            unopened, weather, score * "-mismatch", score_config, [fit, second_fit])
        @test !ispath(score * "-mismatch")

        lower_fit = joinpath(directory, "lower-floor")
        lower_config = joinpath(directory, "lower-training.toml")
        lower_settings = merge(TOML.parsefile(fit_config), Dict("reproduction_number_floor" => 0.5))
        open(io -> TOML.print(io, lower_settings), lower_config, "w")
        selected, runs = run_configured_training_fit(observations, weather, lower_fit, lower_config)
        lower_record = TOML.parsefile(joinpath(lower_fit, "run.toml"))
        @test lower_record["run_configuration"] == lower_settings
        @test lower_record["run_configuration_sha256"] == digest(lower_config)
        @test lower_record["reproduction_number_floor"] == 0.5
        @test lower_record["local_lower_bounds"][1] == log(0.5)
        @test lower_record["selected_fit"]["converged"] == selected.converged
        @test only(lower_record["start_diagnostics"])["converged"] == only(runs).converged
        @test_throws ArgumentError("$lower_fit does not match its tuning configuration: reproduction_number_floor") read_pilot_tuning_fit(
            lower_fit; expected_config=read_training_fit_configuration(fit_config))
        write(score_config, "training_configurations = [\"lower-training.toml\"]\n")
        lower_score = run_configured_tuning_score(observations, weather, score * "-lower", score_config, [lower_fit])
        @test length(readlines(joinpath(lower_score, "weeks.csv"))) == 3

        write_fixture_weeks(training, Date(2013, 1, 7):Week(1):Date(2013, 2, 18), "train")
        @test_throws ArgumentError run_tuning_score(observations, weather, score * "-changed", [fit])
    end
end

@testset "Fixed-fit native tuning scores" begin
    id = "JP-01"
    days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    intervals = (Date(2016, 12, 19), Date(2017, 1, 2), Date(2017, 12, 25))
    rows = [Dict("week_start" => string(start), "week_end" => string(start + Day(6)),
                 "strict_period" => i == 1 ? "train" : "tune") for (i, start) in enumerate(intervals)]
    weeks = [let i = Dates.value(start - first(days)) + 1; i:i+6; end for start in intervals]
    observations = [JapanObservation(20 + i, SentinelSites(10i, ReportingUnknown)) for i in 1:3]
    features = zeros(2, length(days))
    row = (; id, days, demo, rows, weeks, observations, features)
    weights = [0.7, -0.3]
    nuisance = [log(1.5), 0.55, log(1e-4), -6.0]
    local_fit = Dict("weights" => weights, "log_intercept" => nuisance[1],
                     "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                     "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]))
    parameters = Dict("locations" => Dict(id => local_fit), "japan_nb2_shape" => 7.0)
    record = Dict("japan_law" => "nb2_offset", "pcr_law" => "binomial")
    fit = fixed_fit_predictions(row, parameters, record)
    training_means, _ = local_predictions(row, weights, nuisance, features)
    @test fit.means ≈ training_means .* [obs.sites.network_sites for obs in observations]

    # An empty coefficient block survives the TOML round trip for C2(c).
    constant = only(training_fit_panel([row], "constant"))
    constant_fit = merge(local_fit, TOML.parse("weights = []"))
    saved_constant = Dict("locations" => Dict(id => constant_fit))
    @test fixed_fit_predictions(constant, saved_constant, record).means == fit.means

    # Predictions on opposite sides of the split share one daily trajectory.
    gap_day = last(weeks[1]) + 1
    features[1, gap_day] = 2.0
    carried = fixed_fit_predictions(row, parameters, record)
    @test carried.means[1] == fit.means[1]
    @test carried.means[2] > fit.means[2]
    @test length(carried.daily) == length(days)

    score = only(tuning_score_rows([row], parameters, record))
    @test score.training_weeks == 1
    @test [week.week_start for week in score.tuning] == collect(intervals[2:3])
    @test last(score.tuning).week_end == Date(2017, 12, 31)
    @test score.training_log_likelihood ≈ observation_loglikelihood(observations[1], NB2(carried.means[1], 7.0))
    @test [week.log_score for week in score.tuning] ≈
          [observation_loglikelihood(observations[i], NB2(carried.means[i], 7.0)) for i in 2:3]

    record["japan_law"] = "nb2_legacy"
    parameters["japan_nb2_shape"] = JAPAN_SHAPE
    legacy = fixed_fit_predictions(row, parameters, record)
    @test legacy.means .* [obs.sites.network_sites for obs in observations] ≈ carried.means

    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in 1:3]
    us = (; row..., id="hhs5", observations=pcr)
    parameters["locations"][us.id] = local_fit
    p = conditional_test_positivity(fixed_fit_predictions(us, parameters, record).means[2], pcr[2].denominator.tests)
    @test first(only(tuning_score_rows([us], parameters, record)).tuning).log_score ≈
          observation_loglikelihood(pcr[2], BinomialPositivity(p))
    record["pcr_law"] = "beta_binomial"
    parameters["pcr_concentration"] = 80.0
    @test first(only(tuning_score_rows([us], parameters, record)).tuning).log_score ≈
          observation_loglikelihood(pcr[2], BetaBinomialPositivity(p, 80.0))
end

@testset "Fixed neural fit predictions" begin
    days = Date(2016, 12, 19):Day(1):Date(2017, 1, 15)
    id = "JP-01"
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weekly = [1:7, 15:21, 22:28]
    observations = [JapanObservation(3i, SentinelSites(10i, ReportingUnknown)) for i in 1:3]
    weather = [sin(t / (3 + 2k)) for k in 1:2, t in eachindex(days)]
    reference = weather[:, 1:13]
    raw = (; id, days, demo, weeks=weekly, observations, standardised_weather=weather)
    row = only(training_fit_panel([raw], "shared_neural"; hidden_units=2, reference))
    weights = [0.3, -0.4, 0.2, 0.5, -0.1, 0.2, 0.7, -0.2]
    nuisance = [log(1.5), 0.55, log(1e-4), -6.0]
    local_fit = Dict("weights" => weights, "log_intercept" => nuisance[1],
                     "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                     "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]))
    parameters = Dict("locations" => Dict(id => local_fit))
    record = Dict("japan_law" => "nb2_offset")
    fixed = fixed_fit_predictions(row, parameters, record)
    response = climate_response(reshape(weights, 2, 4), weather, reference)
    @test mean(response[1:13]) ≈ 0 atol=1e-14
    expected, _ = local_predictions(row, [1], nuisance, reshape(response, 1, :))
    @test fixed.means ≈ expected .* [obs.sites.network_sites for obs in observations]

    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in 1:3]
    us_raw = (; raw..., id="hhs5", observations=pcr)
    mixed = training_fit_panel([raw, us_raw], "country_mixed_neural"; hidden_units=2, reference)
    deviation = [0.2, -0.3]
    mixed_fit = merge(local_fit, Dict("weights" => vcat(weights, deviation)))
    parameters["locations"] = Dict(row.id => mixed_fit for row in mixed)
    for (mixed_row, sign) in zip(mixed, (1, -1))
        country_weights = vcat(weights[1:6], weights[7:8] .+ sign .* deviation)
        country_response = climate_response(reshape(country_weights, 2, 4), weather, reference)
        @test mean(country_response[1:13]) ≈ 0 atol=1e-14
        expected, _ = local_predictions(mixed_row, [1], nuisance, reshape(country_response, 1, :))
        if sign == 1
            expected .*= [obs.sites.network_sites for obs in observations]
        end
        @test fixed_fit_predictions(mixed_row, parameters, record).means ≈ expected
    end
end

include("pilot_fitted_weather_response.jl")

include("pilot_fixed_hidden_country_profile.jl")
include("pilot_neural_cell_profile.jl")

include("pilot_country_weekly_gains.jl")
