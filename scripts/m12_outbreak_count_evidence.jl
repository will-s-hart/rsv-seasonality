#!/usr/bin/env julia

module M12OutbreakCountEvidence

using Dates, TOML
using Random: Xoshiro
using Statistics: mean
using RSVSeasonality
using RSVSeasonality: annual_surveillance_outbreaks, _fair_outbreak_count_score

include("m12_outbreak_observation.jl")
using .M12OutbreakObservation: SCENARIOS, RULE, covered_schedule, smaller_peak_ratio
using .M12OutbreakObservation.M12SimulationPanel: read_m9_bundle, generating_inputs,
    simulate_location, csv_row, file_sha256, write_toml, ROOT, PILOT_PINS

const ENTRY_POINT = "scripts/m12_outbreak_count_evidence.jl"
const DRAWS = 512
# The two seeds in each pair follow the order in SCENARIOS.
const SEEDS = (template=(100_000_000, 100_000_001),
               forecast=(100_000_002, 100_000_003),
               evaluation=(100_000_004, 100_000_005))

function one_two_order(counts)
    isequal(counts, (1, 2)) && return (1, 2)
    isequal(counts, (2, 1)) && return (2, 1)
    return nothing
end

function count_evidence(own_forecast, other_forecast, outcomes, draws)
    # Forecast sample sizes are equal. A tie gives half credit for either
    # expectation, including counts absent from both forecast histograms.
    function correct_probability(count)
        own = get(own_forecast, count, 0)
        other = get(other_forecast, count, 0)
        return (1 + sign(own - other)) / 2
    end
    function score_gain(count)
        return _fair_outbreak_count_score(count, other_forecast, draws) -
               _fair_outbreak_count_score(count, own_forecast, draws)
    end
    correct = sum(n * correct_probability(count) for (count, n) in outcomes) / draws
    gain = sum(n * score_gain(count) for (count, n) in outcomes) / draws
    return (; correct, gain)
end

function location_evidence(histograms, panels, index, rngs)
    loc = panels[1].inputs[index].loc
    (; eligible, starts, years) = covered_schedule(loc)
    weekly = map(panels, rngs.template) do panel, rng
        # The existing simulator also samples a report. Use only its fixed
        # observation model and exposure in the comparison below.
        result = simulate_location(panel, panel.inputs[index], ((; reporting=:constant),), (rng,))
        return only(result.surveillance).weekly[eligible]
    end
    models = map(series -> getproperty.(series, :model), weekly)
    schedule = map(weekly[1]) do row
        obs = row.observation
        return obs isa JapanObservation ? JapanObservation(0, obs.sites) : USObservation(PCR, 0, obs.denominator)
    end
    expected = map(models) do model
        annual_surveillance_outbreaks(starts, schedule, starts, model, years; RULE...)
    end
    orders = [one_two_order((a.expected.count, b.expected.count)) for (a, b) in zip(expected...)]
    paired_years = years[findall(!isnothing, orders)]
    simulated = if isempty(paired_years)
        nothing
    else
        map((:forecast, :evaluation)) do role
            map(models, rngs[role]) do model, rng
                predictive_outbreak_counts(rng, starts, schedule, model, paired_years; draws=DRAWS, RULE...)
            end
        end
    end

    paired_index = 0
    return map(eachindex(years)) do i
        a, b = (series[i].expected for series in expected)
        year = first(years[i])
        base = (; country=loc.country_code, location_id=loc.id, year,
                decreasing_expected_count=a.count, nonmonotonic_expected_count=b.count)
        order = orders[i]
        isnothing(order) && return (; base..., one_scenario=missing, smaller_peak_ratio=missing,
                                   one_correct=missing, two_correct=missing, balanced_accuracy=missing,
                                   one_score_gain=missing, two_score_gain=missing)
        paired_index += 1
        one, two = order
        for (role, by_scenario) in zip((:forecast, :evaluation), simulated)
            for (truth, scenario) in enumerate(order)
                row = by_scenario[scenario][paired_index]
                row.year == year && row.draws_available == DRAWS || error("incomplete matched draws for $(loc.id) $year")
                for (count, n) in sort!(collect(row.predictive_counts); by=first)
                    csv_row(histograms, loc.country_code, loc.id, year, role, truth, count, n)
                end
            end
        end
        forecast, evaluation = map(simulated) do by_scenario
            map(scenario -> by_scenario[scenario][paired_index].predictive_counts, order)
        end
        a_evidence = count_evidence(forecast[1], forecast[2], evaluation[1], DRAWS)
        b_evidence = count_evidence(forecast[2], forecast[1], evaluation[2], DRAWS)
        return (; base..., one_scenario=SCENARIOS[one],
                smaller_peak_ratio=smaller_peak_ratio(expected[two][i].expected),
                one_correct=a_evidence.correct, two_correct=b_evidence.correct,
                balanced_accuracy=(a_evidence.correct + b_evidence.correct) / 2,
                one_score_gain=a_evidence.gain, two_score_gain=b_evidence.gain)
    end
