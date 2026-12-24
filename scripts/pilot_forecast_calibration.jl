#!/usr/bin/env julia
using Dates, Printf, Statistics, TOML
using RSVSeasonality: NB2, BetaBinomialPositivity, JapanObservation, USObservation,
                      observation_loglikelihood

module ForecastCalibrationInputs
include("pilot_evaluation_score.jl")
end
using .ForecastCalibrationInputs: SCORE_DISTRIBUTION_HEADER, SCORE_OBSERVATION_HEADER, SCORE_TARGETS,
                                  read_score_input, read_scoring_weeks, score_digest, score_distribution,
                                  score_observation, score_week_key

const CALIBRATION_MODELS = (("harmonic", "Harmonics"), ("linear", "Linear weather"))
const CALIBRATION_LOCATIONS = (
    ("JP-01", "Hokkaido", 104), ("JP-47", "Okinawa", 104),
    ("hhs1", "HHS Region 1", 103), ("hhs5", "HHS Region 5", 103),
)
const CALIBRATION_LEVELS = (1//20, 1//4, 3//4, 19//20)
const PIT_BINS = 10

# Accumulate from zero through the observed count and the highest interval endpoint.
# Store log masses while stepping, so even a tiny initial mass can grow into range.
function count_cdf(log_ratio, log_mass, observed_count, max_count=typemax(Int))
    cdf = [zero(log_mass)]  # F(-1)
    for k in 0:max_count
        upper = min(one(log_mass), last(cdf) + exp(log_mass))
        push!(cdf, upper)
        k >= observed_count && upper >= last(CALIBRATION_LEVELS) && return cdf
        k == max_count && break
        log_mass += log_ratio(k)
    end
    error("Predictive CDF did not reach the required probability on its support")
end

function forecast_cdf(obs::JapanObservation, model::NB2)
    log_initial = observation_loglikelihood(JapanObservation(0, obs.sites), model)
    log_failure = -log1p(model.phi / model.mu)
    return count_cdf(log_initial, obs.cases) do k
        log((k + model.phi) / (k + 1)) + log_failure
    end
end

function forecast_cdf(obs::USObservation, model::BetaBinomialPositivity)
    n = obs.denominator.tests
    isone(model.p) && return vcat(zeros(typeof(model.p), n + 1), one(model.p))
    log_initial = observation_loglikelihood(USObservation(obs.method, 0, obs.denominator), model)
    alpha, beta = model.p * model.concentration, (1 - model.p) * model.concentration
    return count_cdf(log_initial, obs.positives, n) do k
        log(oftype(alpha, n - k) / (k + 1)) + log((k + alpha) / (n - k - 1 + beta))
    end
end

function pit_bin_weights(lower, upper)
    edges = range(zero(lower), one(lower); length=PIT_BINS + 1)
    if lower == upper
        # When both CDF values round to the same point, place the week in its bin.
        bin = min(searchsortedlast(edges, lower), PIT_BINS)
        return [oftype(lower, i == bin) for i in 1:PIT_BINS]
    end
    return [max(zero(lower), min(upper, right) - max(lower, left)) / (upper - lower)
            for (left, right) in zip(edges, Iterators.drop(edges, 1))]
end

function weekly_calibration(obs, model)
    count = obs isa JapanObservation ? obs.cases : obs.positives
    cdf = forecast_cdf(obs, model)
    low90, low50, high50, high90 = map(q -> searchsortedfirst(cdf, q) - 2, CALIBRATION_LEVELS)
    return (; covered50=low50 <= count <= high50, covered90=low90 <= count <= high90,
            width50=high50 - low50, width90=high90 - low90,
            pit=pit_bin_weights(cdf[count + 1], cdf[count + 2]))
end

function read_primary_calibration_forecast(directory, pins, model)
    relative = "predictions/temporal/$model/distributions.csv"
    digest = pins[relative]
    weeks = read_scoring_weeks(read_score_input(joinpath(directory, relative), digest),
                              SCORE_DISTRIBUTION_HEADER, model) do row
        row[1] == "none" || error("Expected the frozen temporal fold")
        key = score_week_key(row[2:4]..., SCORE_TARGETS["none"])
        return key, score_distribution(key[1], row[5:end]...; allow_binomial=false)
    end
    return (; weeks, digest)
end

function summarize_calibration(observations, forecast, keys)
    weekly = [weekly_calibration(observations[key], forecast[key]) for key in keys]
    return (; n=length(weekly), covered50=count(w -> w.covered50, weekly),
            covered90=count(w -> w.covered90, weekly), width50=mean(w -> w.width50, weekly),
            width90=mean(w -> w.width90, weekly), pit=sum(w -> w.pit, weekly))
end

# Both models use the same weeks at a location, so compare distances with integers.
coverage_distance_90(summary) = abs(10 * summary.covered90 - 9 * summary.n)

function write_calibration_tables(io, rows)
    println(io, "| Location | Model | Weeks | 50% covered | 50% mean width | 90% covered | 90% mean width |")
    println(io, "| --- | --- | ---: | ---: | ---: | ---: | ---: |")
    for (; location, model, n, covered50, covered90, width50, width90) in rows
        @printf(io, "| %s | %s | %d | %d (%.2f%%) | %.2f | %d (%.2f%%) | %.2f |\n",
                location, model, n, covered50, 100 * covered50 / n, width50,
                covered90, 100 * covered90 / n, width90)
    end
    println(io, "\n| Location | Weakens the claim |")
    println(io, "| --- | --- |")
    for (harmonic, linear) in Iterators.partition(rows, 2)
        weakens = coverage_distance_90(linear) >= coverage_distance_90(harmonic)
        println(io, "| ", linear.location, " | ", weakens ? "Yes" : "No", " |")
    end
    edges = [@sprintf("%.1f", i / PIT_BINS) for i in 0:PIT_BINS]
    labels = ["$(left)–$right" for (left, right) in zip(edges, Iterators.drop(edges, 1))]
    println(io, "\n| Location | Model | ", join(labels, " | "), " |")
    println(io, "| --- | --- |", repeat(" ---: |", PIT_BINS))
    for (; location, model, pit) in rows
        println(io, "| $location | $model | ", join([@sprintf("%.2f", w) for w in pit], " | "), " |")
    end
end

function run_forecast_calibration(observations_path, output)
    started = now(UTC)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    root = dirname(@__DIR__)
    blind = joinpath(root, "data", "pilots", "m5-blind")
    pins = Dict(path => digest for (digest, path) in split.(eachline(joinpath(blind, "SHA256SUMS"))))
    forecasts = [read_primary_calibration_forecast(blind, pins, id) for (id, _) in CALIBRATION_MODELS]
    observations_bytes = read(observations_path)
    observations = read_scoring_weeks(observations_bytes, SCORE_OBSERVATION_HEADER, "observations") do row
        key = score_week_key(row[1], row[5], row[6], SCORE_TARGETS["none"])
        return key, score_observation(key[1], row[9:end]...)
    end
    all(forecast -> keys(forecast.weeks) == keys(observations), forecasts) ||
        error("Both forecasts and observations must cover identical native weeks")
    rows = NamedTuple[]
    for (id, location, expected_weeks) in CALIBRATION_LOCATIONS
        weeks = sort!([key for key in keys(observations) if first(key) == id])
        length(weeks) == expected_weeks || error("Expected $expected_weeks common weeks at $location")
        for ((_, model), forecast) in zip(CALIBRATION_MODELS, forecasts)
            summary = summarize_calibration(observations, forecast.weeks, weeks)
            push!(rows, (; location, model, summary...))
        end
    end

    project = Base.active_project()
    manifest = joinpath(dirname(project), "Manifest.toml")
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => score_digest(read(@__FILE__)),
        "environment_project_sha256" => score_digest(read(project)),
        "started_at_utc" => started, "synthetic" => false, "post_hoc" => true,
        "training_years" => collect(2013:2016), "held_out_years" => [2018, 2019],
        "target" => "none", "screen" => "baseline", "lag_days" => 0,
        "locations" => [id for (id, _, _) in CALIBRATION_LOCATIONS],
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR conditional on tests",
        "observations_sha256" => score_digest(observations_bytes),
        "prediction_sha256" => Dict(id => forecast.digest for ((id, _), forecast) in zip(CALIBRATION_MODELS, forecasts)),
        "intervals" => "inclusive equal-tail integer quantiles", "central_coverages" => [0.5, 0.9],
        "pit" => "expected randomized PIT bin weights", "pit_bins" => PIT_BINS,
    )
    if isfile(manifest)
        record["environment_manifest_sha256"] = score_digest(read(manifest))
    else
        record["environment_manifest"] = "absent"
    end
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "calibration"))
        open(io -> write_calibration_tables(io, rows), joinpath(result, "tables.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: julia --startup-file=no --project=. scripts/pilot_forecast_calibration.jl " *
                              "OBSERVATIONS_CSV NEW_OUTPUT_DIR")
    run_forecast_calibration(ARGS...)
end
