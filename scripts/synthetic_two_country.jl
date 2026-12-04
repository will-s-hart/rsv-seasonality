#!/usr/bin/env julia
#
# Synthetic two-country renewal experiment.
#
# Simulates two Japan-like and two US-like locations with synthetic weather, a
# shared placeholder climate response, the daily renewal model and the source
# week calendars (Japan Monday-Sunday diagnosis weeks; US Sunday-Saturday MMWR
# weeks, 2013 W01 to 2019 W52). It then
#
#   1. evaluates one-parameter likelihood slices at the simulated truth and
#      their calibration over replicate datasets,
#   2. checks that US conditional positivity identifies only the ratio of
#      RSV-positive to other testing, and
#   3. refits the climate-response scale and per-location epidemiological
#      parameters under misspecified immunity durations.
#
# Everything here is synthetic. The weather, response surface, demography and
# observation parameters are illustrative fixtures, not estimates. The search
# is a grid plus golden-section and coordinate-ascent scheme for diagnostics
# only; intervals use a 1.92 log-likelihood drop (slices hold the other
# parameters at the truth; profiles maximize them).
#
# Usage (from the repository root):
#   julia --startup-file=no --project=. scripts/synthetic_two_country.jl [--quick] [--seed N] [--sensitivity]
#
# Writes CSV tables and a run record to results/synthetic-two-country/seed-<N>/
# (seed-<N>-quick/ with --quick, which uses coarser searches and fewer replicates).
# --sensitivity profiles testing, reporting and generation-interval scenarios
# and writes to a separate seed-<N>-sensitivity[-quick]/ directory.

using RSVSeasonality
using Dates
using Printf
using Random

# ----------------------------------------------------------------------------
# Configuration

const MODEL_START = Date(2008, 12, 1)       # four years of burn-in before 2013
const MODEL_END = Date(2019, 12, 29)
const TRAIN_START, TRAIN_END = Date(2013, 1, 1), Date(2016, 12, 31)
const JAPAN_FIRST_WEEK = Date(2012, 12, 31)  # 2013 W01, Monday start
const US_FIRST_WEEK = Date(2012, 12, 30)     # MMWR 2013 W01, Sunday start
const OBSERVATION_WEEKS = 365                # 2013 W01 to 2019 W52 in both calendars
const PREHISTORY_DAYS = 40

const TRUE_WANING_DAYS = 300.0               # mean duration of protection after recovery
const TRUE_CLIMATE_SCALE = 1.0
const JAPAN_DISPERSION = 15.0                # NB2 shape

struct Location
    id::String
    country::Symbol
    population::Float64
    births_per_year::Float64      # births per resident per year
    temperature_mean::Float64     # deg C
    temperature_amplitude::Float64
    temperature_peak_day::Float64 # day of year of the seasonal maximum
    humidity_mean::Float64        # relative humidity, fraction
    humidity_amplitude::Float64
    intercept::Float64            # alpha_r, log reproduction potential at centered response
    ascertainment::Float64        # Japan reports per infection; US positive tests per infection
    other_tests::Float64          # US mean weekly RSV-negative tests (seasonal), 0 for Japan
end

const LOCATIONS = [
    Location("jp_north_synthetic", :japan, 5.2e6, 0.0075, 9.0, 12.0, 215, 0.70, 0.08,
             log(1.85), 4e-3, 0.0),
    Location("jp_south_synthetic", :japan, 1.5e6, 0.0085, 17.5, 9.5, 213, 0.74, 0.07,
             log(1.75), 6e-3, 0.0),
    Location("us_northeast_synthetic", :us, 1.5e7, 0.0105, 9.5, 13.0, 202, 0.66, 0.04,
             log(1.85), 2e-4, 1500.0),
    Location("us_midwest_synthetic", :us, 5.2e7, 0.0120, 10.5, 14.0, 200, 0.68, 0.04,
             log(1.80), 6e-5, 2500.0),
]

