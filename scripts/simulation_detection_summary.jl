#!/usr/bin/env julia

using Dates, SHA, TOML
using SpecialFunctions: beta_inc_inv

const COMPARISON_HEADER =
    "scenario,simulation_id,fit_status,unconstrained_loglik,monotonic_loglik,supported_interior_minimum"
const FIT_STATUSES = ("ok", "unconstrained_unusable", "monotonic_unusable", "both_unusable")

struct SimulationComparison
    scenario::String
    simulation_id::String
    gain::Union{Missing,Float64}
    supported_minimum::Union{Missing,Bool}
end

function read_comparisons(csv, source)
    lines = eachline(IOBuffer(csv))
    isempty(lines) && error("$source is empty")
    first(lines) == COMPARISON_HEADER || error("$source has the wrong header")

    comparisons = SimulationComparison[]
    ids = Set{String}()
    for (index, line) in enumerate(lines)
        context = "$source:$(index + 1)"
        fields = split(line, ','; keepempty=true)
        length(fields) == 6 || error("$context: expected six fields")
        scenario, id, status, free_loglik, mono_loglik, interior = fields
        all(field -> occursin(r"^[A-Za-z0-9][A-Za-z0-9_.-]*$", field), (scenario, id)) ||
            error("$context: invalid scenario or simulation ID")
        id in ids && error("$context: duplicate simulation ID $id")
        push!(ids, id)
        status in FIT_STATUSES || error("$context: unknown fit status $status")
        interior in ("", "true", "false") || error("$context: invalid interior minimum indicator")
        supported = isempty(interior) ? missing : interior == "true"

        gain = missing
        if status == "ok"
            free = tryparse(Float64, free_loglik)
            monotonic = tryparse(Float64, mono_loglik)
            (isnothing(free) || isnothing(monotonic)) && error("$context: two log likelihoods are required")
            isfinite(free) && isfinite(monotonic) || error("$context: log likelihoods must be finite")
            gain = free - monotonic
            isfinite(gain) || error("$context: log-likelihood gain must be finite")
        end
        push!(comparisons, SimulationComparison(scenario, id, gain, supported))
    end
    isempty(comparisons) && error("$source has no simulation rows")
    return comparisons, ids
end

function calibrate_gain(comparisons, alpha)
    isfinite(alpha) && 0 < alpha < 1 || error("Alpha must be strictly between zero and one")
    scenarios = unique(comparison.scenario for comparison in comparisons)
    length(scenarios) == 1 || error("Expected a single monotonic calibration scenario")
    scenario = only(scenarios)
    total = length(comparisons)
    unusable = count(comparison -> ismissing(comparison.gain), comparisons)
    unusable > 0 && return (; scenario, total, unusable, alpha, status="incomplete", cutoff=missing)

    # Each evaluation gain has upper-tail rank (1 + calibration gains >= it) / (n + 1).
    # Ties at the cutoff are included in this tail, so the gain must strictly exceed it.
    admissible_ranks = count(rank -> rank / (total + 1) <= alpha, 1:total)
    admissible_ranks == 0 &&
        return (; scenario, total, unusable, alpha, status="insufficient_resolution", cutoff=missing)
    gains = sort!([comparison.gain for comparison in comparisons])
    cutoff = gains[total + 1 - admissible_ranks]
    return (; scenario, total, unusable, alpha, status="ok", cutoff)
end

function exact_binomial_interval(detected, total)
    # Invert the two tails of the binomial distribution (Clopper–Pearson).
    lower = detected == 0 ? 0.0 : first(beta_inc_inv(float(detected), float(total - detected + 1), 0.025))
    upper = detected == total ? 1.0 : first(beta_inc_inv(float(detected + 1), float(total - detected), 0.975))
    return lower, upper
end

function summarize_scenario(comparisons, cutoff)
    total = length(comparisons)
    usable = filter(comparison -> !ismissing(comparison.gain), comparisons)
    unusable = total - length(usable)
    unresolved = count(comparison -> ismissing(comparison.supported_minimum), usable)
    if ismissing(cutoff)
        return (; total, unusable, unresolved, detected=missing, not_detected=missing,
                frequency=missing, lower=missing, upper=missing, possible_lower=missing, possible_upper=missing)
    end

    above_cutoff = filter(comparison -> comparison.gain > cutoff, usable)
    detected = count(comparison -> comparison.supported_minimum === true, above_cutoff)
    not_detected = count(comparisons) do comparison
        comparison.supported_minimum === false ||
            (!ismissing(comparison.gain) && comparison.gain <= cutoff)
    end
    if detected + not_detected != total
        return (; total, unusable, unresolved, detected, not_detected, frequency=missing, lower=missing, upper=missing,
                possible_lower=detected / total, possible_upper=(total - not_detected) / total)
    end
    lower, upper = exact_binomial_interval(detected, total)
    return (; total, unusable, unresolved, detected, not_detected, frequency=detected / total,
            lower, upper, possible_lower=missing, possible_upper=missing)
end

function detection_summary(io, calibration, evaluation)
    println(io, "scenario,calibration_scenario,calibration_total,calibration_unusable,alpha,calibration_status,",
            "loglik_gain_cutoff,evaluation_total,evaluation_unusable,interior_minimum_unresolved,detected,",
            "not_detected,detection_frequency,lower_95,upper_95,possible_frequency_lower,possible_frequency_upper")
    by_scenario = Dict{String,Vector{SimulationComparison}}()
    for comparison in evaluation
        push!(get!(() -> SimulationComparison[], by_scenario, comparison.scenario), comparison)
    end
    for scenario in sort!(collect(keys(by_scenario)))
        summary = summarize_scenario(by_scenario[scenario], calibration.cutoff)
        row = (scenario, calibration..., summary...)
        println(io, join((coalesce(value, "") for value in row), ','))
    end
end

function run_detection_summary(calibration_path, evaluation_path, alpha, output)
    started = now(UTC)
    calibration_csv, evaluation_csv = read(calibration_path, String), read(evaluation_path, String)
    calibration, calibration_ids = read_comparisons(calibration_csv, calibration_path)
    evaluation, evaluation_ids = read_comparisons(evaluation_csv, evaluation_path)
    isdisjoint(calibration_ids, evaluation_ids) || error("Calibration and evaluation share a simulation ID")
    cutoff = calibrate_gain(calibration, alpha)

    repo = dirname(@__DIR__)
    record = Dict(
        "synthetic" => true,
        "commit" => readchomp(`git -C $repo rev-parse HEAD`),
        "tracked_changes_at_start" => !isempty(readchomp(`git -C $repo status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "manifest_sha256" => bytes2hex(sha256(read(joinpath(dirname(Base.active_project()), "Manifest.toml")))),
        "calibration_sha256" => bytes2hex(sha256(calibration_csv)),
        "evaluation_sha256" => bytes2hex(sha256(evaluation_csv)),
        "alpha" => alpha,
        "confidence_level" => 0.95,
        "start_utc" => string(started),
    )
    output = abspath(output)
    ispath(output) && error("Output already exists at $output")
    mkpath(dirname(output))
    mktempdir(dirname(output)) do directory
        open(joinpath(directory, "detection_summary.csv"), "w") do io
            detection_summary(io, cutoff, evaluation)
        end
        record["end_utc"] = string(now(UTC))
        open(joinpath(directory, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(directory, output)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 ||
        error("usage: simulation_detection_summary.jl CALIBRATION.csv EVALUATION.csv ALPHA OUTPUT_DIR")
    run_detection_summary(ARGS[1], ARGS[2], parse(Float64, ARGS[3]), ARGS[4])
end
