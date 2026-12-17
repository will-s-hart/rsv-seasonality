using Test
include("../scripts/pilot_same_country_predictions.jl")
include("pilot_prediction_fixture.jl")

module GeographicEvaluationScorer end
if !isempty(ARGS)
    length(ARGS) == 2 || error("supply the #438 calibration and #434 scoring script paths together")
    Base.include(GeographicEvaluationScorer, abspath(ARGS[2]))
end

const DONORS = Dict("JP-01" => "JP-47", "JP-47" => "JP-01", "hhs1" => "hhs5", "hhs5" => "hhs1")
const FOLD_FILENAMES = Dict("JP-01" => "hokkaido", "JP-47" => "okinawa", "hhs1" => "hhs1", "hhs5" => "hhs5")

function write_geographic_exposure(directory, target, fixture)
    japan = Geo.is_japan(target)
    source, kind = japan ? ("NESID", "paediatric_sentinel_sites") : ("NREVSS:52kb-ccu2", "reported_tests")
    calibration = Date(2013, 1, japan ? 7 : 6)
    tuning = Date(2017, 1, japan ? 2 : 1)
    evaluation = Date(2018, 1, japan ? 1 : 7)
    rows = [
        (calibration, "train", japan ? 20 : 100),
        (calibration + Week(45), "train", japan ? 25 : 90),
        (tuning, "tune", japan ? 20 : 100),
        (evaluation, "holdout", japan ? 30 : 120),
        (evaluation + Week(1), "holdout", 0),
        (evaluation + Week(2), "holdout", japan ? 35 : 110),
    ]
    exposure_path, evaluation_path = joinpath.(directory, ("exposure.csv", "evaluation.csv"))
    open(exposure_path, "w") do exposure_io
        open(evaluation_path, "w") do evaluation_io
            println(exposure_io, PREDICTION_EXPOSURE_HEADER)
            println(evaluation_io, PREDICTION_EXPOSURE_HEADER * ",count")
            for (start, period, n) in rows
                first_day = Dates.value(start - Geo.opening(target)) + 1
                fields = (target, source, "synthetic", "synthetic", start, start + Day(6), first_day,
                          first_day + 6, period, kind, n)
                csv(exposure_io, fields...)
                period == "holdout" && n > 0 && csv(evaluation_io, fields..., 5)
            end
        end
    end
    inventory = Dict(
        "unresolved" => Dict("climate" => Dict("weekly_panel_sha256" => "a"^64)),
        "pilot_release_receipts" => Dict("sha256" => Dict("evaluation_exposure" => "b"^64)),
        "pilot_prediction_exposure" => Dict("sha256" => Dict(target => digest(exposure_path))),
        "pilot_demography" => Dict("sha256" => fixture.demography_pins),
    )
    return (; exposure_path, evaluation_path, inventory)
end

function check_published_distributions(target, fit, fixture, distribution_path, exposure_path)
    donor = DONORS[target]
    local_fit = fit.parameters["locations"][donor]
    distributions = plain_csv(read(distribution_path, String))
    eligible = filter(plain_csv(read(exposure_path, String))) do row
        row["strict_period"] in ("train", "holdout") && parse(Int, row["denominator"]) > 0
    end
    @test length(distributions) == length(eligible) == 4
    days = Geo.opening(target):Day(1):Date(last(eligible)["week_end"])
    target_index = findfirst(==(target), IDS)
    demography = constant_demography(100_000.0 + 10_000target_index, length(days); births_per_day=5)
    features = if fit.record["variant"] == "no_climate"
        phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / 365.25 for day in days]
        permutedims(hcat(sin.(phase), cos.(phase), sin.(2phase), cos.(2phase)))
    else
        (Geo.weather_matrix(fixture.weather[target], days) .- fit.reference.centre) ./ fit.reference.scale
    end
    japan = Geo.is_japan(target)
    delay = japan ? DELAYS.japan : DELAYS.us
    daily = training_reports(local_fit["weights"], features, demography, MODEL, delay;
        intercept=local_fit["log_intercept"], susceptible_fraction=local_fit["opening_susceptible_fraction"],
        prehistory_daily_fraction=local_fit["daily_prehistory_fraction"],
        log_reporting=log(local_fit["reporting_scale"]), waning=WANING,
        importation_fraction=IMPORTATION_FRACTION, prehistory_days=HISTORY_DAYS).daily
    for (row, expected) in zip(distributions, eligible)
        @test row["target"] == row["location_id"] == target
        @test row["week_start"] == expected["week_start"] && row["week_end"] == expected["week_end"]
        start, finish, n = parse.(Int, (expected["first_model_day"], expected["last_model_day"], expected["denominator"]))
        reports = sum(daily[start:finish])
        if japan
            @test row["family"] == "nb2"
            @test parse(Float64, row["expected_reports"]) ≈ reports * n
            @test parse(Float64, row["nb2_shape"]) == 12
        else
            @test row["family"] == "beta_binomial"
            @test parse(Float64, row["probability"]) ≈ reports / (reports + n)
            @test parse(Float64, row["concentration"]) == 75
        end
    end
