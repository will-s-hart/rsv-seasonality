#!/usr/bin/env julia

using Dates, SHA, TOML
using RSVSeasonality: clears_calibrated_fit_gain, detects_local_climate_difference
using RSVSeasonality: TRANSMISSION_SCENARIOS, observation_draws
using SpecialFunctions: beta_inc_inv

const COMPARISON_HEADER =
    "scenario,simulation_id,fit_status,unconstrained_loglik,monotonic_loglik,supported_interior_minimum"
const FIT_STATUSES = ("ok", "unconstrained_unusable", "monotonic_unusable", "both_unusable")
const LOCAL_COMPARISON_HEADER =
    "scenario,simulation_id,fit_status,local_loglik,shared_loglik,supported_shape_difference"
const LOCAL_FIT_STATUSES = ("ok", "local_unusable", "shared_unusable", "both_unusable",
                            "incomplete_coverage")

struct SimulationComparison
    scenario::String
    simulation_id::String
    gain::Union{Missing,Float64}
    supported_shape::Union{Missing,Bool}
end

function read_comparisons(csv, source; local_responses=false, allow_empty=false)
    lines = eachline(IOBuffer(csv))
    isempty(lines) && error("$source is empty")
    header = local_responses ? LOCAL_COMPARISON_HEADER : COMPARISON_HEADER
    fit_statuses = local_responses ? LOCAL_FIT_STATUSES : FIT_STATUSES
    first(lines) == header || error("$source has the wrong header")

    comparisons = SimulationComparison[]
    ids = Set{String}()
    for (index, line) in enumerate(lines)
        context = "$source:$(index + 1)"
        fields = split(line, ','; keepempty=true)
        length(fields) == 6 || error("$context: expected six fields")
        scenario, id, status, first_loglik, second_loglik, shape = fields
        all(field -> occursin(r"^[A-Za-z0-9][A-Za-z0-9_.-]*$", field), (scenario, id)) ||
            error("$context: invalid scenario or simulation ID")
        id in ids && error("$context: duplicate simulation ID $id")
        push!(ids, id)
        status in fit_statuses || error("$context: unknown fit status $status")
        shape in ("", "true", "false") || error("$context: invalid climate shape indicator")
        supported = isempty(shape) ? missing : shape == "true"

        gain = missing
        if status == "ok"
            first_fit = tryparse(Float64, first_loglik)
            second_fit = tryparse(Float64, second_loglik)
            (isnothing(first_fit) || isnothing(second_fit)) && error("$context: two log likelihoods are required")
            isfinite(first_fit) && isfinite(second_fit) || error("$context: log likelihoods must be finite")
            gain = first_fit - second_fit
            isfinite(gain) || error("$context: log-likelihood gain must be finite")
        end
        push!(comparisons, SimulationComparison(scenario, id, gain, supported))
    end
    isempty(comparisons) && !allow_empty && error("$source has no simulation rows")
    return comparisons, ids
end

function planned_detection_datasets(; local_responses)
    calibration_scenario = :monotonic
    calibration = [draw.simulation_id => string(calibration_scenario) for index in 1:100
                   for draw in observation_draws(calibration_scenario, :calibration, index)]
    evaluation = Pair{String,String}[]
    scenarios = local_responses ? (:monotonic,) : TRANSMISSION_SCENARIOS
    reporting_variant = local_responses ? :between_location_reporting : :seasonal_reporting
    for scenario in scenarios
        total = scenario in (:monotonic, :moderate_nonmonotonic) ? 100 : 20
        for index in 1:total, draw in observation_draws(scenario, :evaluation, index)
            draw.reporting in (:constant, reporting_variant) || continue
            label = draw.reporting == :constant ? scenario : draw.reporting
            push!(evaluation, draw.simulation_id => string(label))
        end
    end
    allunique(first.(vcat(calibration, evaluation))) || error("Planned simulation IDs must be distinct")
    return calibration, evaluation
end

function complete_comparisons(comparisons, planned, source)
    scenarios = Dict(planned)
    for (; scenario, simulation_id) in comparisons
        expected = get(scenarios, simulation_id, nothing)
        isnothing(expected) && error("$source: simulation ID $simulation_id is outside the planned datasets for this file")
        scenario == expected || error("$source: simulation ID $simulation_id requires scenario $expected, got $scenario")
    end
    scores = Dict(comparison.simulation_id => comparison for comparison in comparisons)
    return [get(scores, id, SimulationComparison(scenario, id, missing, missing)) for (id, scenario) in planned]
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

