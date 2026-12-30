#!/usr/bin/env julia

module M12SecondOutbreakEvidence

using Dates, SHA, TOML
using Random: Xoshiro
using Statistics: mean
using RSVSeasonality: NB2, BetaBinomialPositivity, JapanObservation, SentinelSites,
    ReportingUnknown, USObservation, ReportedTests, PCR, observation_loglikelihood,
    sample_reports, sample_positives, annual_surveillance_outbreaks, PROVISIONAL_OUTBREAK_RULE,
    clears_calibrated_fit_gain

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks
using .M9FittingInputs.M9BundleFormat: FIRST_DAY, day_index, geography

const YEAR = 2015
const DESIGN = (
    (; country="JP", id="JP-01", baseline=0.09, first_height=1.4, parameter="japan_nb2_shape"),
    (; country="US", id="hhs1", baseline=0.009, first_height=0.15, parameter="pcr_concentration"),
)
const PEAK_WEEKS = (8, 30)
const PEAK_HALF_WIDTHS = (8, 5)
const RATIOS = (0.10, 0.25, 0.50)
const ALPHA = 1 // 20
const CALIBRATION_DRAWS = 1999
const EVALUATION_DRAWS = 2000
const SEEDS = (calibration=120_000_001, evaluation_one=120_000_002, evaluation_two=120_000_003)
const ROOT = dirname(@__DIR__)
const ENTRY_POINT = "scripts/m12_second_outbreak_evidence.jl"
const PILOT_PARAMETERS = joinpath(ROOT, "data", "pilots", "m5-blind", "fits",
                                  "temporal", "linear", "parameters.toml")

function pulse(week, centre, half_width)
    distance = abs(week - centre)
    return distance >= half_width ? 0.0 : (1 + cospi(distance / half_width)) / 2
end

function expected_activity(year_weeks, baseline, first_height, ratio)
    one = [baseline + (first_height - baseline) * pulse(w, PEAK_WEEKS[1], PEAK_HALF_WIDTHS[1]) for w in year_weeks]
    two = one .+ [(ratio * first_height - baseline) * pulse(w, PEAK_WEEKS[2], PEAK_HALF_WIDTHS[2]) for w in year_weeks]
    return (; one, two)
end

schedule_observation(::Val{:JP}, sites) = JapanObservation(0, SentinelSites(sites, ReportingUnknown))
schedule_observation(::Val{:US}, tests) = USObservation(PCR, 0, ReportedTests(PCR, tests))
observation_model(schedule::JapanObservation, rate, dispersion) = NB2(rate * schedule.sites.network_sites, dispersion)
observation_model(::USObservation, rate, dispersion) = BetaBinomialPositivity(rate, dispersion)
expected_reports(::JapanObservation, model::NB2) = model.mu
expected_reports(schedule::USObservation, model::BetaBinomialPositivity) = schedule.denominator.tests * model.p

sample_week(rng, schedule::JapanObservation, model::NB2) =
    JapanObservation(sample_reports(rng, model), schedule.sites)
sample_week(rng, schedule::USObservation, model::BetaBinomialPositivity) =
    USObservation(PCR, sample_positives(rng, schedule.denominator.tests, model), schedule.denominator)

weekly_gain(report, one, two) = observation_loglikelihood(report, two) - observation_loglikelihood(report, one)

function draw_gains(rng, schedule, one, two, generator, draws)
    return map(1:draws) do _
        gain = sum(zip(schedule, one, two, generator)) do (week, one_peak, two_peaks, truth)
            return weekly_gain(sample_week(rng, week, truth), one_peak, two_peaks)
        end
        isfinite(gain) || error("paired weekly gain must be finite")
        return gain
    end
end

function calibrated_cutoff(gains, alpha)
    # The upper-tail rank includes ties and the new draw itself.
    n = length(gains)
    rank = floor(Int, (n + 1) * alpha)
    1 <= rank <= n || throw(ArgumentError("calibration draws must resolve the chosen tail probability"))
    all(isfinite, gains) || throw(ArgumentError("calibration gains must be finite"))
    return sort(gains)[n + 1 - rank]
end

function expected_pair(starts, schedule, days, baseline, first_height, ratio, dispersion)
    # Number native weeks by midpoint, including enough weeks either side of the year.
    first_week = searchsortedfirst(starts, first(days) - 3)
    weeks = [1 + (start - starts[first_week]) ÷ 7 for start in starts]
    activity = expected_activity(weeks, baseline, first_height, ratio)
    one = observation_model.(schedule, activity.one, dispersion)
    two = observation_model.(schedule, activity.two, dispersion)
    expected = map((one, two)) do models
        only(annual_surveillance_outbreaks(starts, schedule, starts, models,
                                          [YEAR => days]; PROVISIONAL_OUTBREAK_RULE...)).expected
    end
    isequal(map(row -> row.count, expected), (1, 2)) || error("expected one and two covered outbreaks")
    isequal(expected[1].first_peak, expected[2].first_peak) || error("first peak changed")
    changed = findall(activity.one .!= activity.two)
    all(i -> starts[i] + 3 in days, changed) || error("added activity falls outside the year")
    extra_reports = sum(expected_reports(schedule[i], two[i]) - expected_reports(schedule[i], one[i]) for i in changed)
    return (; one, two, changed, expected_ratio=expected[2].second_to_first, extra_reports)