end

function check_geographic_receivers(directory, target, delivery, outputs, calibration_script)
    role_names = ("baseline", "comparison")
    calibration_root = dirname(dirname(abspath(calibration_script)))
    scoring_root = dirname(dirname(abspath(ARGS[2])))
    checkout = joinpath(directory, "calibration-checkout")
    run(`git -C $calibration_root worktree add --quiet --detach $checkout HEAD`)
    try
        # Give the unmodified receiver the synthetic inventory in the disposable checkout.
        open(io -> TOML.print(io, delivery.inventory), joinpath(checkout, "data", "analysis-inputs.toml"), "w")
        calibration_path = joinpath(directory, "calibration.csv")
        full_rows = Dict(row["week_start"] => row for row in plain_csv(read(outputs[1].full, String)))
        open(calibration_path, "w") do io
            println(io, PREDICTION_EXPOSURE_HEADER * ",count")
            fields = split(PREDICTION_EXPOSURE_HEADER, ',')
            for row in plain_csv(read(delivery.exposure_path, String))
                row["strict_period"] == "train" || continue
                distribution = full_rows[row["week_start"]]
                n = parse(Int, row["denominator"])
                y = Geo.is_japan(target) ? max(1, round(Int, parse(Float64, distribution["expected_reports"]))) :
                    clamp(round(Int, n * parse(Float64, distribution["probability"])), 1, n - 1)
                csv(io, (row[field] for field in fields)..., y)
            end
        end
        blind = [member for output in outputs
                 for member in (output.full, digest(output.full), output.record, digest(output.record))]
        calibrated_dir = joinpath(directory, "calibrated")
        settings = joinpath(ROOT, "configs", "m4", "calibration-$(FOLD_FILENAMES[target]).toml")
        calibrator = joinpath(checkout, "scripts", basename(calibration_script))
        run(`$(Base.julia_cmd()) --startup-file=no --project=$ROOT $calibrator $calibration_path $blind $calibrated_dir --config $settings --synthetic`)
        pair = TOML.parsefile(joinpath(calibrated_dir, "run.toml"))
        for (role, output) in zip(role_names, outputs)
            @test pair[role]["blind_evaluation_score_inputs_sha256"] == digest(output.evaluation)
            @test pair[role]["blind_distributions_sha256"] == digest(output.full)
            for mode in ("blind", "calibrated")
                distributions, producer = mode == "blind" ? (output.evaluation, output.record) :
                    joinpath.(calibrated_dir, ("$role-distributions.csv", "$role-producer.toml"))
                score_recipe = "score-hold-$(FOLD_FILENAMES[target])-$mode-$role.toml"
                recipe_path = joinpath(scoring_root, "configs", "m4", score_recipe)
                configuration = (; config=TOML.parsefile(recipe_path), sha256=digest(recipe_path))
                score = joinpath(directory, "$role-$mode-score")
                Base.invokelatest(GeographicEvaluationScorer.run_evaluation_score, target, "baseline", role,
                    producer, digest(producer), distributions, digest(distributions), delivery.evaluation_path,
                    digest(delivery.evaluation_path), score; delivery.inventory, configuration)
                scores = plain_csv(read(joinpath(score, "weekly-scores.csv"), String))
                @test length(scores) == 2
                observed = plain_csv(read(delivery.evaluation_path, String))
                predicted = plain_csv(read(distributions, String))
                for (score_row, pred, obs) in zip(scores, predicted, observed)
                    @test score_row["week_start"] == pred["week_start"] == obs["week_start"]
                    count, exposure = parse.(Int, (obs["count"], obs["denominator"]))
                    mass = if Geo.is_japan(target)
                        data = JapanObservation(count, SentinelSites(exposure, ReportingUnknown))
                        model = NB2(parse(Float64, pred["expected_reports"]), parse(Float64, pred["nb2_shape"]))
                        observation_loglikelihood(data, model)
                    else
                        data = USObservation(PCR, count, ReportedTests(PCR, exposure))
                        model = BetaBinomialPositivity(parse(Float64, pred["probability"]),
                                                       parse(Float64, pred["concentration"]))
                        observation_loglikelihood(data, model)
                    end
                    @test isfinite(mass) && parse(Float64, score_row["log_mass"]) ≈ mass
                end
                @test TOML.parsefile(joinpath(score, "run.toml"))["synthetic"]
            end
        end
    finally
        run(`git -C $calibration_root worktree remove --force $checkout`)
    end
