using Dates
using RSVSeasonality
using Test

if !isdefined(@__MODULE__, :M9FittingInputs)
    include(joinpath(@__DIR__, "..", "scripts", "read_m9_bundle.jl"))
end
if !isdefined(@__MODULE__, :Dual)
    include("dual_number.jl")
end
using .M9FittingInputs
using .M9FittingInputs: FittingBundle, FittingLocation, LocationCoverage, MemberWeather, NativeWeek

@testset "Geographic groups cover the M9 geography" begin
    geography_dir = joinpath(@__DIR__, "..", "data", "m9")
    geography = M9FittingInputs.M9BundleFormat.geography(joinpath(geography_dir, "locations.csv"),
                                                        joinpath(geography_dir, "hhs_members.csv"))
    folds = geographic_folds()
    @test sort(vcat([collect(fold.targets) for fold in folds]...)) == sort(geography.ids)
    @test all(geography.countries[id] == fold.country_code for fold in folds for id in fold.targets)
    @test [fold.targets for fold in folds if fold.country_code == "US"] ==
          [("hhs1", "hhs2"), ("hhs3", "hhs4"), ("hhs5", "hhs7"), ("hhs6", "hhs8"), ("hhs9", "hhs10")]
    omissions = geographic_sensitivity_omissions()
    @test only(fold.targets for fold in omissions if fold.id == :honshu) ==
          Tuple("JP-" * lpad(i, 2, '0') for i in 2:35)
    @test only(fold.targets for fold in omissions if fold.id == :kyushu_okinawa) ==
          Tuple("JP-" * lpad(i, 2, '0') for i in 40:47)
    @test sort(collect(only(fold.targets) for fold in omissions if fold.country_code == "US")) ==
          sort(collect("hhs" * string(i) for i in 1:10))
end

function synthetic_geographic_location(id; report_count=10, target_count_missing=false,
                                       rows_missing=false, weather_missing=false,
                                       opening_population=2_000.0, denominators=nothing)
    japan = startswith(id, "JP")
    country = japan ? "JP" : "US"
    opening = Date(2012, 12, japan ? 31 : 30)
    days = 42
    dates = opening:Day(1):(opening + Day(days - 1))
    population = fill(opening_population, days + 1)
    temperature = repeat([0.0, 2.0, 0.0, -2.0, 0.0, 0.0]; inner=7)
    member = MemberWeather(id, temperature, fill(5.0, days), zeros(days), population, ones(days))
    weather_missing && (member.temperature_c[1] = missing)
    weeks = map(1:6) do w
        start = dates[7 * (w - 1) + 1]
        finish = start + Day(6)
        count = w == 5 || target_count_missing ? missing : (w == 3 ? 0 : report_count)
        denominator = isnothing(denominators) ? (w == 6 ? 0 : (japan ? 5 : 200)) : denominators[w]
        w == 6 && !target_count_missing && (count = 0)
        return NativeWeek(start, finish, (7 * (w - 1) + 1):(7 * w), 2013, string(w), count,
                          denominator, w == 2 ? true : missing,
                          ismissing(count) ? "suppressed" : "present", w == 1 ? missing : :train)
    end
    coverage = LocationCoverage(0, 0, 0, 0, 0, 0, 0, missing,
                                rows_missing ? "unavailable" : "available", "")
    return FittingLocation(id, country, id, id, japan ? "japan_diagnosis" : "cdc_mmwr",
                           dates, weeks, population, ones(days), [member], coverage)
end

