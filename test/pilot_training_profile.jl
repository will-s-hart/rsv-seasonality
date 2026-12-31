# Optional analysis-environment tests, separate from the dependency-free package.
using Test
include("../scripts/pilot_training_country_contrast.jl")

# The sensitivity includes the recovery stack, which loads its own fitter.
module HarmonicStartTests
include("pilot_harmonic_starts.jl")
end

include("location_gradient.jl")

# The M10 tests load the fitter and the M9 reader in their own namespace.
module ClimateFitTests
include("m10_fit.jl")
end

# Exercise the simulator and the regional fitter together on the same draw.
module PanelRecoveryTests
include("m12_panel_recovery.jl")
end

include("m13_figure_example.jl")

@testset "Training fit configuration" begin
    example = joinpath(@__DIR__, "..", "configs", "m4", "linear-temporal.toml")
    config = TOML.parsefile(example)
    @test config["locations"] == collect(IDS)
    @test config["seed"] == SEED
    parsed = read_pilot_run_config(example, (variant=String,);
        optional=(japan_law=String, pcr_law=String, lag_days=Int, locations=Vector, screen=String,
                  history_max=Real, seed=Int, starts=Int, maximum_iterations=Int))
    @test parsed.config == config
    @test parsed.sha256 == digest(example)
    @test read_training_fit_configuration(example).config == config

    mktempdir() do directory
        path = joinpath(directory, "config.toml")
        output = joinpath(directory, "output")
        invalid = [Dict(k => v for (k, v) in config if k != "lag_days")]
        for (field, value) in (("lag", 0), ("lag_days", 2.5), ("seed", -1), ("starts", false),
                               ("screen", "unflagged"), ("locations", [1]), ("locations", ["JP-01", "JP-01"]),
                               ("history_max", true), ("history_max", 0), ("l2_penalty", 1.0),
                               ("variant", "shared_neural"), ("reproduction_number_floor", true),
                               ("reproduction_number_floor", 0), ("reproduction_number_floor", -1),
                               ("reproduction_number_floor", 6), ("reproduction_number_floor", Inf),
                               ("reproduction_number_floor", NaN))
            push!(invalid, merge(config, Dict(field => value)))
        end
        for settings in invalid
            open(io -> TOML.print(io, settings), path, "w")
            @test_throws ArgumentError run_configured_training_fit("missing", "missing", output, path)
        end
        @test !ispath(output)
        open(io -> TOML.print(io, merge(config, Dict("reproduction_number_floor" => 0.5))), path, "w")
        @test read_training_fit_configuration(path).config["reproduction_number_floor"] == 0.5
    end
end

@testset "Observation export for a named pilot fold" begin
    @test observation_export_target(IDS) == "none"
    for held in IDS
        @test observation_export_target(filter(!=(held), IDS)) == held
    end
    @test observation_export_target(["hhs1", "hhs5"]) == "japan"
    @test observation_export_target(["JP-47", "JP-01"]) == "us"
    @test observation_export_target(["hhs1", "JP-01"]) == "none"
    @test observation_export_target(["JP-01"]) == "none"
end