# Placeholder shared response: a positive-definite quadratic distance from a
# low-transmission region in standardized temperature and specific humidity,
# i.e. the behaviour-informed comparator form. Torkel's neural response will
# replace it behind the same `log_reproduction` interface.
const COMFORT_TEMPERATURE, TEMPERATURE_SCALE = 18.0, 7.0
const COMFORT_HUMIDITY, HUMIDITY_SCALE = 9.0, 4.0
const RESPONSE_MATRIX = (0.035, 0.010, 0.030)   # (a11, a12, a22)

function placeholder_response(temperature, humidity)
    z1 = (temperature - COMFORT_TEMPERATURE) / TEMPERATURE_SCALE
    z2 = (humidity - COMFORT_HUMIDITY) / HUMIDITY_SCALE
    a11, a12, a22 = RESPONSE_MATRIX
    return a11 * z1^2 + 2a12 * z1 * z2 + a22 * z2^2
end

erlang_cdf(shape, mean) = x -> x <= 0 ? 0.0 :
    1 - exp(-shape * x / mean) * sum((shape * x / mean)^n / factorial(n) for n in 0:(shape - 1))

const GENERATION = discretize_delay(erlang_cdf(8, 7.0), 21; first_lag=1)   # mean about 7.5 days
const RECOVERY = discretize_delay(erlang_cdf(4, 10.0), 35; first_lag=1)    # mean about 10.5 days
const REPORTING_DELAY = Dict(
    :japan => discretize_delay(erlang_cdf(4, 5.5), 25),   # infection to sentinel diagnosis
    :us => discretize_delay(erlang_cdf(4, 6.5), 30))      # infection to specimen week
const MODEL = RenewalModel(GENERATION, RECOVERY)

# ----------------------------------------------------------------------------
# Synthetic inputs

model_day(date) = Dates.value(date - MODEL_START) + 1
const DAYS = model_day(MODEL_END)
const DATES = [MODEL_START + Day(t - 1) for t in 1:DAYS]

week_ranges(first_start) =
    [model_day(first_start + Day(7w)):model_day(first_start + Day(7w + 6)) for w in 0:(OBSERVATION_WEEKS - 1)]
const WEEKS = Dict(:japan => week_ranges(JAPAN_FIRST_WEEK), :us => week_ranges(US_FIRST_WEEK))

# Saturation specific humidity (g/kg) at 1013.25 hPa from the Bolton vapour pressure.
function saturation_specific_humidity(temperature)
    vapour = 6.112 * exp(17.67 * temperature / (temperature + 243.5))
    return 622 * vapour / (1013.25 - 0.378 * vapour)
end

seasonal(date, peak) = cos(2pi * (dayofyear(date) - peak) / 365.25)

function synthetic_weather(rng, location)
    temperature = Vector{Float64}(undef, DAYS)
    humidity = Vector{Float64}(undef, DAYS)
    anomaly = 0.0
    for (t, date) in enumerate(DATES)
        anomaly = 0.8 * anomaly + 2.0 * randn(rng)
        temperature[t] = location.temperature_mean +
            location.temperature_amplitude * seasonal(date, location.temperature_peak_day) + anomaly
        relative = clamp(location.humidity_mean +
            location.humidity_amplitude * seasonal(date, location.temperature_peak_day) +
            0.05 * randn(rng), 0.2, 0.98)
        humidity[t] = relative * saturation_specific_humidity(temperature[t])
    end
    return (; temperature, humidity)
end

function demography(location)
    births = fill(location.population * location.births_per_year / 365.25, DAYS)
    return constant_demography(location.population, DAYS; births_per_day=births[1])
end

initial_state(location) =
    InitialState(0.45 * location.population, fill(1e-5 * location.population, PREHISTORY_DAYS))
importation(location) = 2e-6 * location.population

function other_tests(location)
    weeks = WEEKS[:us]
    return [location.other_tests * (1 + 0.4 * seasonal(DATES[first(w)], 15)) for w in weeks]
end

# ----------------------------------------------------------------------------
# Model evaluation for one location

struct LocationInputs
    location::Location
    response::Vector{Float64}   # centered placeholder response by model day
    demography::Demography{Float64}
    initial::InitialState{Float64}
    other_tests::Vector{Float64}
end