end

function compare(schedule, pair, rngs)
    # Weekly log masses cancel exactly wherever the two models are identical.
    weeks, one, two = schedule[pair.changed], pair.one[pair.changed], pair.two[pair.changed]
    calibration = draw_gains(rngs.calibration, weeks, one, two, one, CALIBRATION_DRAWS)
    null_cutoff = calibrated_cutoff(calibration, ALPHA)
    evaluation_one = draw_gains(rngs.evaluation_one, weeks, one, two, one, EVALUATION_DRAWS)
    evaluation_two = draw_gains(rngs.evaluation_two, weeks, one, two, two, EVALUATION_DRAWS)
    supports_two(gain) = clears_calibrated_fit_gain(gain, null_cutoff)
    return (; null_cutoff, false_positives=count(supports_two, evaluation_one),
            undetected=count(!supports_two, evaluation_two), mean_gain_one=mean(evaluation_one),
            mean_gain_two=mean(evaluation_two))
end

function write_record(output, bundle, started, parameters, rows)
    manifest = TOML.parsefile(joinpath(bundle, "manifest.toml"))
    inputs = Dict("m9/$name" => manifest["files"][name] for name in
                  ("locations.csv", "hhs_members.csv", "weekly.csv"))
    inputs[relpath(PILOT_PARAMETERS, ROOT)] = bytes2hex(open(sha256, PILOT_PARAMETERS))
    environment = joinpath(dirname(Base.active_project()), "Manifest.toml")
    table(row) = Dict(string(key) => value for (key, value) in pairs(row))
    record = Dict(
        "data_kind" => "synthetic", "fit_starts" => 0,
        "command" => "julia --startup-file=no --project=. $ENTRY_POINT \"\$M9_BUNDLE\" \"\$OUTPUT\"",
        "code_revision" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
        "julia_version" => string(VERSION),
        "environment_manifest_sha256" => isfile(environment) ? bytes2hex(open(sha256, environment)) : "no Manifest.toml",
        "started_utc" => string(started), "ended_utc" => string(now(UTC)),
        "input_sha256" => inputs, "year" => YEAR, "design" => table.(collect(DESIGN)),
        "peak_weeks" => collect(PEAK_WEEKS), "peak_half_width_weeks" => collect(PEAK_HALF_WIDTHS),
        "peak_ratios" => collect(RATIOS), "outbreak_rule" => table(map(Float64, PROVISIONAL_OUTBREAK_RULE)),
        "observation_laws" => Dict("JP" => "NB2", "US" => "PCR beta-binomial"),
        "dispersion" => Dict(design.parameter => parameters[design.parameter] for design in DESIGN),
        "alpha" => Float64(ALPHA), "rng" => "Xoshiro", "seeds" => table(SEEDS),
        "calibration_draws" => CALIBRATION_DRAWS, "evaluation_draws" => EVALUATION_DRAWS,
        "results" => table.(rows),
    )
    mktempdir(mkpath(dirname(output))) do staging
        open(io -> TOML.print(io, record; sorted=true), joinpath(staging, "run.toml"), "w")
        mv(staging, output)
    end
end

function main(args)
    length(args) == 2 || error("usage: julia --project=. $ENTRY_POINT M9_BUNDLE NEW_OUTPUT_DIR")
    bundle, output = abspath.(args)
    (ispath(output) || islink(output)) && error("choose a fresh output directory")
    started = now(UTC)
    g = geography(joinpath(bundle, "locations.csv"), joinpath(bundle, "hhs_members.csv"))
    all(design -> g.countries[design.id] == design.country, DESIGN) || error("unexpected surveillance calendars")
    by_location = read_weeks(joinpath(bundle, "weekly.csv"), g.ids, g.countries; outcomes=false)
    parameters = TOML.parsefile(PILOT_PARAMETERS)
    rngs = map(Xoshiro, SEEDS)
    println("Synthetic comparison, $CALIBRATION_DRAWS calibration and $EVALUATION_DRAWS evaluation draws per expectation and setting")
    rows = mapreduce(vcat, DESIGN) do (; country, id, baseline, first_height, parameter)
        weeks = filter(by_location[id]) do week
            week.coverage == "present" && coalesce(week.denominator > 0, false)
        end
        starts = [first(week.days) for week in weeks]
        days = day_index(Date(YEAR, 1, 1), FIRST_DAY[country]):day_index(Date(YEAR, 12, 31), FIRST_DAY[country])
        schedule = [schedule_observation(Val(Symbol(country)), week.denominator) for week in weeks]
        map(collect(RATIOS)) do ratio
            pair = expected_pair(starts, schedule, days, baseline, first_height, ratio, parameters[parameter])
            result = compare(schedule, pair, rngs)
            row = (; country, id, ratio, pair.expected_ratio, pair.extra_reports, changed_weeks=length(pair.changed), result...)
            println(row)
            return row
        end
    end
    write_record(output, bundle, started, parameters, rows)
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12SecondOutbreakEvidence.main(ARGS)
end
