#!/usr/bin/env julia

module M12OutbreakObservation

using Dates, Random, TOML
using RSVSeasonality: annual_surveillance_outbreaks, geographic_folds, PROVISIONAL_OUTBREAK_RULE

include("m12_simulation_panel.jl")
using .M12SimulationPanel: read_m9_bundle, generating_inputs, simulate_location, ROOT, PILOT_PINS,
                            csv_row, file_sha256, write_toml
using .M12SimulationPanel.M9FittingInputs.M9BundleFormat: day_index

const ENTRY_POINT = "scripts/m12_outbreak_observation.jl"
const SCENARIOS = (:monotonic, :moderate_nonmonotonic)
const YEARS = 2013:2017
const RULE = PROVISIONAL_OUTBREAK_RULE
const SMALL_PEAK_RATIO = 1 // 10

# Streams 11 and 12 separate this check from the panel simulator's streams 0–10.
function observation_draws(scenario_index, replicates)
    return [(; replicate, seed=16 * replicate + 10 + scenario_index, reporting=:constant)
            for replicate in 1:replicates]
end

function covered_schedule(loc)
    # The source coverage flag describes whether both numbers were available.
    # Match the expected series to the sampled series on this same calendar.
    eligible = findall(loc.weeks) do week
        return week.coverage == "present" && coalesce(week.denominator > 0, false)
    end
    starts = [first(loc.weeks[i].days) for i in eligible]
    years = [y => (day_index(Date(y, 1, 1), first(loc.dates)):
                   day_index(Date(y, 12, 31), first(loc.dates))) for y in YEARS]
    return (; eligible, starts, years)
end

function paired_counts(loc, weekly)
    (; eligible, starts, years) = covered_schedule(loc)
    observations = [weekly[i].observation for i in eligible]
    models = [weekly[i].model for i in eligible]
    return annual_surveillance_outbreaks(starts, observations, starts, models, years; RULE...)
end

function smaller_peak_ratio(summary)
    isequal(summary.count, 2) || return missing
    smaller, larger = minmax(summary.first_peak.height, summary.second_peak.height)
    return larger > 0 ? smaller / larger : missing
end

function yearly_pairs(panel, draws)
    rngs = [Xoshiro(draw.seed) for draw in draws]
    return map(panel.inputs) do input
        result = simulate_location(panel, input, draws, rngs)
        map(result.surveillance) do reported
            paired_counts(input.loc, reported.weekly)
        end
    end
end

function count_summary(yearly)
    comparable = filter(row -> row.comparable, yearly)
    simulated(n) = row -> row.observed.count == n
    expected(n) = row -> row.expected.count == n
    small(summary) = coalesce(smaller_peak_ratio(summary) < SMALL_PEAK_RATIO, false)
    return (;
        planned=length(yearly), paired=length(comparable),
        simulated_unavailable=count(row -> ismissing(row.observed.count), yearly),
        expected_unavailable=count(row -> ismissing(row.expected.count), yearly),
        expected_zero=count(expected(0), comparable),
        simulated_zero=count(simulated(0), comparable),
        agreement=count(row -> row.observed.count == row.expected.count, comparable),
        expected_one=count(expected(1), comparable),
        simulated_two_expected_one=count(row -> row.expected.count == 1 && row.observed.count == 2, comparable),
        expected_two=count(expected(2), comparable),
        simulated_one_expected_two=count(row -> row.expected.count == 2 && row.observed.count == 1, comparable),
        simulated_two=count(simulated(2), comparable),
        simulated_two_ratio_defined=count(row -> !ismissing(smaller_peak_ratio(row.observed)), comparable),
        simulated_two_with_small_peak=count(row -> small(row.observed), comparable),
        simulated_two_expected_one_with_small_peak=count(row -> row.expected.count == 1 && small(row.observed), comparable),
        expected_two_ratio_defined=count(row -> !ismissing(smaller_peak_ratio(row.expected)), comparable),
        expected_two_with_small_peak=count(row -> small(row.expected), comparable),
    )
end