end

@testset "Same-country blind prediction from the fitted donor" begin
    mktempdir() do directory
        fixture = write_prediction_fixture(directory)
        for target in IDS
            target_dir = mkdir(joinpath(directory, target))
            target_demography = mkdir(joinpath(target_dir, "demography"))
            for name in ("$target.csv", "$target.csv.toml")
                cp(joinpath(directory, name), joinpath(target_demography, name))
            end
            delivery = write_geographic_exposure(target_dir, target, fixture)
            @test_throws ArgumentError blind_prediction_weeks(read(delivery.exposure_path, String), (DONORS[target],);
                                                              include_calibration=true)
            @test_throws ArgumentError blind_prediction_weeks(read(delivery.evaluation_path, String), (target,);
                                                              include_calibration=true)
            outputs = map(("no_climate", "linear"), ("baseline", "comparison")) do variant, role
                fit = prediction_fixture_fit(directory, variant, fixture; target)
                pins = digest(fit.run_path), digest(fit.parameters_path)
                files = (target_demography, fixture.weather_path, delivery.exposure_path)
                output = joinpath(target_dir, role)
                @test_throws ArgumentError run_same_country_predictions("japan", fit.config_path, fit.fit, pins...,
                    files..., output; delivery.inventory, synthetic=true)
                @test_throws ArgumentError run_same_country_predictions(DONORS[target], fit.config_path, fit.fit, pins...,
                    files..., output; delivery.inventory, synthetic=true)
                @test !ispath(output)
                run_same_country_predictions(target, fit.config_path, fit.fit, pins..., files..., output;
                                             delivery.inventory, synthetic=true)
                full, evaluation, record_path = joinpath.(output, ("distributions.csv", "evaluation-distributions.csv", "run.toml"))
                record = TOML.parsefile(record_path)
                @test record["synthetic"] && record["screen"] == "baseline"
                @test record["target"] == target && record["role"] == role
                @test record["donor"] == DONORS[target] && Set(record["retained_locations"]) == Set(Geo.retained_locations(target))
                @test record["demography_sha256"] == Dict(target => fixture.demography_pins[target])
                @test record["prediction_sha256"] == digest(full)
                @test record["evaluation_score_inputs_sha256"] == digest(evaluation)
                @test record["training_run_sha256"] == pins[1] && record["training_parameters_sha256"] == pins[2]
                @test record["run_configuration_sha256"] == digest(fit.config_path)
                full_lines = readlines(full)
                @test read(evaluation, String) == join(full_lines[[1, 4, 5]], '\n') * "\n"
                check_published_distributions(target, fit, fixture, full, delivery.exposure_path)
                return (; full, evaluation, record=record_path)
            end
            if !isempty(ARGS) && target in ("JP-01", "hhs1")
                check_geographic_receivers(target_dir, target, delivery, outputs, ARGS[1])
            end
        end
    end
end
