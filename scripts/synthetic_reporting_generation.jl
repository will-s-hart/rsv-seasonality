#!/usr/bin/env julia
# Refit the synthetic two-country fixture under reporting and generation-interval errors.
# Usage: julia --startup-file=no --project=. scripts/synthetic_reporting_generation.jl [--seed N]
# With no arguments, fits the five weather seeds in WEATHER_SEEDS. Outputs stay in results/.

include(joinpath(@__DIR__, "synthetic_two_country.jl"))

const WEATHER_SEEDS = 20261130:20261134
const EPOCH_START = Date(2016, 7, 1)
const EPOCH_MULTIPLIER = 1.5
const SHORT_GENERATION_MODEL = RenewalModel(
    discretize_delay(erlang_cdf(8, 5.5), 21; first_lag=1), RECOVERY)
const LONG_GENERATION_MODEL = RenewalModel(
    discretize_delay(erlang_cdf(8, 8.5), 30; first_lag=1), RECOVERY)

function reporting_offsets(input, epoch)
    country = input.location.country
    weeks = WEEKS[country]
    epoch_scale = [DATES[first(week)] >= EPOCH_START ? EPOCH_MULTIPLIER : 1.0 for week in weeks]
    rsv_multiplier = epoch == :japan && country == :japan ? epoch_scale : ones(length(weeks))
    other = epoch == :us && country == :us ? input.other_tests .* epoch_scale : input.other_tests
    return (; rsv_multiplier, other)
end

# Expected log likelihood ratio: how much score is lost relative to the true mean.
# The NB2 shape is fixed. The expectation of its log likelihood ratio uses only the mean.
function expected_reporting_loss(::Val{:japan}, rsv, target, other)
    shape = JAPAN_DISPERSION
    return sum(zip(rsv, target.rsv)) do (predicted, observed)
        change = predicted - observed
        (observed + shape) * log1p(change / (observed + shape)) -
            observed * log1p(change / observed)
    end
end

# With Poisson streams, the expected number of trials in a given week is the sum
# of the two true means. The fitted score still conditions on the number of trials.
function expected_reporting_loss(::Val{:us}, rsv, target, other)
    return sum(zip(rsv, other, target.rsv, target.other)) do (rsv_mean, other_mean, positive, negative)
        p = conditional_test_positivity(rsv_mean, other_mean)
        truth = conditional_test_positivity(positive, negative)
        change = p - truth
        -positive * log1p(change / truth) - negative * log1p(-change / (1 - truth))
    end
end

function fit_expected_location(input, target, offsets, model, climate_scale;
                               intercept_points, tolerance, loss=expected_reporting_loss)
    country = Val(input.location.country)
    function fit_ascertainment(intercept)
        rsv = expected_means(input; intercept, climate_scale, model,
            waning_days=TRUE_WANING_DAYS, ascertainment=1)
        weighted_rsv = rsv .* offsets.rsv_multiplier
        log_rate, score = golden_section_max(log(1e-7), log(0.1); tolerance) do log_rate
            -loss(country, exp(log_rate) .* weighted_rsv, target, offsets.other)
        end
        return (; intercept, log_rate, score)
    end
    intercept, _ = grid_golden_max(a -> fit_ascertainment(a).score, log(0.8), log(3.5);
        points=intercept_points, tolerance)
    return fit_ascertainment(intercept)
end

function fit_expected_panel(inputs, targets, offsets, model;
                            scale_points=21, intercept_points=31, tolerance=1e-5,
                            loss=expected_reporting_loss)
    cache = Dict{Float64, Float64}()
    function fit_locations(scale)
        return [fit_expected_location(i, t, o, model, scale; intercept_points, tolerance, loss)
                for (i, t, o) in zip(inputs, targets, offsets)]
    end
    function profile(scale)
        return get!(cache, scale) do
            sum(fit.score for fit in fit_locations(scale))
        end
    end
    scale, _ = grid_golden_max(profile, 0.2, 2.0; points=scale_points, tolerance)
    return scale, fit_locations(scale)
end

function fit_weather_seed(seed)
    inputs, _ = synthetic_location_inputs(Xoshiro(seed))
    truth = [expected_means(i; truth_parameters(i.location)...) for i in inputs]
    targets = Dict(epoch => [(rsv=mean .* offsets.rsv_multiplier, other=offsets.other)
                             for (mean, offsets) in zip(truth, (reporting_offsets(i, epoch) for i in inputs))]
                   for epoch in (:none, :japan, :us))
    cases = (
        ("baseline", "correct", :none, :none, MODEL),
        ("japan_ascertainment", "epoch_known", :japan, :japan, MODEL),
        ("japan_ascertainment", "epoch_omitted", :japan, :none, MODEL),
        ("us_negative_testing", "epoch_known", :us, :us, MODEL),
        ("us_negative_testing", "epoch_omitted", :us, :none, MODEL),
        ("baseline", "short_generation", :none, :none, SHORT_GENERATION_MODEL),
        ("baseline", "long_generation", :none, :none, LONG_GENERATION_MODEL),
    )
    rows = Tuple[]
    for (scenario, fit_type, truth_epoch, fit_epoch, model) in cases
        offsets = [reporting_offsets(i, fit_epoch) for i in inputs]
        scale, fits = fit_expected_panel(inputs, targets[truth_epoch], offsets, model)
        @printf("seed %d, %s (%s): climate scale %.4f, expected joint loglik loss %.3f\n",
            seed, scenario, fit_type, scale, -sum(fit.score for fit in fits))
        for (input, fit) in zip(inputs, fits)
            location = input.location
            push!(rows, (seed, scenario, fit_type, location.id, location.country,
                mean_delay(model.generation), scale, -fit.score,
                fit.intercept - location.intercept, fit.log_rate - log(location.ascertainment)))
        end
    end
    return rows
end

function reporting_generation_main(args)
    seeds = if isempty(args)
        WEATHER_SEEDS
    elseif length(args) == 2 && first(args) == "--seed"
        [parse(Int, args[2])]
    else
        throw(ArgumentError("usage: synthetic_reporting_generation.jl [--seed N]"))
    end
    commit, tracked_changes = git_commit(), git_dirty()
    started = now(UTC)
    run_name = length(seeds) == 1 ? "seed-$(first(seeds))" : "five-weather-seeds"
    output = joinpath(dirname(@__DIR__), "results", "synthetic-reporting-generation", run_name)
    mkpath(output)
    rows = reduce(vcat, fit_weather_seed(seed) for seed in seeds)
    write_csv(joinpath(output, "fits.csv"),
        ["seed", "scenario", "fit", "location_id", "country", "assumed_generation_mean_days",
         "climate_scale", "expected_loglik_loss", "intercept_minus_truth", "log_ascertainment_ratio"], rows)
    open(joinpath(output, "run.toml"), "w") do io
        println(io, "script = \"scripts/synthetic_reporting_generation.jl\"")
        println(io, "commit = \"$commit\"")
        println(io, "tracked_changes_at_start = $tracked_changes")
        println(io, "julia = \"$VERSION\"")
        println(io, "seeds = $(collect(seeds))")
        println(io, "started_utc = \"$(Dates.format(started, "yyyy-mm-ddTHH:MM:SS"))Z\"")
        println(io, "finished_utc = \"$(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS"))Z\"")
        println(io, "epoch_start = \"$EPOCH_START\"")
        println(io, "epoch_multiplier = $EPOCH_MULTIPLIER")
        println(io, "synthetic = true")
    end
    println("wrote ", output)
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    reporting_generation_main(ARGS)
end
