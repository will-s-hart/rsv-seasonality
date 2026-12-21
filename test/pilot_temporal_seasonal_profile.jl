using Test
include("../scripts/pilot_temporal_seasonal_profile.jl")
include("pilot_prediction_fixture.jl")

@testset "Calendar profile preserves primary weather scaling" begin
    weather = Dict(date => (2year(date) + month(date), day(date)) for date in Geo.REFERENCE)
    weather[Date(2016, 2, 29)] = (100_000, 100_000)
    centre, scale = [4000, 10], [5, 2]
    profile = seasonal_weather_profile(weather, centre, scale)
    @test length(profile) == 366
    @test profile[(1, 5)] ≈ [6, -2.5]
    @test profile[(12, 31)] ≈ [8.2, 10.5]
    @test profile[(2, 29)] ≈ [6.3, 2.25]
end

@testset "Pinned blind seasonal-profile distributions" begin
    mktempdir() do directory
        fixture = write_prediction_fixture(directory)
        # There is no measured weather outside the training period in this test.
        open(fixture.weather_path, "w") do io
            println(io, "location_id,date,temperature_c,specific_humidity_g_kg")
            for id in IDS, day in Geo.REFERENCE
                csv(io, id, day, fixture.weather[id][day]...)
            end
        end
        fit = prediction_fixture_fit(directory, "linear", fixture)
        config_path = joinpath(ROOT, "configs", "m5", "seasonal-profile-linear-temporal.toml")
        config = read_seasonal_profile_config(config_path)
        @test config.training.sha256 == digest(fit.config_path)
        exposure = joinpath(directory, "exposure.csv")
        expected_weeks = Dict(id => Geo.is_japan(id) ? [Date(2018, 1, 1), Date(2019, 12, 23)] :
                                                     [Date(2018, 1, 7), Date(2019, 12, 22)] for id in IDS)
        open(exposure, "w") do io
            println(io, PREDICTION_EXPOSURE_HEADER)
            for id in IDS
                source, kind = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites") :
                                                  ("NREVSS:52kb-ccu2", "reported_tests")
                for start in expected_weeks[id]
                    first_day = Dates.value(start - Geo.opening(id)) + 1
                    csv(io, id, source, "synthetic", "synthetic", start, start + Day(6), first_day,
                        first_day + 6, "holdout", kind, 100)
                end
            end
        end
        inventory = Dict(
            "unresolved" => Dict("climate" => Dict("weekly_panel_sha256" => "a"^64)),
            "pilot_prediction_exposure" => Dict("sha256" => Dict("none" => digest(exposure))),
            "pilot_demography" => Dict("sha256" => fixture.demography_pins),
        )
        output = joinpath(directory, "predictions")
        function predict(run_pin)
            run_seasonal_profile_predictions(config_path, fit.fit, run_pin, digest(fit.parameters_path),
                                             directory, fixture.weather_path, exposure, output;
                                             inventory, synthetic=true)
        end
        @test_throws "expected a seasonal-profile fit" predict(digest(fit.run_path))
        @test !ispath(output)
        provenance = seasonal_profile_provenance(config.secondary)
        profile_record = merge(fit.record, provenance)
        open(io -> TOML.print(io, profile_record), fit.run_path, "w")
        @test predict(digest(fit.run_path)) == output

        producer = TOML.parsefile(joinpath(output, "run.toml"))
        distributions_path = joinpath(output, "distributions.csv")
        distributions = plain_csv(read(distributions_path, String))
        @test producer["synthetic"]
        @test producer["role"] == "seasonal-profile-linear"
        @test producer["prediction_sha256"] == producer["evaluation_score_inputs_sha256"] == digest(distributions_path)
        @test producer["seasonal_profile_configuration_sha256"] == digest(config_path)
        @test producer["training_run_sha256"] == digest(fit.run_path)
        @test [(row["location_id"], Date(row["week_start"])) for row in distributions] ==
              [(id, week) for id in IDS for week in expected_weeks[id]]

        # Compare the opening-to-2019 trajectory to an independently assembled profile.
        id = "JP-01"
        days = Geo.opening(id):Day(1):(last(expected_weeks[id]) + Day(6))
        by_calendar(date) = (month(date), day(date))
        series = fixture.weather[id]
        function calmean(date)
            monthday = by_calendar(date)
            monthday == (2, 29) && return (calmean(date - Day(1)) + calmean(date + Day(1))) / 2
            return [sum(series[Date(y, monthday...)][i] for y in 2013:2016) / 4 for i in 1:2]
        end
        features = (reduce(hcat, calmean.(days)) .- fit.reference.centre) ./ fit.reference.scale
        demo = constant_demography(110_000.0, length(days); births_per_day=5)
        local_fit = fit.parameters["locations"][id]
        daily = training_reports(fit.weights, features, demo, MODEL, DELAYS.japan;
            intercept=local_fit["log_intercept"], susceptible_fraction=local_fit["opening_susceptible_fraction"],
            prehistory_daily_fraction=local_fit["daily_prehistory_fraction"],
            log_reporting=log(local_fit["reporting_scale"]), waning=WANING,
            importation_fraction=IMPORTATION_FRACTION, prehistory_days=HISTORY_DAYS).daily
        for (row, week) in zip(filter(row -> row["location_id"] == id, distributions), expected_weeks[id])
            first_day = Dates.value(week - first(days)) + 1
            @test parse(Float64, row["expected_reports"]) ≈ 100 * sum(daily[first_day:first_day+6])
        end
    end
end