@testset "Isolated retained observations use native role-specific weeks" begin
    header = "location_id,source_id,source_version,source_week_code,week_start,week_end,first_model_day,last_model_day,strict_period,denominator_kind,denominator,count"
    function week_row(id, start, role)
        first_day = Dates.value(start - Geo.opening(id)) + 1
        source, exposure = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites") :
                                             ("NREVSS:52kb-ccu2", "reported_tests")
        join((id, source, "fixture", "fixture", start, start + Day(6), first_day, first_day + 6,
              role, exposure, 20, 5), ',')
    end
    japan, us = "JP-01", "hhs5"
    locations = (japan, us)
    japan_train = week_row(japan, Date(2016, 12, 19), "train")
    us_train = week_row(us, Date(2016, 12, 18), "train")
    japan_tune = week_row(japan, Date(2017, 1, 2), "tune")
    us_tune = week_row(us, Date(2017, 1, 1), "tune")
    table(rows...) = join((header, rows..., ""), '\n')
    mktempdir() do directory
        training, tuning = joinpath.(directory, ("training.csv", "tuning.csv"))
        write(training, table(us_train, japan_train))
        write(tuning, table(japan_tune, us_tune))
        files, args = fit_observation_args(["--retained-observations", directory, training, tuning, "weather"]; tuning=true)
        @test args == ["weather"]
        @test fit_observation_args(["bundle", "weather"]) == ("bundle", ["weather"])
        loaded = fit_observations(files, "baseline", locations; tuning=true)
        @test loaded.digests == Dict("training_observations_sha256" => digest(training),
                                     "tuning_observations_sha256" => digest(tuning))
        @test loaded.demography == directory
        @test [(r["location_id"], r["strict_period"]) for r in loaded.rows] ==
              [(japan, "train"), (us, "train"), (japan, "tune"), (us, "tune")]
        training_only, _ = fit_observation_args(["--retained-observations", directory, training, "weather"])
        @test length(fit_observations(training_only, "baseline", locations).rows) == 2
        @test_throws ArgumentError fit_observations(training_only, "baseline", locations; tuning=true)

        for invalid in (table(japan_tune, us_tune),
                        table(week_row(japan, Date(2016, 12, 26), "train"), us_train),
                        table(week_row(japan, Date(2016, 12, 18), "train"), us_train),
                        table(japan_train, japan_train, us_train),
                        table(japan_train, week_row("hhs1", Date(2016, 12, 18), "train")),
                        table(japan_train, replace(us_train, "reported_tests,20,5" => "reported_tests,0,0")),
                        table(japan_train))
            write(training, invalid)
            @test_throws ArgumentError fit_observations(files, "baseline", locations)
        end
        write(training, table(us_train, japan_train))
        write(tuning, table(japan_tune))
        @test_throws ArgumentError fit_observations(files, "baseline", locations; tuning=true)
    end

    @testset "Profile CLI and run record with isolated training observations" begin
        @test profile_arguments(["bundle", "weather", "output"]) ==
              (("bundle", "weather", "output"), (; screen="baseline", lag=0, starts=6, iterations=500))
        mktempdir() do directory
            training, weather, output = joinpath.(directory, ("training.csv", "weather.csv", "profile"))
            rows = [week_row(id, Geo.opening(id) + Week(1), "train") for id in IDS]
            write(training, table(reverse(rows)...))
            args = ["--retained-observations", directory, training, weather, output, "baseline", "7", "8", "1000"]
            input, options = profile_arguments(args)
            @test input[1] isa RetainedObservationFiles && input[1].tuning === nothing
            @test input[2:3] == (weather, output)
            @test options == (; screen="baseline", lag=7, starts=8, iterations=1000)
            @test_throws ArgumentError profile_arguments(args[1:4])
            write(weather, "unverified weather")
            # A valid retained export reaches the normal weather pin check.
            @test_throws "Regional CSV digest mismatch" run_profiles(input...; options...)
            @test !ispath(output)

            loaded = fit_observations(first(input), options.screen, IDS)
            panel = map(IDS, loaded.rows) do id, row
                (; id, days=Geo.opening(id):Day(1):Date(row["week_end"]), demography_sha256="fixture")
            end
            ref = (; centre=[0.0, 0.0], scale=[1.0, 1.0])
            geo = (; weak=[0.0, 0.0, 1.0], singular=1.0, rms_per_unit=0.1)
            origin = (; weights=zeros(3), score=0.0)
            mkpath(output)
            write(joinpath(output, "training-observations.csv"), loaded.training)
            write_profile_record(output, loaded.digests, panel, ref, geo, origin;
                                 options..., started_at=now(UTC))
            record = TOML.parsefile(joinpath(output, "run.toml"))
            @test record["training_observations_sha256"] == digest(training) ==
                  record["output_sha256"]["training-observations.csv"]
            @test !haskey(record, "weekly_sha256")
            @test !haskey(record, "tuning_observations_sha256")
            @test record["weather_sha256"] == Geo.REGIONAL_SHA
            @test record["locations"] == collect(IDS)
            @test record["japan_nb2_shape"] == JAPAN_SHAPE && record["japan_site_adjustment"] == "none"
            @test record["pcr_laws"] == ["binomial", "beta_binomial"]
            @test record["history_max"] == HISTORY_MAX && record["local_upper_bounds"] == LOCAL_UPPER
        end
    end

    @testset "Country contrast with one pilot location omitted" begin
        mktempdir() do directory
            training, weather, output = joinpath.(directory, ("training.csv", "weather.csv", "contrast"))
            args = ["--retained-observations", directory, training, weather, output]
            @test last(country_contrast_arguments(args)) ==
                  (; starts=8, iterations=1000, japan_shape=nothing, omitted_location=nothing, omitted_year=nothing, local_japan_shapes=false)
            @test last(country_contrast_arguments([args; "--fixed-japan-shape"; "3.5"])) ==
                  (; starts=8, iterations=1000, japan_shape=3.5, omitted_location=nothing, omitted_year=nothing, local_japan_shapes=false)
            @test last(country_contrast_arguments([args; "--local-japan-shapes"])).local_japan_shapes
            files = first(first(country_contrast_arguments(args)))
            @test_throws ArgumentError run_training_country_contrast(files, weather, output;
                local_japan_shapes=true, japan_shape=3.5)
            @test_throws ArgumentError run_training_country_contrast(files, weather, output;
                local_japan_shapes=true, omitted_location="JP-01")
            write(weather, "unverified weather")

            for (option, omitted, retained_ids) in (("--omit-hokkaido", "JP-01", ("JP-47", "hhs1", "hhs5")),
                                                    ("--omit-okinawa", "JP-47", ("JP-01", "hhs1", "hhs5")),
                                                    ("--omit-hhs1", "hhs1", ("JP-01", "JP-47", "hhs5")),
                                                    ("--omit-hhs5", "hhs5", ("JP-01", "JP-47", "hhs1")))
                input, options = country_contrast_arguments([args; "2"; "5"; option])
                @test options == (; starts=2, iterations=5, japan_shape=nothing, omitted_location=omitted, omitted_year=nothing, local_japan_shapes=false)
                retained = [week_row(id, Geo.opening(id) + Week(1), "train")
                            for id in retained_ids]
                extra = week_row(omitted, Geo.opening(omitted) + Week(1), "train")
                write(training, table(retained..., extra))
                @test_throws "unexpected location $omitted in retained train observations" run_training_country_contrast(input...; options...)
                write(training, table(retained...))
                @test_throws "Regional CSV digest mismatch" run_training_country_contrast(input...; options...)
                @test !ispath(output)
            end
            input, options = country_contrast_arguments([args; "--omit-year"; "2013"])
            @test options == (; starts=8, iterations=1000, japan_shape=nothing, omitted_location=nothing, omitted_year=2013, local_japan_shapes=false)
            @test_throws "omit a calendar year from the pilot training window" run_training_country_contrast(input...; omitted_year=2017)
            @test_throws "the year omission uses all four locations and refits both dispersions" run_training_country_contrast(input...; options..., omitted_location="JP-01")
            @test_throws "with a common Japan shape" run_training_country_contrast(input...; options..., local_japan_shapes=true)
        end
    end
end