function summarize_scenario(comparisons, cutoff; local_responses=false)
    total = length(comparisons)
    usable = filter(comparison -> !ismissing(comparison.gain), comparisons)
    unusable = total - length(usable)
    unresolved = count(comparison -> ismissing(comparison.supported_shape), usable)
    ismissing(cutoff) && return (; total, unusable, unresolved, unavailable_frequency()...)

    decisions = map(comparisons) do comparison
        gain, shape = comparison.gain, comparison.supported_shape
        return local_responses ? detects_local_climate_difference(gain, cutoff, shape) :
               nonmonotonic_detection(comparison, cutoff)
    end
    return (; total, unusable, unresolved, decision_frequency(decisions)...)
end

nonmonotonic_detection(comparison, cutoff) =
    comparison.supported_shape & clears_calibrated_fit_gain(comparison.gain, cutoff)

unavailable_frequency() =
    (; detected=missing, not_detected=missing, frequency=missing, lower=missing,
       upper=missing, possible_lower=missing, possible_upper=missing)

function decision_frequency(decisions)
    total = length(decisions)
    detected = count(decision -> decision === true, decisions)
    not_detected = count(decision -> decision === false, decisions)
    if detected + not_detected != total
        return (; detected, not_detected, frequency=missing, lower=missing, upper=missing,
                possible_lower=detected / total, possible_upper=(total - not_detected) / total)
    end
    lower, upper = exact_binomial_interval(detected, total)
    return (; detected, not_detected, frequency=detected / total,
            lower, upper, possible_lower=missing, possible_upper=missing)
end

function detection_summary(io, calibration, evaluation; local_responses=false)
    shape_column = local_responses ? "shape_difference_unresolved" : "interior_minimum_unresolved"
    println(io, "scenario,calibration_scenario,calibration_total,calibration_unusable,alpha,calibration_status,",
            "loglik_gain_cutoff,evaluation_total,evaluation_unusable,", shape_column, ",detected,",
            "not_detected,detection_frequency,lower_95,upper_95,possible_frequency_lower,possible_frequency_upper")
    by_scenario = Dict{String,Vector{SimulationComparison}}()
    for comparison in evaluation
        push!(get!(() -> SimulationComparison[], by_scenario, comparison.scenario), comparison)
    end
    for scenario in sort!(collect(keys(by_scenario)))
        summary = summarize_scenario(by_scenario[scenario], calibration.cutoff; local_responses)
        row = (scenario, calibration..., summary...)
        println(io, join((coalesce(value, "") for value in row), ','))
    end
end

function read_geographic_comparisons(csv, source, planned_ids)
    lines = eachline(IOBuffer(csv))
    !isempty(lines) && first(lines) == "simulation_id,geographic_pass" ||
        error("$source: expected simulation_id,geographic_pass header")
    decisions = Dict{String,Union{Missing,Bool}}()
    for (index, line) in enumerate(lines)
        context = "$source:$(index + 1)"
        fields = split(line, ','; keepempty=true)
        length(fields) == 2 || error("$context: expected two fields")
        id, decision = fields
        id in planned_ids || error("$context: simulation ID $id is outside the planned moderate-effect evaluation")
        haskey(decisions, id) && error("$context: duplicate simulation ID $id")
        decision in ("", "true", "false") || error("$context: invalid geographic prediction result")
        decisions[id] = isempty(decision) ? missing : decision == "true"
    end
    return decisions
end

moderate_evaluation(evaluation) =
    filter(c -> c.scenario == "moderate_nonmonotonic", evaluation)

function geographic_eligibility(comparison, cutoff)
    detection = nonmonotonic_detection(comparison, cutoff)
    ismissing(detection) && return "eligibility_unresolved"
    return detection ? "planned" : "skipped"
end

# geographic_pass comes from the paired weekly scores in both countries.
function geographic_detection_rows(calibration, evaluation, geography)
    return map(evaluation) do comparison
        eligibility = geographic_eligibility(comparison, calibration.cutoff)
        id = comparison.simulation_id
        eligibility == "skipped" &&
            return (; simulation_id=id, status=eligibility, retained=false, lost=false)
        eligibility == "eligibility_unresolved" &&
            return (; simulation_id=id, status=eligibility, retained=missing, lost=missing)
        decision = get(geography, id, missing)
        status = ismissing(decision) ? "prediction_missing" :
                 decision ? "prediction_passed" : "prediction_failed"
        return (; simulation_id=id, status, retained=decision, lost=!decision)
    end
end

function geographic_detection_summary(io, calibration, rows)
    println(io, "quantity,evaluation_total,geography_skipped,geography_eligibility_unresolved,",
            "geography_missing,calibration_status,positive,negative,frequency,lower_95,upper_95,",
            "possible_frequency_lower,possible_frequency_upper")
    counts = [count(row -> row.status == status, rows)
              for status in ("skipped", "eligibility_unresolved", "prediction_missing")]
    for (quantity, field) in (("retained_detection", :retained), ("detection_loss", :lost))
        result = ismissing(calibration.cutoff) ? unavailable_frequency() :
                 decision_frequency(getproperty.(rows, field))
        row = (quantity, length(rows), counts..., calibration.status, result...)
        println(io, join((coalesce(value, "") for value in row), ','))
    end