function expected_means(inputs::LocationInputs; intercept, climate_scale, waning_days,
                        ascertainment, model=MODEL, reporting_factor=1)
    location = inputs.location
    log_reproduction = intercept .+ climate_scale .* inputs.response
    trajectory = simulate_renewal(model, log_reproduction, inputs.demography, inputs.initial;
                                  # waning_days is the exponential time constant.
                                  waning=1 - exp(-1 / waning_days),
                                  importation=importation(location))
    reports = expected_weekly_reports(trajectory, REPORTING_DELAY[location.country],
                                      WEEKS[location.country]; ascertainment=ascertainment)
    # The sensitivity scenario's reporting change applies to whole source weeks.
    return reports .* reporting_factor
end

truth_parameters(location) = (; intercept=location.intercept, climate_scale=TRUE_CLIMATE_SCALE,
                                waning_days=TRUE_WANING_DAYS, ascertainment=location.ascertainment)

function location_loglikelihood(inputs::LocationInputs, data;
                                other_scale=1.0, background=inputs.other_tests, parameters...)
    means = expected_means(inputs; parameters...)
    if inputs.location.country == :japan
        return total_loglikelihood(data, [NB2(m, JAPAN_DISPERSION) for m in means])
    end
    other = other_scale .* background
    return total_loglikelihood(data,
        [BinomialPositivity(conditional_test_positivity(m, b)) for (m, b) in zip(means, other)])
end

function simulate_data(rng, inputs::LocationInputs;
                       background=inputs.other_tests, parameters...)
    location = inputs.location
    means = expected_means(inputs; truth_parameters(location)..., parameters...)
    if location.country == :japan
        sites = SentinelSites(100, ReportingUnknown)
        return [JapanObservation(sample_reports(rng, NB2(m, JAPAN_DISPERSION)), sites) for m in means]
    end
    # Positive and negative tests as independent Poisson counts; positives are
    # then binomial given the reported total.
    data = USObservation[]
    for (m, b) in zip(means, background)
        positives = sample_poisson(rng, m)
        negatives = sample_poisson(rng, b)
        push!(data, USObservation(PCR, positives, ReportedTests(PCR, positives + negatives)))
    end
    return data
end

# ----------------------------------------------------------------------------
# Search helpers (diagnostic only)

function golden_section_max(f, lower, upper; tolerance=1e-4)
    ratio = (sqrt(5) - 1) / 2
    a, b = lower, upper
    c, d = b - ratio * (b - a), a + ratio * (b - a)
    fc, fd = f(c), f(d)
    while b - a > tolerance
        if fc >= fd
            b, d, fd = d, c, fc
            c = b - ratio * (b - a)
            fc = f(c)
        else
            a, c, fc = c, d, fd
            d = a + ratio * (b - a)
            fd = f(d)
        end
    end
    x = (a + b) / 2
    return x, f(x)
end

# Coarse grid, then golden section on the bracket around the best grid point.
function grid_golden_max(f, lower, upper; points=13, tolerance=1e-4)
    grid = range(lower, upper; length=points)
    values = [f(x) for x in grid]
    k = argmax(values)
    a, b = grid[max(k - 1, 1)], grid[min(k + 1, points)]
    x, value = golden_section_max(f, a, b; tolerance=tolerance)
    return value >= values[k] ? (x, value) : (grid[k], values[k])
end

# Point where f falls `drop` below its maximum `best` at `x_best`, searching
# towards `bound` by bisection. Returns `bound` when f stays above the cut.
function threshold_crossing(f, x_best, best, bound; drop=1.92, tolerance=1e-4)
    cut = best - drop
    f(bound) >= cut && return bound
    inside, outside = x_best, bound
    while abs(outside - inside) > tolerance
        middle = (inside + outside) / 2
        f(middle) >= cut ? (inside = middle) : (outside = middle)
    end
    return (inside + outside) / 2
end