@testset "Country contrast omits native weeks by midpoint and keeps propagation" begin
    for (id, start, omitted_year, keep) in (("JP-01", Date(2013, 12, 23), 2013, [2, 3]),
                                             ("hhs1", Date(2013, 12, 22), 2013, [2, 3]),
                                             ("hhs5", Date(2015, 12, 20), 2016, [1, 2]))
        days = start:Day(1):start+Day(20)
        features = [sin(t / (8 + 2k)) for k in 1:2, t in eachindex(days)]
        demo = constant_demography(100_000.0, length(days); births_per_day=5)
        weeks = [1:7, 8:14, 15:21]
        observations = Geo.is_japan(id) ?
            [JapanObservation(i, SentinelSites(25 + i, ReportingUnknown)) for i in 1:3] :
            [USObservation(PCR, i, ReportedTests(PCR, 100 + i)) for i in 1:3]
        row = (; id, days, features, demo, weeks, observations, weights=1:2,
               constants=[1.0, 2.0, 3.0], rows=days[first.(weeks)])
        retained = only(omit_country_training_year([row], omitted_year))
        @test retained.days === days && retained.demo === demo && retained.features === features
        @test all(key -> getproperty(retained, key) == getproperty(row, key)[keep],
                  (:weeks, :observations, :constants, :rows))
        nuisance = [log(1.8), 0.55, log(1e-4), -6.0]
        complete_means, _ = fit_expected_reports(row, [0.2, -0.1], nuisance, true)
        kept_means, _ = fit_expected_reports(retained, [0.2, -0.1], nuisance, true)
        @test kept_means == complete_means[keep]
    end
end

@testset "Fast and recurrence likelihoods, AD and profile geometry" begin
    for count in (0, 1, 20, 500)
        obs = JapanObservation(count, SentinelSites(100, ReportingUnknown))
        constant = observation_loglikelihood(obs, NB2(1.0, JAPAN_SHAPE)) -
                   (count * log(1 / JAPAN_SHAPE) - (count + JAPAN_SHAPE) * log1p(1 / JAPAN_SHAPE))
        for mean in (0.01, 10., 1000.)
            @test fast_mass(obs, mean, constant, nothing) ≈ observation_loglikelihood(obs, NB2(mean, JAPAN_SHAPE)) atol=1e-9
        end
    end
    for n in (10, 1000, 10_000), count in (0, 1, n ÷ 3, n)
        obs = USObservation(PCR, count, ReportedTests(PCR, n))
        constant = observation_loglikelihood(obs, BinomialPositivity(0.5)) + n * log(2)
        for probability in (0.001, 0.1, 0.9), concentration in (0.05, 20., 350., 1e6)
            mean = probability / (1 - probability) * n
            exact = observation_loglikelihood(obs, BetaBinomialPositivity(probability, concentration))
            @test fast_mass(obs, mean, constant, concentration) ≈ exact atol=1e-7 rtol=1e-11
            gradient = ForwardDiff.gradient(x -> fast_mass(obs, exp(x[1]), constant, exp(x[2])), log.([mean, concentration]))
            @test all(isfinite, gradient)
        end
    end
    p = [0.2, -0.4, 0.3, -1.0, 0.2, 0.5, -0.6, 0.8, -0.2, 0.4, 0.1,
         -0.1, 0.4, -0.5, 0.2, 0.1, 0.8, -0.4, 0.2, 0.6]
    constraint = normalize([0.3, -0.8, 0.5])
    affine = (offset=0.1 * constraint, basis=nullspace(reshape(constraint,1,:)))
    parameters = parameter_map(p[1:19], affine, true)
    @test dot(constraint, parameters.weights) ≈ 0.1
    @test all(all(LOCAL_LOWER .< values .< LOCAL_UPPER) for values in parameters.locals)
    @test KAPPA_BOUNDS[1] < parameters.concentration < KAPPA_BOUNDS[2]
end