end

function country_summary(rows)
    eligible = count(row -> !ismissing(row.decreasing_expected_count) &&
                            !ismissing(row.nonmonotonic_expected_count), rows)
    matched = filter(row -> !ismissing(row.one_scenario), rows)
    paired_mean(field) = isempty(matched) ? missing : mean(row -> getproperty(row, field), matched)
    return (; planned=length(rows), unavailable=length(rows) - eligible, eligible,
            matched=length(matched), one_correct=paired_mean(:one_correct),
            two_correct=paired_mean(:two_correct), balanced_accuracy=paired_mean(:balanced_accuracy),
            one_score_gain=paired_mean(:one_score_gain), two_score_gain=paired_mean(:two_score_gain))
end

function main(args)
    length(args) == 2 || error("usage: julia --project=. $ENTRY_POINT M9_BUNDLE NEW_OUTPUT_DIR")
    bundle_dir, output = abspath.(args)
    (ispath(output) || islink(output)) && error("choose a fresh output directory")
    started = now(UTC)
    bundle = read_m9_bundle(bundle_dir; outcomes=false)
    expected_ids = Set(id for group in geographic_folds() for id in group.targets)
    Set(loc.id for loc in bundle.locations) == expected_ids || error("expected all 57 study locations")
    pins = Dict(name => joinpath(ROOT, PILOT_PINS, name) for name in ("parameters.toml", "run.toml"))
    parameters, settings = TOML.parsefile(pins["parameters.toml"]), TOML.parsefile(pins["run.toml"])
    panels = map(scenario -> generating_inputs(bundle, scenario, parameters, settings), SCENARIOS)
    rngs = map(seeds -> Xoshiro.(seeds), SEEDS)
    mktempdir(mkpath(dirname(output))) do staging
        rows = open(joinpath(staging, "sampled-counts.csv"), "w") do histograms
            csv_row(histograms, "country", "location_id", "year", "sample_role", "generating_expected_count",
                    "sampled_count", "frequency")
            mapreduce(vcat, eachindex(bundle.locations)) do i
                location_evidence(histograms, panels, i, rngs)
            end
        end
        open(joinpath(staging, "annual-pairs.csv"), "w") do annual
            csv_row(annual, keys(first(rows))...)
            foreach(row -> csv_row(annual, row...), rows)
        end
        for country in ("JP", "US")
            println(country, ' ', country_summary(filter(row -> row.country == country, rows)))
        end
        environment = joinpath(dirname(Base.active_project()), "Manifest.toml")
        write_toml(joinpath(staging, "run.toml"), Dict(
            "data_kind" => "synthetic", "fit_starts" => 0,
            "command" => "julia --startup-file=no --project=. $ENTRY_POINT \"\$M9_BUNDLE\" \"\$OUTPUT\"",
            "code_revision" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
            "environment_manifest_sha256" => isfile(environment) ? file_sha256(environment) : "no Manifest.toml",
            "bundle_manifest_sha256" => file_sha256(joinpath(bundle_dir, "manifest.toml")),
            "parameter_sha256" => Dict(name => file_sha256(path) for (name, path) in pins),
            "julia_version" => string(VERSION), "started_utc" => string(started), "ended_utc" => string(now(UTC)),
            "scenarios" => string.(collect(SCENARIOS)), "reporting" => "constant", "rng" => "Xoshiro",
            "seeds" => Dict(string(role) => collect(seeds) for (role, seeds) in pairs(SEEDS)),
            "draws_per_forecast_and_evaluation" => DRAWS,
            "outbreak_rule" => Dict(string(key) => Float64(value) for (key, value) in pairs(RULE)),
        ))
        mv(staging, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12OutbreakCountEvidence.main(ARGS)
end