# Maximize over (intercept, log ascertainment) for one location by coordinate
# ascent, starting from a global intercept grid and then narrowing.
function fit_location(inputs, data; climate_scale, waning_days, max_sweeps=8, parameters...)
    location = inputs.location
    intercept, log_ascertainment = location.intercept, log(location.ascertainment)
    evaluate(a, r) = location_loglikelihood(inputs, data; intercept=a, climate_scale=climate_scale,
                                            waning_days=waning_days, ascertainment=exp(r),
                                            parameters...)
    best = -Inf
    for sweep in 1:max_sweeps
        previous = best
        intercept_range = sweep == 1 ? (log(1.1), log(3.5)) : (intercept - 0.02, intercept + 0.02)
        ascertainment_range = sweep == 1 ? (log_ascertainment - 2, log_ascertainment + 2) :
                                           (log_ascertainment - 0.1, log_ascertainment + 0.1)
        intercept, _ = grid_golden_max(a -> evaluate(a, log_ascertainment), intercept_range...;
                                       points=sweep == 1 ? 25 : 5, tolerance=1e-5)
        log_ascertainment, best = grid_golden_max(r -> evaluate(intercept, r), ascertainment_range...;
                                                  points=sweep == 1 ? 25 : 5, tolerance=1e-5)
        best - previous < 1e-3 && break
    end
    return (; intercept, ascertainment=exp(log_ascertainment), loglikelihood=best)
end

function profile_climate_scale(inputs, data; waning_days, quick,
                               options=fill((;), length(inputs)))
    cache = Dict{Float64, Any}()
    function profile(scale)
        fits = get!(cache, scale) do
            [fit_location(i, d; climate_scale=scale, waning_days=waning_days, kwargs...)
             for (i, d, kwargs) in zip(inputs, data, options)]
        end
        return sum(f.loglikelihood for f in fits)
    end
    lower, upper = 0.2, 2.0
    scale, total = grid_golden_max(profile, lower, upper; points=quick ? 7 : 10, tolerance=2e-3)
    low = threshold_crossing(profile, scale, total, lower; tolerance=2e-3)
    high = threshold_crossing(profile, scale, total, upper; tolerance=2e-3)
    return (; scale, low, high, total, fits=cache[scale])
end

# -----------------------------------------------------------------------------
# Observation and generation-interval sensitivity

const OBSERVATION_CHANGE = Date(2016, 7, 1)
const OBSERVATION_FACTOR = 1.5

function observation_epoch(country)
    return [DATES[first(week)] >= OBSERVATION_CHANGE ? OBSERVATION_FACTOR : 1.0
            for week in WEEKS[country]]
end

function simulate_panel(seed, inputs, options)
    # Independent location streams preserve the unchanged country when one
    # country's observation process changes how many random values are drawn.
    return [simulate_data(Xoshiro(seed + 100_000 * index), input; kwargs...)
            for (index, (input, kwargs)) in enumerate(zip(inputs, options))]
end

function generation_model(mean)
    # The longer sensitivity kernel requires a wider cutoff to retain its tail.
    generation = discretize_delay(erlang_cdf(8, mean), 28; first_lag=1)
    return RenewalModel(generation, RECOVERY)
end

function mean_generation(model)
    delay = model.generation
    return sum((delay.first_lag + k - 1) * p for (k, p) in enumerate(delay.mass))
end

function observation_sensitivity(output, inputs, seed, quick)
    generation_cases = (("shorter", generation_model(5.0)), ("longer", generation_model(9.0)))
    defaults = fill((;), length(inputs))
    us_step = [i.location.country == :us ? (; background=i.other_tests .* observation_epoch(:us)) : (;)
               for i in inputs]
    japan_step = [i.location.country == :japan ? (; reporting_factor=observation_epoch(:japan)) : (;)
                  for i in inputs]
    baseline = simulate_panel(seed, inputs, defaults)
    us_data = simulate_panel(seed, inputs, us_step)
    japan_data = simulate_panel(seed, inputs, japan_step)
    matched_mean = mean_generation(MODEL)
    rows, local_rows = [], []

    function record(scenario, fit, data, options; generation_mean=matched_mean)
        result = profile_climate_scale(inputs, data; waning_days=TRUE_WANING_DAYS, quick, options)
        push!(rows, (scenario, fit, generation_mean, result.scale, result.low, result.high, result.total))
        for (input, location_fit) in zip(inputs, result.fits)
            location = input.location
            push!(local_rows, (scenario, fit, location.id, location_fit.loglikelihood,
                               location_fit.intercept - location.intercept,
                               log(location_fit.ascertainment / location.ascertainment)))
        end
        @printf("%s %s: climate scale %.3f (profile interval %.3f-%.3f), joint loglik %.2f\n",
                scenario, fit, result.scale, result.low, result.high, result.total)
    end

    record("baseline", "matched", baseline, defaults)
    for (scenario, data, options) in (("us_testing_step", us_data, us_step),
                                      ("japan_reporting_step", japan_data, japan_step))
        record(scenario, "known_step", data, options)
        record(scenario, "ignored_step", data, defaults)
    end
    for (fit, model) in generation_cases
        record("generation_interval", fit, baseline, fill((; model), length(inputs));
               generation_mean=mean_generation(model))
    end

    write_csv(joinpath(output, "sensitivity_profiles.csv"),
              ["scenario", "fit", "assumed_mean_generation_days", "climate_scale", "profile_low",
               "profile_high", "max_loglikelihood"], rows)
    write_csv(joinpath(output, "sensitivity_locations.csv"),
              ["scenario", "fit", "location_id", "loglikelihood", "intercept_minus_truth",
               "log_ascertainment_ratio"], local_rows)
    return nothing