@testset "Unrestricted fit with training observation laws" begin
    days = Date(2013, 1, 1):Day(1):Date(2013, 3, 11)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weather = [sin(t / (8 + 2k)) for k in 1:2, t in eachindex(days)]
    weeks = [i:i+6 for i in 1:7:length(days)]
    japan = [JapanObservation(3i, SentinelSites(25 + 4i, ReportingUnknown)) for i in eachindex(weeks)]
    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
    local_parameters = [log(1.8), 0.55, log(1e-4), -6.0]
    raw = map(zip(("JP-47", "hhs5"), (japan, pcr))) do (id, observations)
        constants = Geo.is_japan(id) ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2) for o in pcr]
        (; id, days, weeks, demo, features=weather, standardised_weather=weather, observations, constants)
    end
    harmonic = training_fit_panel(raw, "no_climate")
    @test harmonic[1].weights == 1:4 && harmonic[2].weights == 5:8
    @test harmonic[1].features[:, 1] == [0, 1, 0, 1]
    @test training_fit_panel(raw, "fixed_mixed")[2].weights == [1, 3]
    @test training_fit_panel(raw[2:2], "fixed_mixed")[1].weights == 1:2

    @testset "Calendar renewal designs nest constant transmission" begin
        constant = training_fit_panel(raw, "constant")
        shared = training_fit_panel(raw, "shared_harmonics")
        annual = training_fit_panel(raw, "annual_harmonics")
        @test all(row -> isempty(row.weights) && size(row.features) == (0, length(days)), constant)
        @test all(row -> row.weights == 1:4, shared)
        @test getproperty.(annual, :weights) == [1:2, 3:4]
        @test getproperty.(shared, :features) == getproperty.(harmonic, :features)
        @test all(row -> row.features == harmonic[1].features[1:2, :], annual)

        floor = 0.5
        starts = training_starts(constant, 0, true, true; starts=24, seed=SEED,
                                 reproduction_number_floor=floor)
        @test length(starts) == 24
        point = first(starts)
        decoder(n) = training_decoder(n, length(raw), true, true; reproduction_number_floor=floor)
        loss(z) = training_objective(constant, decoder(0)(z), true)
        for nested in (shared, annual)
            nweights = training_weight_count(nested)
            lifted = [zeros(nweights); point]
            @test training_objective(nested, decoder(nweights)(lifted), true) == loss(point)
        end
        gradient = ForwardDiff.gradient(loss, point)
        finite_difference = map(eachindex(point)) do j
            step = zeros(length(point))
            step[j] = 1e-5
            (loss(point + step) - loss(point - step)) / 2e-5
        end
        @test gradient ≈ finite_difference atol=1e-6 rtol=1e-5
    end

    panel = training_fit_panel(raw, "linear")
    initial = [0.2, -0.1, log(10.0), log(200.0)]
    parameters(z) = (; weights=z[1:2], locals=[local_parameters, local_parameters],
                     shape=exp(z[3]), concentration=exp(z[4]))
    fit = parameters(initial)
    means, _ = fit_expected_reports(panel[1], fit.weights, local_parameters, true)
    per_site, _ = fit_expected_reports(panel[1], fit.weights, local_parameters, false)
    @test means ≈ per_site .* [o.sites.network_sites for o in japan]
    exact = sum(zip(panel, fit.locals)) do (row, nuisance)
        means, _ = fit_expected_reports(row, fit.weights, nuisance, true)
        sum(exact_training_mass(obs, mean, fit) for (obs, mean) in zip(row.observations, means))
    end
    f(z) = training_objective(panel, parameters(z), true)
    @test f(initial) ≈ -exact atol=1e-9
    fd = map(eachindex(initial)) do k
        step = zeros(length(initial))
        step[k] = 1e-5
        (f(initial + step) - f(initial - step)) / 2e-5
    end
    @test ForwardDiff.gradient(f, initial) ≈ fd atol=1e-6 rtol=1e-5

    @testset "Fixed-mixed country profile" begin
        fixed = training_fit_panel(raw, "fixed_mixed")
        unrestricted = training_decoder(3, length(fixed), true, true)
        full = vcat([0.2, -0.1, 0.3], encode_local(local_parameters), encode_local(local_parameters),
                    unbound(log(10.0), log.(JAPAN_SHAPE_BOUNDS)...),
                    unbound(log(200.0), log.(KAPPA_BOUNDS)...))
        original = unrestricted(full)
        free = country_profile_start(full)
        for difference in (-0.3, 0.0, 0.3)
            decode = country_profile_decoder(length(fixed), difference)
            constrained = decode(free)
            @test constrained.weights[1] == original.weights[1]
            @test mean(constrained.weights[2:3]) ≈ mean(original.weights[2:3])
            @test constrained.weights[3] - constrained.weights[2] ≈ difference atol=1e-14
            @test constrained.locals == original.locals
            @test constrained.shape == original.shape
            @test constrained.concentration == original.concentration
        end
        equal = country_profile_decoder(length(fixed), 0.0)(free)
        @test equal.weights[2] == equal.weights[3]
        pooled = (; equal..., weights=equal.weights[1:2])
        @test training_objective(fixed, equal, true) == training_objective(panel, pooled, true)

        decode = country_profile_decoder(length(fixed), 0.3)
        loss(z) = training_objective(fixed, decode(z), true)
        profile_fd = map(eachindex(free)) do k
            step = zeros(length(free))
            step[k] = 1e-5
            (loss(free + step) - loss(free - step)) / 2e-5
        end
        @test ForwardDiff.gradient(loss, free) ≈ profile_fd atol=1e-6 rtol=1e-5

        @testset "Common fixed Japan shape" begin
            parent_starts = training_starts(fixed, 3, true, true; starts=2, seed=SEED)
            fixed_starts = fixed_shape_country_starts(fixed, 2)
            fixed_decode = country_training_decoder(length(fixed), original.shape)
            equal_decode = country_profile_decoder(length(fixed), 0.0; japan_shape=original.shape)
            for (parent, start) in zip(parent_starts, fixed_starts)
                baseline = unrestricted(parent)
                fit = fixed_decode(start)
                equal_fit = equal_decode(country_profile_start(start))
                @test length(start) == length(parent) - 1
                @test fit.weights == baseline.weights
                @test equal_fit.weights[2] == equal_fit.weights[3]
                @test fit.locals == equal_fit.locals == baseline.locals
                @test fit.concentration == equal_fit.concentration == baseline.concentration
                @test fit.shape === equal_fit.shape === original.shape
            end

            fixed_start = deleteat!(copy(full), length(full) - 1)
            for (decoder, initial) in ((fixed_decode, fixed_start),
                                       (equal_decode, country_profile_start(fixed_start)))
                objective(z) = training_objective(fixed, decoder(z), true)
                finite_difference = map(eachindex(initial)) do k
                    step = zeros(length(initial))
                    step[k] = 1e-5
                    (objective(initial + step) - objective(initial - step)) / 2e-5
                end
                @test ForwardDiff.gradient(objective, initial) ≈ finite_difference atol=1e-6 rtol=1e-5
            end
        end
    end

    @testset "Location-specific dispersion follows the country code after renaming" begin
        function labelled_panel(jp_id, us_id)
            training_fit_panel([(; raw[1]..., id=jp_id, country_code="JP"),
                                (; raw[2]..., id=us_id, country_code="US")], "linear")
        end
        function labelled_fit(id, shape=3.5)
            (; weights=[0.2, -0.1], locals=[local_parameters, local_parameters],
               shape=NamedTuple{(Symbol(id),)}((shape,)), concentration=200.0)
        end

        original = labelled_panel("JP-01", "hhs5")
        original_fit = labelled_fit("JP-01")
        loss = training_objective(original, original_fit, true)
        bounds = training_bound_diagnostics(original, original_fit, LOCAL_LOWER)
        renamed = labelled_panel("site-1", "hhs5")
        renamed_fit = labelled_fit("site-1")
        @test training_objective(renamed, renamed_fit, true) == loss
        for d in bounds
            get(d, "location_id", nothing) == "JP-01" && (d["location_id"] = "site-1")
        end
        @test training_bound_diagnostics(renamed, renamed_fit, LOCAL_LOWER) == bounds
        shape_bound = only(filter(d -> d["parameter"] == "log_japan_nb2_shape", bounds))
        @test shape_bound["location_id"] == "site-1"
        loglik(x) = -training_objective(renamed, labelled_fit("site-1", exp(x)), true)
        x, h = log(3.5), 1e-5
        @test shape_bound["log_likelihood_derivative"] ≈ (loglik(x+h) - loglik(x-h)) / (2h) atol=1e-6

        # A US row with a Japanese-looking ID must still use PCR concentration.
        @test training_objective(labelled_panel("site-1", "JP-02"), renamed_fit, true) == loss
        mktempdir() do output
            result = (; renamed_fit..., score=-loss, iterations=0, gradient_maximum=Inf)
            total = write_training_fit(output, renamed, result, [result], Dict{String,Any}())
            @test total ≈ -loss atol=1e-9
            saved = TOML.parsefile(joinpath(output, "parameters.toml"))
            @test saved["japan_nb2_shape_by_location"] == Dict("site-1" => 3.5)
            rows = plain_csv(read(joinpath(output, "locations.csv"), String))
            @test first(rows)["location_id"] == "site-1"
            means, _ = fit_expected_reports(first(original), original_fit.weights, local_parameters, true)
            expected = sum(observation_loglikelihood(o, NB2(m, 3.5)) for (o, m) in zip(japan, means))
            @test parse(Float64, first(rows)["log_likelihood"]) ≈ expected atol=1e-9
        end
    end

    @testset "Location-specific Japan shapes" begin
        hokkaido = (; raw[1]..., id="JP-01")
        fixed = training_fit_panel([hokkaido, raw...], "fixed_mixed")
        common_decode = country_training_decoder(length(fixed), nothing)
        local_decode = country_training_decoder(length(fixed), nothing; local_japan_shapes=true)
        equal_decode = country_profile_decoder(length(fixed), 0.0; local_japan_shapes=true)
        common_z = only(training_starts(fixed, 3, true, true; starts=1, seed=SEED))
        local_z = only(local_shape_country_starts(fixed, 1))
        common = common_decode(common_z)
        @test training_objective(fixed, local_decode(local_z), true) == training_objective(fixed, common, true)

        local_z[2:3] .= [-0.1, 0.3]
        local_z[end - 1] = unbound(log(3.5), log.(JAPAN_SHAPE_BOUNDS)...)
        fit = local_decode(local_z)
        @test fit.shape[Symbol("JP-01")] == common.shape
        @test fit.shape[Symbol("JP-47")] ≈ 3.5
        equal_z = country_profile_start(local_z)
        equal = equal_decode(equal_z)
        @test equal.weights[2] == equal.weights[3]
        @test equal.locals == fit.locals
        @test equal.shape == fit.shape
        @test equal.concentration == fit.concentration

        for (decode, z) in ((local_decode, local_z), (equal_decode, equal_z))
            objective(p) = training_objective(fixed, decode(p), true)
            finite_difference = map(eachindex(z)) do k
                step = zeros(length(z))
                step[k] = 1e-5
                (objective(z + step) - objective(z - step)) / 2e-5
            end
            @test ForwardDiff.gradient(objective, z) ≈ finite_difference atol=1e-6 rtol=1e-5
        end

        local_scores = map(zip(fixed, fit.locals), (common.shape, 3.5, nothing)) do (row, nuisance), shape
            means, _ = fit_expected_reports(row, fit.weights, nuisance, true)
            dispersion = (; shape, fit.concentration)
            sum(exact_training_mass(obs, expected, dispersion) for (obs, expected) in zip(row.observations, means))
        end
        @test training_objective(fixed, fit, true) ≈ -sum(local_scores) atol=1e-9
        mktempdir() do directory
            fit_result = (; fit..., score=sum(local_scores), iterations=0, gradient_maximum=0.0)
            score = write_training_fit(directory, fixed, fit_result, [fit_result], Dict{String,Any}(); by_year=true)
            @test score ≈ sum(local_scores) atol=1e-9
            years = plain_csv(read(joinpath(directory, "location_years.csv"), String))
            @test [row["location_id"] for row in years] == [row.id for row in fixed]
            @test all(row -> row["year"] == "2013" && parse(Int, row["training_weeks"]) == length(weeks), years)
            @test [parse(Float64, row["log_likelihood"]) for row in years] ≈ local_scores atol=1e-9
            parameters = TOML.parsefile(joinpath(directory, "parameters.toml"))
            @test parameters["japan_nb2_shape_by_location"] ==
                  Dict("JP-01" => fit.shape[Symbol("JP-01")], "JP-47" => fit.shape[Symbol("JP-47")])
        end
    end

    reference = hcat(weather, weather .+ 0.1)
    neural = training_fit_panel(raw, "shared_neural"; hidden_units=2, reference)
    @test all(row -> row.weights == 1:8, neural)
    neural_initial = [0.3, -0.4, 0.2, 0.5, -0.1, 0.2, 0.7, -0.2, log(10.0), log(200.0)]
    neural_parameters(z) = (; weights=z[1:8], locals=[local_parameters, local_parameters],
                            shape=exp(z[9]), concentration=exp(z[10]))
    l2 = 1.5
    penalized(z) = training_objective(neural, neural_parameters(z), true; l2_penalty=l2)
    unpenalized = training_objective(neural, neural_parameters(neural_initial), true)
    @test penalized(neural_initial) ≈ unpenalized + l2 * sum(abs2, neural_initial[1:8])
    neural_fd = map(eachindex(neural_initial)) do k
        step = zeros(length(neural_initial))
        step[k] = 1e-5
        (penalized(neural_initial + step) - penalized(neural_initial - step)) / 2e-5
    end
    @test ForwardDiff.gradient(penalized, neural_initial) ≈ neural_fd atol=1e-6 rtol=1e-5
    @test isnothing(check_neural_settings("shared_neural", 2, l2))
    @test_throws ArgumentError check_neural_settings("shared_neural", 1, l2)
    @test_throws ArgumentError check_neural_settings("shared_neural", 2, Inf)
    @test_throws ArgumentError check_neural_settings("linear", 2, l2)

    mixed = training_fit_panel(raw, "country_mixed_neural"; hidden_units=2, reference)
    @test all(row -> row.weights == 1:10, mixed)
    @test_throws ArgumentError training_fit_panel(raw[1:1], "country_mixed_neural"; hidden_units=2, reference)
    common = neural_initial[1:8]
    for (shared_row, mixed_row) in zip(neural, mixed)
        shared_means, _ = fit_expected_reports(shared_row, common, local_parameters, true)
        mixed_means, _ = fit_expected_reports(mixed_row, vcat(common, zeros(2)), local_parameters, true)
        @test mixed_means ≈ shared_means
    end
    deviation = [0.12, -0.08]
    mixed_initial = vcat(common, deviation, neural_initial[9:10])
    mixed_parameters(z) = (; weights=z[1:10], locals=[local_parameters, local_parameters],
                            shape=exp(z[11]), concentration=exp(z[12]))
    deviation_l2 = 4 * l2
    mixed_loss(z) = training_objective(mixed, mixed_parameters(z), true;
                                      l2_penalty=l2, deviation_l2_penalty=deviation_l2)
    @test mixed_loss(mixed_initial) ≈ training_objective(mixed, mixed_parameters(mixed_initial), true) +
                                    l2 * sum(abs2, common) + deviation_l2 * sum(abs2, deviation)
    mixed_fd = map(eachindex(mixed_initial)) do k
        step = zeros(length(mixed_initial))
        step[k] = 1e-5
        (mixed_loss(mixed_initial + step) - mixed_loss(mixed_initial - step)) / 2e-5
    end
    @test ForwardDiff.gradient(mixed_loss, mixed_initial) ≈ mixed_fd atol=1e-6 rtol=1e-5
    @test isnothing(check_neural_settings("country_mixed_neural", 2, l2, deviation_l2))
    @test_throws ArgumentError check_neural_settings("country_mixed_neural", 2, l2)
    @test_throws ArgumentError check_neural_settings("country_mixed_neural", 2, l2, l2)
    @test_throws ArgumentError check_neural_settings("country_mixed_neural", 2, l2, Inf)
    @test_throws ArgumentError check_neural_settings("shared_neural", 2, l2, deviation_l2)

    @testset "Reproduction-number floor and decoded likelihood gradients" begin
        nweights, nlocations = 2, length(panel)
        default_starts = training_starts(panel, nweights, true, true; starts=3, seed=SEED)
        @test default_starts == training_starts(panel, nweights, true, true; starts=3, seed=SEED,
                                                reproduction_number_floor=1.05)
        default_decode = training_decoder(nweights, nlocations, true, true)
        @test default_decode(first(default_starts)) ==
              training_decoder(nweights, nlocations, true, true; reproduction_number_floor=1.05)(first(default_starts))
        @test default_decode(first(default_starts)).locals[1] == decode_local(first(default_starts)[3:6])

        floor = 0.5
        lower = training_local_lower_bounds(floor)
        decode = training_decoder(nweights, nlocations, true, true; reproduction_number_floor=floor)
        starts = training_starts(panel, nweights, true, true; starts=3, seed=SEED, reproduction_number_floor=floor)
        for (default, lowered) in zip(default_starts, starts)
            @test default_decode(default).locals[1] ≈ decode(lowered).locals[1]
            @test default_decode(default).locals[2] ≈ decode(lowered).locals[2]
        end
        @test decode_local(encode_local([log(0.7), local_parameters[2:end]...], lower), lower)[1] ≈ log(0.7)

        z = copy(first(starts))
        z[3] = z[6] = -1000.0  # Japan: log R and reporting scale at their lower bounds.
        z[end] = -1000.0      # US: the concentration is at its lower bound.
        decoded = decode(z)
        @test decoded.locals[1][1] == log(floor)
        @test default_decode(z).locals[1][1] == log(1.05)
        @test ForwardDiff.gradient(q -> training_objective(panel, decode(q), true), z)[6] == 0
        bounds = training_bound_diagnostics(panel, decoded, lower)
        @test length(bounds) == 4nlocations + 2
        @test bounds[1]["relative_position"] == 0.0
        @test bounds[1]["bound"] == "lower"
        @test bounds[4]["status"] == "saturated_transform"
        @test bounds[end]["flagged"]

        point = vcat(decoded.locals..., log(decoded.shape), log(decoded.concentration))
        decoded_likelihood(x) = -training_objective(panel,
            (; decoded.weights, locals=[x[1:4], x[5:8]], shape=exp(x[9]), concentration=exp(x[10])), true)
        fd = map(eachindex(point)) do k
            step = zeros(length(point))
            step[k] = 1e-5
            (decoded_likelihood(point + step) - decoded_likelihood(point - step)) / 2e-5
        end
        @test getindex.(bounds, "log_likelihood_derivative") ≈ fd atol=1e-6 rtol=1e-5

        at_bound = (; decoded..., score=decoded_likelihood(point), iterations=0, gradient_maximum=0.0)
        mktempdir() do output
            write_training_fit(output, panel, at_bound, [at_bound], Dict{String,Any}();
                               reproduction_number_floor=floor)
            saved = TOML.parsefile(joinpath(output, "run.toml"))
            @test saved["reproduction_number_floor"] == floor
            @test saved["local_lower_bounds"] == lower
            @test saved["bound_position_tolerance"] == 0.001
            @test saved["bound_derivative_tolerance"] == 1e-4
            @test saved["selected_fit"]["bound_diagnostics"] == bounds
            @test !saved["selected_fit"]["converged"]
            @test !only(saved["start_diagnostics"])["converged"]
        end
        no_shape = training_bound_diagnostics(panel, decoded, lower; japan_shape_fitted=false)
        @test !any(d -> d["parameter"] == "log_japan_nb2_shape", no_shape)

        classify(position, derivative) = training_bound_diagnostic("parameter", position, 0.0, 1.0, derivative)["status"]
        @test classify(0.001, -1.01e-4) == classify(0.999, 1.01e-4) == "active_bound"
        @test classify(0.001, 1.01e-4) == classify(0.999, -1.01e-4) == "saturated_transform"
        @test classify(0.001, -1e-4) == classify(0.999, 1e-4) == "stationary"
        @test classify(0.0011, -1.0) == classify(0.9989, 1.0) == "interior"
    end

    selected, starts = unrestricted_training_fit(panel, "nb2_offset", "beta_binomial"; starts=2, iterations=100)
    @test length(starts) == 2
    @test isfinite(selected.score) && selected.score >= maximum(r -> r.score, starts) - 1e-8
    @test selected.shape > 0 && selected.concentration > 0
    mktempdir() do output
        record = Dict{String,Any}()
        total = write_training_fit(output, panel, selected, starts, record)
        @test total ≈ selected.score atol=1e-6
        saved = TOML.parsefile(joinpath(output, "run.toml"))
        @test getindex.(saved["start_diagnostics"], "objective") == [-r.score for r in starts]
        @test getindex.(saved["start_diagnostics"], "gradient_maximum") == [r.gradient_maximum for r in starts]
        @test saved["selected_fit"]["gradient_maximum"] == selected.gradient_maximum
    end