@testset "Synthetic geographic predictions and paired native-week scores" begin
    jp_fold = first(geographic_folds())
    us_fold = only(filter(f -> f.id == :hhs_1_2, geographic_folds()))
    ids = ["JP-01", "JP-02", "JP-03", "hhs1", "hhs2", "hhs3", "hhs4"]
    bundle = FittingBundle("synthetic", synthetic_geographic_location.(ids))
    model = RenewalModel(DiscreteDelay([1.0]; first_lag=2), DiscreteDelay([1.0]; first_lag=5))
    delay = DiscreteDelay([1.0]; first_lag=1)
    parameters_a = GeographicLocalParameters(log(1.4), 0.7, 0.002, log(0.1))
    parameters_b = GeographicLocalParameters(log(1.6), 0.9, 0.004, log(0.2))
    other_country = GeographicLocalParameters(log(2.0), 0.6, 0.001, log(0.01))

    for fold in (jp_fold, us_fold)
        inputs = geographic_fold_inputs(bundle, fold)
        function fitted_fixture(retained, free)
            @test isempty(intersect(fold.targets, [location.id for location in retained]))
            locals = Dict(location.id => (location.country_code == fold.country_code ?
                (isodd(i) ? parameters_a : parameters_b) : other_country)
                for (i, location) in enumerate(retained))
            # Fixed synthetic curves and dispersions stand in for an M10 fit.
            return (; shared=(; free, dispersion=10.0), locals)
        end
        function predict_fixture(shared, target, parameters, local_context)
            @test propertynames(target) == (:id, :country_code, :dates, :members, :demography,
                                            :weather_available, :weeks)
            @test all(w -> propertynames(w) == (:start_date, :end_date, :days, :denominator),
                      target.weeks)
            @test iszero(local_context)
            @test parameters.log_baseline ≈ (parameters_a.log_baseline + parameters_b.log_baseline) / 2
            @test parameters.log_reporting_scale ≈ log(sqrt(0.1 * 0.2))
            @test parameters.susceptible_fraction ≈ 0.8
            @test parameters.prehistory_daily_fraction ≈ 0.003
            temperature = Float64.(only(target.members).temperature_c)
            effect = shared.free ? 0.25 .* temperature .^ 2 .- 0.25 : 0.5 .* temperature
            return geographic_renewal_predictions(target, parameters, effect, model, delay,
                                                   shared.dispersion; waning=1/300)
        end
        free = predict_geographic_fold(r -> fitted_fixture(r, true), predict_fixture,
                                       fold, inputs.retained, inputs.targets)
        mono = predict_geographic_fold(r -> fitted_fixture(r, false), predict_fixture,
                                       fold, inputs.retained, inputs.targets)

        target = first(inputs.targets)
        location = bundle[target.id]
        @test first(target.weeks).start_date == location.weeks[2].start_date
        @test dayofweek(first(target.weeks).start_date) == (fold.country_code == "JP" ? 1 : 7)
        @test first(target.weeks).end_date - first(target.weeks).start_date == Day(6)
        @test free.donor_ids == (fold.country_code == "JP" ? ["JP-02", "JP-03"] : ["hhs3", "hhs4"])
        transferred = free.parameters[target.id]
        @test transferred.susceptible_fraction + transferred.prehistory_daily_fraction *
              mean_delay(model.recovery) < 1
        observations = geographic_observations(location)
        f = free.predictions[target.id]
        m = mono.predictions[target.id]
        scores = score_geographic_predictions(target, observations, f, m)
        @test scores.country_code == fold.country_code
        @test scores.complete_comparison
        @test scores.expected_weeks == 5
        @test scores.exposed_weeks == 4
        @test scores.observed_weeks == scores.paired_weeks == 3
        @test scores.gain ≈ scores.unconstrained_log_mass - scores.monotonic_log_mass
        @test scores.rows[2].free_mass isa Real # zero reported cases are an observation
        @test ismissing(scores.rows[4].free_mass) # missing count with known exposure
        @test ismissing(scores.rows[5].free_mass) # zero exposure
        @test all(isequal(row.free_mass, observation_loglikelihood(observations[row.key],
                          f[row.key].distribution)) for row in scores.rows if row.observed)
        println("Synthetic ", target.id, " (", scores.paired_weeks, "/", scores.expected_weeks,
                " native weeks): unconstrained ", round(scores.unconstrained_log_mass; digits=3),
                ", monotonic ", round(scores.monotonic_log_mass; digits=3), ", difference ",
                round(scores.gain; digits=3))

        # Changing all target counts and its staged availability never changes
        # its predictor inputs or distributions. It changes only the scores.
        changed = synthetic_geographic_location(target.id; target_count_missing=true, rows_missing=true)
        changed_bundle = FittingBundle("synthetic",
            [l.id == changed.id ? changed : l for l in bundle.locations])
        changed_inputs = geographic_fold_inputs(changed_bundle, fold)
        changed_free = predict_geographic_fold(r -> fitted_fixture(r, true), predict_fixture,
                                               fold, changed_inputs.retained, changed_inputs.targets)
        @test changed_free.predictions == free.predictions
        changed_scores = score_geographic_predictions(first(changed_inputs.targets),
            geographic_observations(changed), changed_free.predictions[target.id], m)
        @test changed_scores.paired_weeks == 0
        @test !changed_scores.complete_comparison && ismissing(changed_scores.gain)

        missing_weather = synthetic_geographic_location(target.id; weather_missing=true)
        weather_bundle = FittingBundle("synthetic",
            [l.id == missing_weather.id ? missing_weather : l for l in bundle.locations])
        weather_inputs = geographic_fold_inputs(weather_bundle, fold)
        weather_free = predict_geographic_fold(r -> fitted_fixture(r, true), predict_fixture,
                                               fold, weather_inputs.retained, weather_inputs.targets)
        @test ismissing(weather_free.predictions[target.id])

        key = first(scores.rows).key
        partial = score_geographic_predictions(target, observations, delete!(copy(f), key), m)
        @test partial.missing_unconstrained == 1 && !partial.complete_comparison
        @test partial.paired_weeks == scores.paired_weeks - 1
        @test ismissing(first(partial.rows).free_mass) && isfinite(first(partial.rows).mono_mass)
        wrong_date = (key[1], key[2] + Day(1), key[3] + Day(1))
        @test_throws ArgumentError score_geographic_predictions(target, observations,
            merge(f, Dict(wrong_date => f[key])), m)
        @test_throws ArgumentError score_geographic_predictions(target, observations,
            merge(f, Dict(key => (; denominator=1, f[key].distribution))), m)
        @test_throws ArgumentError score_geographic_predictions(target,
            delete!(copy(observations), key), f, m)
        wrong_observation = fold.country_code == "JP" ?
            JapanObservation(1, SentinelSites(1, ReportingUnknown)) : USObservation(PCR, 1, ReportedTests(PCR, 1))
        @test_throws ArgumentError score_geographic_predictions(target,
            merge(observations, Dict(key => wrong_observation)), missing, missing)
        wrong_stream = fold.country_code == "JP" ? BetaBinomialPositivity(0.1, 10) : NB2(1, 10)
        @test_throws ArgumentError score_geographic_predictions(target, observations,
            merge(f, Dict(key => (; f[key].denominator, distribution=wrong_stream))), m)

        zero_mass = fold.country_code == "JP" ? NB2(0, 10) : BetaBinomialPositivity(0, 10)
        impossible = merge(f, Dict(key => (; f[key].denominator, distribution=zero_mass)))
        one_impossible = score_geographic_predictions(target, observations, impossible, m)
        @test one_impossible.complete_comparison && one_impossible.gain == -Inf
        both_impossible = score_geographic_predictions(target, observations, impossible, impossible)
        @test both_impossible.paired_weeks == 3 && both_impossible.undefined_gain_weeks == 1
        @test both_impossible.unconstrained_log_mass == both_impossible.monotonic_log_mass == -Inf
        @test ismissing(both_impossible.gain) && !both_impossible.complete_comparison

        function native_week_mass(x)
            local_parameters = GeographicLocalParameters(x[1], x[2], x[3], x[4];
                                                         log_baseline_change=x[5])
            predictions = geographic_renewal_predictions(target, local_parameters,
                zeros(length(target.dates)), model, delay, 10.0; change_day=8)
            return observation_loglikelihood(observations[key], predictions[key].distribution)
        end
        parameters = [log(1.5), 0.8, 0.003, log(0.15), 0.1]
        @test dual_gradient(native_week_mass, parameters) ≈
              central_difference_gradient(native_week_mass, parameters; step=1e-7) rtol=1e-5

        never_fit(_) = error("fit should not receive a held-out location")
        @test_throws ArgumentError predict_geographic_fold(never_fit, predict_fixture,
            fold, vcat(inputs.retained, location), inputs.targets)
        @test_throws ArgumentError predict_geographic_fold(never_fit, predict_fixture,
            fold, inputs.retained, map(id -> bundle[id], fold.targets))
        no_donors = filter(l -> l.country_code != fold.country_code, inputs.retained)
        no_predictions = predict_geographic_fold(never_fit, predict_fixture, fold, no_donors, inputs.targets)
        @test ismissing(no_predictions.predictions[target.id])
        unusable = predict_geographic_fold(_ -> missing, predict_fixture, fold,
                                           inputs.retained, inputs.targets)
        @test ismissing(unusable.predictions[target.id])
        @test_throws ArgumentError predict_geographic_fold(predict_fixture, predict_fixture,
            fold, inputs.retained, ())
    end