end

# ----------------------------------------------------------------------------
# Output helpers

function write_csv(path, header, rows)
    open(path, "w") do io
        println(io, join(header, ","))
        for row in rows
            println(io, join((x isa AbstractFloat ? @sprintf("%.10g", x) : string(x) for x in row), ","))
        end
    end
end

function git_commit()
    try
        return readchomp(`git -C $(dirname(@__DIR__)) rev-parse HEAD`)
    catch
        return "unknown"
    end
end

git_dirty() = try
    !isempty(readchomp(`git -C $(dirname(@__DIR__)) status --porcelain --untracked-files=no`))
catch
    true
end

# ----------------------------------------------------------------------------

function main(args)
    quick = "--quick" in args
    sensitivity = "--sensitivity" in args
    seed_index = findfirst(==("--seed"), args)
    seed = seed_index === nothing ? 20261130 : parse(Int, args[seed_index + 1])
    rng = Xoshiro(seed)
    commit, tracked_changes = git_commit(), git_dirty()
    started = now(UTC)
    suffix = (sensitivity ? "-sensitivity" : "") * (quick ? "-quick" : "")
    output = joinpath(dirname(@__DIR__), "results", "synthetic-two-country", "seed-$(seed)$(suffix)")
    mkpath(output)

    # Weather and centered response. Center over the training reference
    # distribution: all location-days in the 2013-2016 training years.
    weather = [synthetic_weather(rng, location) for location in LOCATIONS]
    raw = [placeholder_response.(w.temperature, w.humidity) for w in weather]
    train_days = model_day(TRAIN_START):model_day(TRAIN_END)
    center = sum(sum(r[train_days]) for r in raw) / (length(raw) * length(train_days))
    inputs = [LocationInputs(location, r .- center, demography(location), initial_state(location),
                             location.country == :us ? other_tests(location) : Float64[])
              for (location, r) in zip(LOCATIONS, raw)]
    if sensitivity
        observation_sensitivity(output, inputs, seed, quick)
        write_run_record(output, commit, tracked_changes, seed, quick, started, center; sensitivity)
        println("wrote ", output)
        return nothing
    end
    data = [simulate_data(rng, input) for input in inputs]

    # Synthetic weekly series.
    rows = Any[]
    for (input, observations) in zip(inputs, data)
        location = input.location
        means = expected_means(input; truth_parameters(location)...)
        for (w, (week, obs, mean)) in enumerate(zip(WEEKS[location.country], observations, means))
            if location.country == :japan
                push!(rows, (location.id, w, DATES[first(week)], DATES[last(week)], mean,
                             obs.cases, "", ""))
            else
                tests = obs.denominator.tests
                p = conditional_test_positivity(mean, input.other_tests[w])
                push!(rows, (location.id, w, DATES[first(week)], DATES[last(week)], mean,
                             obs.positives, tests, p))
            end
        end
    end
    write_csv(joinpath(output, "weekly_synthetic.csv"),
              ["location_id", "week_index", "week_start", "week_end", "expected_rsv",
               "observed_rsv", "reported_tests", "true_positivity"], rows)

    # Seasonal timing summary per location and season (July-June).
    timing = Any[]
    for (input, observations) in zip(inputs, data)
        location = input.location
        means = expected_means(input; truth_parameters(location)...)
        weeks = WEEKS[location.country]
        for season in 2013:2018
            in_season = [w for w in eachindex(weeks)
                         if Date(season, 7, 1) <= DATES[first(weeks[w])] < Date(season + 1, 7, 1)]
            peak = in_season[argmax(means[in_season])]
            summer = [w for w in in_season if month(DATES[first(weeks[w])]) in 6:9]
            push!(timing, (location.id, "$(season)/$(season + 1)", DATES[first(weeks[peak])],
                           sum(means[summer]) / sum(means[in_season])))
        end
    end
    write_csv(joinpath(output, "seasonal_timing.csv"),
              ["location_id", "season", "expected_peak_week_start", "june_september_fraction"], timing)

    # 1. One-parameter likelihood slices at the truth.
    joint_truth = sum(location_loglikelihood(i, d; truth_parameters(i.location)...)
                      for (i, d) in zip(inputs, data))
    slices = Any[]
    function record_slice(name, location_id, truth, lower, upper, evaluate)
        x_best, best = grid_golden_max(evaluate, lower, upper; points=21, tolerance=1e-6)
        low = threshold_crossing(evaluate, x_best, best, lower; tolerance=1e-6)
        high = threshold_crossing(evaluate, x_best, best, upper; tolerance=1e-6)
        push!(slices, (name, location_id, truth, x_best, best - evaluate(truth), low, high,
                       low <= truth <= high))
    end
    record_slice("climate_scale", "all", TRUE_CLIMATE_SCALE, 0.5, 1.5,
        x -> sum(location_loglikelihood(i, d; truth_parameters(i.location)..., climate_scale=x)
                 for (i, d) in zip(inputs, data)))
    record_slice("waning_days", "all", TRUE_WANING_DAYS, 200.0, 400.0,
        x -> sum(location_loglikelihood(i, d; truth_parameters(i.location)..., waning_days=x)
                 for (i, d) in zip(inputs, data)))
    for (i, d) in zip(inputs, data)
        location = i.location
        record_slice("intercept", location.id, location.intercept,
            location.intercept - 0.05, location.intercept + 0.05,
            x -> location_loglikelihood(i, d; truth_parameters(location)..., intercept=x))
        record_slice("log_ascertainment", location.id, log(location.ascertainment),
            log(location.ascertainment) - 0.2, log(location.ascertainment) + 0.2,
            x -> location_loglikelihood(i, d; truth_parameters(location)..., ascertainment=exp(x)))
    end
    write_csv(joinpath(output, "likelihood_slices.csv"),
              ["parameter", "location_id", "truth", "slice_argmax", "max_minus_truth_loglik",
               "slice_interval_low", "slice_interval_high", "truth_in_interval"], slices)

    # Calibration of the shared-parameter slices over replicate datasets with
    # the same weather: 2 * (max - truth) should be approximately chi-squared
    # with one degree of freedom.
    replicates = quick ? 10 : 60
    calibration = Any[]
    for replicate in 1:replicates
        replicate_rng = Xoshiro(seed + 1_000_000 * replicate)
        replicate_data = [simulate_data(replicate_rng, input) for input in inputs]
        for (name, lower, upper, truth, override) in (
                ("climate_scale", 0.8, 1.2, TRUE_CLIMATE_SCALE, x -> (; climate_scale=x)),
                ("waning_days", 270.0, 330.0, TRUE_WANING_DAYS, x -> (; waning_days=x)))
            evaluate(x) = sum(location_loglikelihood(i, d; truth_parameters(i.location)..., override(x)...)
                              for (i, d) in zip(inputs, replicate_data))
            x_best, best = grid_golden_max(evaluate, lower, upper; points=21, tolerance=1e-6)
            push!(calibration, (name, replicate, truth, x_best, 2 * (best - evaluate(truth))))
        end
    end
    write_csv(joinpath(output, "slice_calibration.csv"),
              ["parameter", "replicate", "truth", "slice_argmax", "twice_loglik_drop_at_truth"],
              calibration)
    for name in ("climate_scale", "waning_days")
        drops = [row[5] for row in calibration if row[1] == name]
        @printf("%s slice calibration over %d replicates: mean 2*drop %.3f, fraction above 3.84 %.3f\n",
                name, length(drops), sum(drops) / length(drops), count(>(3.84), drops) / length(drops))
    end

    # 2. US conditional positivity depends on ascertainment only through the
    #    ratio to other testing.
    invariance = Any[]
    for (i, d) in zip(inputs, data)
        i.location.country == :us || continue
        base = location_loglikelihood(i, d; truth_parameters(i.location)...)
        for factor in (0.25, 4.0)
            scaled = location_loglikelihood(i, d; truth_parameters(i.location)...,
                ascertainment=factor * i.location.ascertainment, other_scale=factor)
            unscaled = location_loglikelihood(i, d; truth_parameters(i.location)...,
                ascertainment=factor * i.location.ascertainment)
            push!(invariance, (i.location.id, factor, scaled - base, unscaled - base))
        end
    end
    write_csv(joinpath(output, "us_ratio_invariance.csv"),
              ["location_id", "factor", "loglik_change_both_scaled", "loglik_change_rsv_only"],
              invariance)

    # 3. Immunity misspecification: for each assumed waning duration, profile
    #    the shared climate scale, maximizing each location's intercept and
    #    ascertainment. Observation dispersion and other testing stay at truth.
    assumed_waning = quick ? [200.0, 300.0, 450.0] : [150.0, 200.0, 250.0, 300.0, 375.0, 450.0, 600.0]
    misspecification = Any[]
    for waning_days in assumed_waning
        (; scale, total, low, high, fits) = profile_climate_scale(inputs, data; waning_days, quick)
        push!(misspecification, (waning_days, "all", scale, low, high, total, "", ""))
        for (input, fit) in zip(inputs, fits)
            push!(misspecification, (waning_days, input.location.id, scale, "", "", fit.loglikelihood,
                                     fit.intercept - input.location.intercept,
                                     log(fit.ascertainment / input.location.ascertainment)))
        end
        @printf("assumed waning %5.0f d: climate scale %.3f (profile interval %.3f-%.3f), joint loglik %.2f\n",
                waning_days, scale, low, high, total)
    end
    write_csv(joinpath(output, "immunity_misspecification.csv"),
              ["assumed_waning_days", "location_id", "climate_scale", "profile_interval_low",
               "profile_interval_high", "max_loglikelihood", "intercept_minus_truth",
               "log_ascertainment_ratio"], misspecification)

    write_run_record(output, commit, tracked_changes, seed, quick, started, center; joint_truth)
    println("wrote ", output)
    return nothing