end

struct TrainingBlockChoices
    choices::Vector{Int}
end

Base.rand(rng::TrainingBlockChoices, ::UnitRange{Int}) = popfirst!(rng.choices)

@testset "Week-block renewal likelihood" begin
    panel = map([("JP-01", Date(2013, 1, 7), 5), ("JP-47", Date(2013, 1, 14), 2),
                 ("hhs5", Date(2013, 1, 6), 5)]) do (id, start, nweeks)
        days = start:Day(1):start+Day(34)
        weeks = [i:i+6 for i in 1:7:7nweeks]
        demo = constant_demography(100_000.0, length(days); births_per_day=5)
        features = reshape(sin.(eachindex(days) ./ 8), 1, :)
        if Geo.is_japan(id)
            observations = [JapanObservation(3i, SentinelSites(18 + 4i, ReportingUnknown))
                            for i in eachindex(weeks)]
            constants = zeros(nweeks)
        else
            observations = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + 6i)) for i in eachindex(weeks)]
            constants = [observation_loglikelihood(obs, BinomialPositivity(0.5)) +
                         obs.denominator.tests * log(2) for obs in observations]
        end
        return (; id, days, weeks, demo, features, weights=1:1, observations, constants)
    end

    # Japan's second location opens one week later and lacks the final block.
    # The US runs on its own calendar and uses an independent block draw.
    groups = [[1, 2], [3]]
    choices = TrainingBlockChoices([1, 1, 3, 2, 2, 3, 3, 3, 3, 1, 2, 3])
    draws = training_week_block_refits(identity, choices, panel, groups; block_weeks=2, draws=2)
    resampled = first(draws)
    @test getproperty.(resampled, :week_weights) == [[2, 2, 0, 0, 1], [2, 0], [0, 0, 2, 2, 1]]
    @test ismissing(last(draws))

    # Hold the fitted parameters fixed when comparing trajectories and means.
    # The duplicated terms below use the independent package observation laws.
    nuisance = [log(1.8), 0.55, log(1e-4), -6.0]
    parameters(z) = (; weights=z[1:1], locals=[[nuisance[1:3]; z[i]] for i in 2:4],
                    shape=exp(z[5]), concentration=exp(z[6]))
    z = [0.17, -6.0, -5.2, -2.0, log(12.0), log(200.0)]
    fit = parameters(z)
    for (row, weighted, local_parameters) in zip(panel, resampled, fit.locals)
        @test weighted.days === row.days && weighted.weeks === row.weeks
        @test weighted.observations === row.observations
        means, trajectory = fit_expected_reports(row, fit.weights, local_parameters, true)
        weighted_means, weighted_trajectory = fit_expected_reports(weighted, fit.weights, local_parameters, true)
        @test weighted_means == means
        @test daily_infections(weighted_trajectory) == daily_infections(trajectory)
        @test length(daily_infections(weighted_trajectory)) == length(row.days)
    end

    function duplicated_loglikelihood(z)
        fit = parameters(z)
        return sum(zip(resampled, fit.locals)) do (row, local_parameters)
            means, _ = fit_expected_reports(row, fit.weights, local_parameters, true)
            weights = row.week_weights
            indices = [i for i in eachindex(weights) for _ in 1:weights[i]]
            sum(exact_training_mass(row.observations[i], means[i], fit) for i in indices)
        end
    end

    l2 = 1.5
    weighted_loss(z) = training_objective(resampled, parameters(z), true; l2_penalty=l2)
    reference_loss(z) = -duplicated_loglikelihood(z) + l2 * abs2(z[1])
    @test weighted_loss(z) ≈ reference_loss(z) atol=1e-8 rtol=0
    finite = map(eachindex(z)) do i
        step = zeros(length(z))
        step[i] = 1e-5
        (reference_loss(z + step) - reference_loss(z - step)) / 2e-5
    end
    @test ForwardDiff.gradient(weighted_loss, z) ≈ finite atol=1e-6 rtol=1e-5

    # The fast PCR log mass would throw here if evaluated with zero exposure.
    us = last(resampled)
    observations = copy(us.observations)
    observations[1] = USObservation(PCR, 0, ReportedTests(PCR, 0))
    bad = (; us..., observations)
    score(row) = training_location_loglikelihood(row, fit.weights, last(fit.locals),
                                                  true, fit.shape, fit.concentration; waning=WANING)
    @test score(bad) == score(us)
    @test_throws ArgumentError score((; bad..., week_weights=ones(Int, length(us.weeks))))

    all_once = only(training_week_block_refits(identity, TrainingBlockChoices([1, 2, 3, 1, 2, 3]),
                                              panel, groups; block_weeks=2, draws=1))
    @test training_objective(all_once, fit, true; l2_penalty=l2) ==
          training_objective(panel, fit, true; l2_penalty=l2)

    # Exercise the production optimiser and score the selected endpoint on the draw.
    refitted = only(training_week_block_refits(TrainingBlockChoices([1, 1, 3, 2, 2, 3]),
                                               panel, groups; block_weeks=2, draws=1) do weighted
        first(unrestricted_training_fit(weighted, "nb2_offset", "beta_binomial";
                                        starts=1, iterations=3, l2_penalty=l2))
    end)
    @test isfinite(refitted.score)
    @test -refitted.score ≈ training_objective(resampled, refitted, true; l2_penalty=l2) atol=1e-6