end

@testset "Synthetic reporting transfer across populations and testing volumes" begin
    model = RenewalModel(DiscreteDelay([1.0]; first_lag=2), DiscreteDelay([1.0]; first_lag=5))
    # All forecast reports in this fixture come from the known prehistory.
    delay = DiscreteDelay([1.0]; first_lag=42)
    prehistory = 0.002
    profiles = (
        (; country_code="JP", donors=("JP-01", "JP-04"), targets=("JP-02", "JP-03"),
           sensitivity=2.0, tests=ntuple(_ -> nothing, 4), typical_volume=(1, 1, 1, 1)),
        (; country_code="US", donors=("hhs3", "hhs4"), targets=("hhs1", "hhs2"),
           sensitivity=3.0, tests=((50, 100, 300, 1_100), (100, 400, 800, 2_000),
                                   (120, 210, 390, 600), (400, 800, 1_600, 2_400)),
           typical_volume=(200, 600, 300, 1_200)),
    )
    populations = (1_000.0, 4_000.0, 500.0, 8_000.0)

    for (; country_code, donors, targets, sensitivity, tests, typical_volume) in profiles
        fold = (; country_code, targets)
        ids = (donors..., targets...)
        locations = collect(map(ids, populations, tests) do id, opening_population, tests
            denominators = isnothing(tests) ? nothing : (100_000, tests..., 0)
            return synthetic_geographic_location(id; opening_population, denominators,
                                                target_count_missing=id in targets)
        end)
        for loc in locations
            loc.population[end] *= 1.25  # Closing population is irrelevant to reporting transfer.
        end
        same_country = geographic_fold_inputs(FittingBundle("synthetic", locations), fold)
        other_country = synthetic_geographic_location(country_code == "JP" ? "hhs10" : "JP-47")
        retained = [same_country.retained; other_country]
        raw_scales = sensitivity .* collect(typical_volume) ./ collect(populations)
        function run_transfer(log_scales; inputs=same_country, retained=retained)
            function fit(locations)
                locals = Dict(loc.id => GeographicLocalParameters(0.0, 0.8, prehistory,
                    loc.id == other_country.id ? 0.0 : log_scales[findfirst(==(loc.id), donors)])
                    for loc in locations)
                return (; shared=10.0, locals)
            end
            return predict_geographic_fold(fit, fixture_prediction, fold, retained, inputs.targets)
        end
        function fixture_prediction(dispersion, target, parameters, context)
            return geographic_renewal_predictions(target, parameters, zeros(length(target.dates)),
                                                   model, delay, dispersion)
        end
        transferred = run_transfer(log.(raw_scales[1:2]))
        @test transferred.donor_ids == collect(donors)
        for (i, target) in enumerate(same_country.targets)
            @test all(ismissing, values(geographic_observations(locations[i + 2])))
            parameters = transferred.parameters[target.id]
            @test exp(parameters.log_reporting_scale) ≈ raw_scales[i + 2]
            raw_mean = sqrt(raw_scales[1] * raw_scales[2])
            raw_parameters = GeographicLocalParameters(0.0, 0.8, prehistory, log(raw_mean))
            predictions = transferred.predictions[target.id]
            raw = fixture_prediction(10.0, target, raw_parameters, 0)
            @test length(predictions) == 4
            for key in keys(predictions)
                (; denominator, distribution) = predictions[key]
                if country_code == "JP"
                    @test distribution.mu / denominator ≈ 7 * prehistory * sensitivity
                else
                    signal = 7 * prehistory * sensitivity * typical_volume[i + 2]
                    @test distribution.p ≈ signal / (denominator + signal)
                end
            end
            key = (target.id, first(target.weeks).start_date, first(target.weeks).end_date)
            reported_rate(prediction) = country_code == "JP" ?
                prediction.distribution.mu / prediction.denominator : prediction.distribution.p
            expected = reported_rate(predictions[key])
            unscaled = reported_rate(raw[key])
            @test !isapprox(unscaled, expected; rtol=0.1)
            println("Synthetic ", target.id, " first complete week, ",
                    country_code == "JP" ? "cases per sentinel" : "PCR positivity",
                    ": transferred ", round(expected; digits=6),
                    ", raw coefficient mean ", round(unscaled; digits=6))
            predicted_rate(scales) = reported_rate(run_transfer(scales).predictions[target.id][key])
            @test dual_gradient(predicted_rate, log.(raw_scales[1:2])) ≈
                  central_difference_gradient(predicted_rate, log.(raw_scales[1:2]); step=1e-6) rtol=1e-7
        end

        if country_code == "US"
            unavailable = synthetic_geographic_location(first(targets);
                denominators=(100_000, 0, missing, 0, missing, 0), target_count_missing=true)
            altered = copy(locations)
            altered[3] = unavailable
            inputs = geographic_fold_inputs(FittingBundle("synthetic", altered), fold)
            incomplete = run_transfer(log.(raw_scales[1:2]); inputs)
            @test ismissing(incomplete.parameters[first(targets)])
            @test ismissing(incomplete.predictions[first(targets)])
            @test incomplete.predictions[last(targets)] == transferred.predictions[last(targets)]
            altered[1] = synthetic_geographic_location(first(donors);
                denominators=(100_000, 0, missing, 0, missing, 0))
            inputs = geographic_fold_inputs(FittingBundle("synthetic", altered), fold)
            incomplete = run_transfer(log.(raw_scales[1:2]); inputs, retained=[inputs.retained; other_country])
            @test all(ismissing, values(incomplete.parameters))
            @test all(ismissing, values(incomplete.predictions))
        end
    end