function write_pairs(annual, summary, scenario, panel, draws)
    pairs = yearly_pairs(panel, draws)
    for (index, draw) in enumerate(draws)
        for (input, location_pairs) in zip(panel.inputs, pairs), row in location_pairs[index]
            loc = input.loc
            csv_row(annual, scenario, draw.replicate, loc.country_code, loc.id, row.year,
                    row.observed.count, row.expected.count, smaller_peak_ratio(row.observed),
                    smaller_peak_ratio(row.expected))
        end
        for country in ("JP", "US")
            years = [row for (input, location_pairs) in zip(panel.inputs, pairs)
                     if input.loc.country_code == country for row in location_pairs[index]]
            csv_row(summary, scenario, draw.replicate, country, count_summary(years)...)
        end
    end
end

function main(args)
    length(args) == 3 || error("usage: julia --project=. $ENTRY_POINT M9_BUNDLE NEW_OUTPUT_DIR REPLICATES")
    bundle_dir, output = abspath.(args[1:2])
    replicates = parse(Int, args[3])
    1 <= replicates <= (typemax(Int) - 12) ÷ 16 ||
        error("supply a positive replicate count in the supported seed range")
    (ispath(output) || islink(output)) && error("choose a new output directory")
    started = now(UTC)
    bundle = read_m9_bundle(bundle_dir; outcomes=false)
    expected_ids = Set(id for group in geographic_folds() for id in group.targets)
    Set(loc.id for loc in bundle.locations) == expected_ids || error("expected all 57 study locations")
    pins = Dict(name => joinpath(ROOT, PILOT_PINS, name) for name in ("parameters.toml", "run.toml"))
    parameters, settings = TOML.parsefile(pins["parameters.toml"]), TOML.parsefile(pins["run.toml"])
    manifest_path = joinpath(bundle_dir, "manifest.toml")
    manifest = TOML.parsefile(manifest_path)
    draws = [observation_draws(index, replicates) for index in eachindex(SCENARIOS)]
    project = Base.active_project()
    environment = joinpath(dirname(project), "Manifest.toml")
    record = Dict(
        "data_kind" => "synthetic", "command" =>
            "julia --startup-file=no --project=. $ENTRY_POINT \"\$M9_BUNDLE\" \"\$OUTPUT\" $replicates",
        "code_revision" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
        "julia_version" => string(VERSION), "project_sha256" => file_sha256(project),
        "environment_manifest_sha256" => isfile(environment) ? file_sha256(environment) : "no Manifest.toml",
        "input_sha256" => merge(Dict("m9/$name" => digest for (name, digest) in manifest["files"]),
                                Dict("m9/manifest.toml" => file_sha256(manifest_path)),
                                Dict("$PILOT_PINS/$name" => file_sha256(path) for (name, path) in pins)),
        "location_ids" => [loc.id for loc in bundle.locations], "years" => collect(YEARS),
        "week_eligibility" => "source coverage present and denominator positive, shared by both series",
        "reporting" => "constant", "japan_law" => "NB2", "us_law" => "PCR beta-binomial",
        "rng" => "Xoshiro", "fit_starts" => 0,
        "seeds_by_scenario" => Dict(string(s) => [draw.seed for draw in d] for (s, d) in zip(SCENARIOS, draws)),
        "outbreak_rule" => Dict(string(k) => Float64(v) for (k, v) in pairs(RULE)),
        "small_peak_ratio_strict_upper_bound" => Float64(SMALL_PEAK_RATIO),
        "started_utc" => string(started),
    )
    mktempdir(mkpath(dirname(output))) do staging
        open(joinpath(staging, "annual-counts.csv"), "w") do annual
            open(joinpath(staging, "summary.csv"), "w") do summary
                csv_row(annual, "scenario", "replicate", "country", "location_id", "year",
                        "simulated_count", "expected_count", "simulated_smaller_to_larger_peak",
                        "expected_smaller_to_larger_peak")
                csv_row(summary, "scenario", "replicate", "country", keys(count_summary(()))...)
                for (scenario, scenario_draws) in zip(SCENARIOS, draws)
                    panel = generating_inputs(bundle, scenario, parameters, settings)
                    write_pairs(annual, summary, scenario, panel, scenario_draws)
                end
            end
        end
        record["ended_utc"] = string(now(UTC))
        write_toml(joinpath(staging, "run.toml"), record)
        mv(staging, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12OutbreakObservation.main(ARGS)
end