end

function read_detection_inputs(calibration_path, evaluation_path; local_responses=false,
                               planned_study=false)
    calibration_csv, evaluation_csv = read(calibration_path, String), read(evaluation_path, String)
    calibration, calibration_ids = read_comparisons(calibration_csv, calibration_path;
                                                    local_responses, allow_empty=planned_study)
    evaluation, evaluation_ids = read_comparisons(evaluation_csv, evaluation_path;
                                                  local_responses, allow_empty=planned_study)
    isdisjoint(calibration_ids, evaluation_ids) || error("Calibration and evaluation share a simulation ID")
    if planned_study
        planned_calibration, planned_evaluation = planned_detection_datasets(; local_responses)
        calibration = complete_comparisons(calibration, planned_calibration, calibration_path)
        evaluation = complete_comparisons(evaluation, planned_evaluation, evaluation_path)
    end
    return (; calibration, calibration_ids, calibration_csv, evaluation, evaluation_ids, evaluation_csv)
end

function run_detection_summary(calibration_path, evaluation_path, alpha, output;
                               local_responses=false, planned_study=false, geographic_path=nothing)
    if !isnothing(geographic_path) && (!planned_study || local_responses)
        error("Geographic prediction requires the planned unconstrained-versus-monotonic study")
    end
    started = now(UTC)
    (; calibration, calibration_ids, calibration_csv, evaluation, evaluation_ids, evaluation_csv) =
        read_detection_inputs(calibration_path, evaluation_path; local_responses, planned_study)
    cutoff = calibrate_gain(calibration, alpha)
    geography = if !isnothing(geographic_path)
        moderate = moderate_evaluation(evaluation)
        csv = read(geographic_path, String)
        comparisons = read_geographic_comparisons(csv, geographic_path, Set(c.simulation_id for c in moderate))
        (; rows=geographic_detection_rows(cutoff, moderate, comparisons), sha256=bytes2hex(sha256(csv)))
    end

    repo = dirname(@__DIR__)
    record = Dict(
        "synthetic" => true,
        "comparison" => local_responses ? "local_vs_shared" : "unconstrained_vs_monotonic",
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
    if planned_study
        record["planned_study"] = true
        record["calibration_omitted"] = length(calibration) - length(calibration_ids)
        record["evaluation_omitted"] = length(evaluation) - length(evaluation_ids)
    end
    if !isnothing(geography)
        record["geographic_sha256"] = geography.sha256
    end
    output = abspath(output)
    ispath(output) && error("Output already exists at $output")
    mkpath(dirname(output))
    mktempdir(dirname(output)) do directory
        open(joinpath(directory, "detection_summary.csv"), "w") do io
            detection_summary(io, cutoff, evaluation; local_responses)
        end
        if !isnothing(geography)
            open(joinpath(directory, "geographic_detection_summary.csv"), "w") do io
                geographic_detection_summary(io, cutoff, geography.rows)
            end
            open(joinpath(directory, "geographic_detection_draws.csv"), "w") do io
                println(io, "simulation_id,status")
                for row in geography.rows
                    println(io, row.simulation_id, ',', row.status)
                end
            end
        end
        record["end_utc"] = string(now(UTC))
        open(joinpath(directory, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(directory, output)
    end
end

function detection_summary_cli(args)
    usage = "usage: simulation_detection_summary.jl [--planned-study] [--local-responses] [--geographic=FILE] CALIBRATION.csv EVALUATION.csv ALPHA OUTPUT_DIR"
    length(args) >= 4 || error(usage)
    flags = args[1:end-4]
    geographic_flags = filter(startswith("--geographic="), flags)
    length(geographic_flags) <= 1 && allunique(flags) &&
        all(flag -> flag in ("--planned-study", "--local-responses") || flag in geographic_flags, flags) ||
        error(usage)
    geographic_path = isempty(geographic_flags) ? nothing : split(only(geographic_flags), '='; limit=2)[2]
    geographic_path == "" && error(usage)
    calibration, evaluation, alpha, output = args[end-3:end]
    run_detection_summary(calibration, evaluation, parse(Float64, alpha), output;
                          planned_study="--planned-study" in flags, local_responses="--local-responses" in flags,
                          geographic_path)
end

if abspath(PROGRAM_FILE) == @__FILE__
    detection_summary_cli(ARGS)
end