end

@testset "Geographic predictions use the fitting importation pressure" begin
    opening = Date(2013, 1, 7)
    dates = opening:Day(1):(opening + Day(13))
    demography = Demography(collect(100_000.0:1_000.0:114_000.0), fill(1_000.0, 14))
    weeks = [GeographicWeek(dates[first(days)], dates[last(days)], days, 5)
             for days in (1:7, 8:14)]
    target = GeographicTarget("JP-01", "JP", dates, (), demography, true, weeks)
    model = RenewalModel(DiscreteDelay([1.0]; first_lag=2), DiscreteDelay([1.0]; first_lag=5))
    delay = DiscreteDelay([1.0]; first_lag=1)
    parameters = GeographicLocalParameters(log(1.2), 0.8, 0.0, log(0.1))
    importation_fraction = 2e-6

    training = training_reports(Float64[], zeros(0, length(dates)), demography, model, delay;
        intercept=parameters.log_baseline, susceptible_fraction=parameters.susceptible_fraction,
        prehistory_daily_fraction=parameters.prehistory_daily_fraction,
        log_reporting=parameters.log_reporting_scale, waning=0, importation_fraction)
    predictions = geographic_renewal_predictions(target, parameters, zeros(length(dates)),
        model, delay, 10.0; importation_fraction)

    for week in weeks
        key = (target.id, week.start_date, week.end_date)
        @test predictions[key].distribution.mu ≈ week.denominator * sum(training.daily[week.days])
    end
    crash = Demography(vcat(100_000.0, fill(0.01, 14)), zeros(14))
    unavailable = GeographicTarget(target.id, "JP", dates, (), crash, true, weeks)
    @test ismissing(geographic_renewal_predictions(unavailable, parameters, zeros(14),
                                                   model, delay, 10.0; importation_fraction))
end