end

@testset "Seeded likelihood recovery with nuisance refits" begin
    # Short synthetic panel; known feature and nuisance values generate integer
    # expectations close enough to test optimizer and constrained refits together.
    demo = constant_demography(100_000., 140; births_per_day=5)
    features = [0.8sin(t / 19) + 0.2cos(t / 3) for k in 1:2, t in 1:140]
    features[2,:] .= [0.4cos(t / 23) - 0.3sin(t / 9) for t in 1:140]
    weeks = [i:i+6 for i in 1:7:134]
    truth = (weights=[0.15, -0.1, 0.2], locals=[[log(1.8),0.55,log(1e-4),-2.0] for _ in 1:4])
    panel = map(enumerate(IDS)) do (i,id)
        emptyrow = (; id, features, demo, weeks)
        means, _ = local_predictions(emptyrow, truth.weights, truth.locals[i])
        observations = Geo.is_japan(id) ?
            [JapanObservation(round(Int,m), SentinelSites(100,ReportingUnknown)) for m in means] :
            [USObservation(PCR,round(Int,1000m/(m+1000)),ReportedTests(PCR,1000)) for m in means]
        constants = Geo.is_japan(id) ?
            [observation_loglikelihood(o,NB2(1.,JAPAN_SHAPE)) - (o.cases*log(1/JAPAN_SHAPE) -
             (o.cases+JAPAN_SHAPE)*log1p(1/JAPAN_SHAPE)) for o in observations] :
            [observation_loglikelihood(o,BinomialPositivity(.5))+1000log(2) for o in observations]
        (; emptyrow...,observations,constants)
    end
    affine = (offset=truth.weights,basis=zeros(3,0))
    z = encode_fit(truth,affine,false)
    f(z) = (p=parameter_map(z,affine,false);objective(panel,p.weights,p.locals,nothing))
    gradient = ForwardDiff.gradient(f,z)
    # Independent central differences on the complete renewal likelihood.
    finite = map(eachindex(z)) do k
        plus,minus=copy(z),copy(z)
        plus[k]+=1e-5; minus[k]-=1e-5
        (f(plus)-f(minus))/2e-5
    end
    @test gradient ≈ finite rtol=1e-5 atol=1e-5
    hessian = ForwardDiff.hessian(f,z)
    finite_hessian = reduce(hcat,map(eachindex(z)) do k
        plus,minus=copy(z),copy(z)
        plus[k]+=1e-5; minus[k]-=1e-5
        (ForwardDiff.gradient(f,plus)-ForwardDiff.gradient(f,minus))/2e-5
    end)
    @test hessian ≈ finite_hessian rtol=1e-4 atol=1e-4
    fit,runs = fit_model(panel,affine,false,[z .+ .05];iterations=400)
    @test fit.score >= -f(z) - 1e-3
    # The outcome-scale generating means are recovered despite nuisance tradeoffs.
    for (i,row) in enumerate(panel)
        actual,_=local_predictions(row,fit.weights,fit.locals[i])
        expected,_=local_predictions(row,truth.weights,truth.locals[i])
        @test sqrt(mean(abs2, log.(actual ./ expected))) < 0.03
    end
    # Every concurrent optimizer must have its own ForwardDiff scratch storage.
    # Compare the unpolished starts themselves with isolated serial calls.
    starts = [z .+ delta for delta in (.02, -.03, .05, -.01)]
    _, concurrent = fit_model(panel,affine,false,starts;iterations=150)
    sequential = [only(last(fit_model(panel,affine,false,[start];iterations=150))) for start in starts]
    @test getproperty.(concurrent,:score) ≈ getproperty.(sequential,:score) atol=1e-8 rtol=0
    @test getproperty.(concurrent,:gradient_maximum) ≈ getproperty.(sequential,:gradient_maximum) atol=1e-8 rtol=0
end