end

function write_run_record(output, commit, tracked_changes, seed, quick, started, center;
                          joint_truth=nothing, sensitivity=false)
    open(joinpath(output, "run.toml"), "w") do io
        println(io, "script = \"scripts/synthetic_two_country.jl\"")
        println(io, "commit = \"$(commit)\"")
        println(io, "tracked_changes_at_start = $(tracked_changes)")
        println(io, "julia = \"$(VERSION)\"")
        println(io, "seed = $(seed)")
        println(io, "quick = $(quick)")
        println(io, "started_utc = \"$(Dates.format(started, "yyyy-mm-ddTHH:MM:SS"))Z\"")
        println(io, "finished_utc = \"$(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS"))Z\"")
        println(io, "model_start = \"$(MODEL_START)\"")
        println(io, "model_end = \"$(MODEL_END)\"")
        println(io, "true_waning_days = $(TRUE_WANING_DAYS)")
        println(io, "true_climate_scale = $(TRUE_CLIMATE_SCALE)")
        println(io, "response_center = $(center)")
        if sensitivity
            println(io, "sensitivity = true")
            println(io, "observation_change_date = \"$(OBSERVATION_CHANGE)\"")
            println(io, "observation_factor = $(OBSERVATION_FACTOR)")
        else
            println(io, "joint_loglikelihood_at_truth = $(joint_truth)")
        end
        println(io, "synthetic = true")
    end
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
