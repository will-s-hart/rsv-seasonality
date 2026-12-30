#!/usr/bin/env julia

module M12WeakOutbreaks

using Dates: Date, Week, UTC, now, value
using Random: Xoshiro
using SHA: sha256
using Statistics: median
using TOML
using RSVSeasonality
using RSVSeasonality: PROVISIONAL_OUTBREAK_RULE

const ENTRY_POINT = "scripts/m12_weak_outbreaks.jl"
const SEED = 721260
const DRAWS = 512
const YEAR = 2015
const YEARS = [YEAR => (0:364)]
const PRIMARY_DAY = 45
const HALF_WIDTH_DAYS = 42
const MATCH_DAYS = 14
const HEIGHT_FRACTION = 1 // 10
const SEPARATIONS_WEEKS = (10, 16, 22)
const RELATIVE_HEIGHTS = (4//100, 8//100, 12//100, 25//100, 50//100)
# The reference settings come from the predictive count example. The second
# setting halves weekly exposure and increases overdispersion.
const SURVEILLANCE = (
    (; country=:Japan, setting=:reference, baseline=1//100, amplitude=1//1,
       exposures=(80, 120), dispersion=30, law="negative binomial"),
    (; country=:Japan, setting=:noisier, baseline=1//100, amplitude=1//1,
       exposures=(40, 60), dispersion=10, law="negative binomial"),
    (; country=:US, setting=:reference, baseline=2//1000, amplitude=12//100,
       exposures=(2400, 3600), dispersion=1500, law="PCR beta-binomial"),
    (; country=:US, setting=:noisier, baseline=2//1000, amplitude=12//100,
       exposures=(1200, 1800), dispersion=500, law="PCR beta-binomial"),
)

function week_starts(country)
    first_start = country == :Japan ? Date(2014, 9, 8) : Date(2014, 9, 7)
    origin = Date(YEAR, 1, 1)
    return [value(date - origin) for date in first_start:Week(1):Date(2016, 5, 1)]
end

pulse(day, centre) = max(0, 1 - abs(day - centre) // HALF_WIDTH_DAYS)

report_model(::Val{:Japan}, exposure, rate, dispersion) = NB2(exposure * rate, dispersion)
report_model(::Val{:US}, exposure, rate, dispersion) = BetaBinomialPositivity(rate, dispersion)
sample_activity(rng, exposure, model::NB2) = sample_reports(rng, model) // exposure
sample_activity(rng, exposure, model::BetaBinomialPositivity) =
    sample_positives(rng, exposure, model) // exposure

function count_both_rules(starts, activity)
    provisional = only(annual_outbreaks(starts, activity, YEARS; PROVISIONAL_OUTBREAK_RULE...))
    if ismissing(provisional.count) || iszero(provisional.count)
        return (; provisional, filtered=provisional)
    end
    largest = maximum(peak -> peak.height, provisional.peaks)
    peaks = filter(peak -> peak.height >= HEIGHT_FRACTION * largest, provisional.peaks)
    filtered = (; provisional.year, count=length(peaks), peaks)
    return (; provisional, filtered)
end

function match_pulses(row, days)
    ismissing(row.count) && return missing
    # The two date windows are disjoint, and peaks are at least eight weeks apart.
    matches = map(days) do day
        findfirst(peak -> abs(peak.midpoint - day) <= MATCH_DAYS, row.peaks)
    end
    primary_found = !isnothing(first(matches))
    second_found = length(days) == 2 && !isnothing(matches[2])
    error_days = missing
    relative_height = missing
    if primary_found && second_found
        second = row.peaks[matches[2]]
        error_days = abs(second.midpoint - days[2])
        relative_height = second.height / maximum(peak -> peak.height, row.peaks)
    end
    return (; exact_count=row.count == length(days), surplus_count=row.count > length(days),
            unmatched_peak=row.count > count(!isnothing, matches), primary_found, second_found,
            both_found=primary_found && second_found, error_days, relative_height)
end

median_or_missing(values) = isempty(values) ? missing : median(values)

function summarize(draw_matches, expected_row, days)
    available = collect(skipmissing(draw_matches))
    expected = coalesce(match_pulses(expected_row, days),
                        (; primary_found=missing, second_found=missing, relative_height=missing))
    two_pulses = length(days) == 2
    return (; expected_count=expected_row.count, expected_primary=expected.primary_found,
            expected_second=two_pulses ? expected.second_found : missing,
            expected_relative_height=expected.relative_height,
            available=length(available), exact_count=count(row -> row.exact_count, available),
            surplus_count=count(row -> row.surplus_count, available),
            unmatched_peak=count(row -> row.unmatched_peak, available),
            primary_found=count(row -> row.primary_found, available),
            second_found=two_pulses ? count(row -> row.second_found, available) : missing,
            both_found=two_pulses ? count(row -> row.both_found, available) : missing,
            median_second_error_days=median_or_missing(collect(skipmissing(row.error_days for row in available))),
            median_second_relative_height=median_or_missing(collect(skipmissing(row.relative_height for row in available))))
end

function compare_rules(rng, setting, separation_weeks, relative_height, draws)
    primary = PRIMARY_DAY
    secondary = primary + 7 * separation_weeks
    days = iszero(relative_height) ? (primary,) : (primary, secondary)
    starts = week_starts(setting.country)
    rates = map(starts) do start
        midpoint = start + 3
        intensity = pulse(midpoint, primary) + relative_height * pulse(midpoint, secondary)
        return setting.baseline + setting.amplitude * intensity
    end
    exposures = [setting.exposures[isodd(i) ? 1 : 2] for i in eachindex(rates)]
    models = report_model.(Ref(Val(setting.country)), exposures, rates, setting.dispersion)
    expected = count_both_rules(starts, rates)
    draw_matches = map(1:draws) do _
        activity = sample_activity.(Ref(rng), exposures, models)
        counted = count_both_rules(starts, activity)
        return map(row -> match_pulses(row, days), counted)
    end
    return map(keys(expected)) do rule
        measures = summarize([row[rule] for row in draw_matches], expected[rule], days)
        (; setting.country, setting.setting, planted_count=length(days),
           separation_weeks, relative_height, rule, draws, measures...)
    end
end

tsv_value(x) = string(x)
tsv_value(::Missing) = ""
tsv_value(x::Rational) = string(Float64(x))

function run_record(started)
    root = dirname(@__DIR__)
    project = Base.active_project()
    manifest = joinpath(dirname(project), "Manifest.toml")
    digest(path) = bytes2hex(sha256(read(path)))
    return Dict(
        "data_kind" => "synthetic",
        "command" => "julia --startup-file=no --project=. $ENTRY_POINT \"\$OUTPUT\"",
        "code_revision" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia_version" => string(VERSION), "project_sha256" => digest(project),
        "environment_manifest_sha256" => isfile(manifest) ? digest(manifest) : "no Manifest.toml",
        "input_sha256" => Dict{String,String}(),
        "year" => YEAR, "primary_day_since_jan1" => PRIMARY_DAY,
        "triangle_half_width_days" => HALF_WIDTH_DAYS, "match_days" => MATCH_DAYS,
        "separations_weeks" => collect(SEPARATIONS_WEEKS),
        "relative_heights" => Float64.(collect(RELATIVE_HEIGHTS)),
        "reporting_settings" => [Dict(string(k) => v isa Tuple ? collect(v) :
                                      v isa Symbol || v isa Rational ? tsv_value(v) : v
                                      for (k, v) in pairs(setting)) for setting in SURVEILLANCE],
        "calendar" => "complete native weeks starting 2014-09-08 (Japan) or 2014-09-07 (US), through 2016-05-01",
        "minimum_relative_height" => Float64(HEIGHT_FRACTION),
        "provisional_rule" => Dict(string(k) => v isa Rational ? Float64(v) : v
                                   for (k, v) in pairs(PROVISIONAL_OUTBREAK_RULE)),
        "week_eligibility" => "full 2015 calendar plus surrounding weeks for both rules",
        "rng" => "Xoshiro", "seed" => SEED, "draws_per_setting" => DRAWS,
        "fit_starts" => 0, "started_utc" => string(started))
end

function main(args)
    length(args) == 1 || error("usage: julia --project=. $ENTRY_POINT NEW_OUTPUT_DIR")
    output = abspath(only(args))
    (ispath(output) || islink(output)) && error("choose a new output directory")
    record = run_record(now(UTC))
    rng = Xoshiro(SEED)
    scenarios = [(0, 0//1); [(weeks, height) for weeks in SEPARATIONS_WEEKS
                             for height in RELATIVE_HEIGHTS]]
    mktempdir(mkpath(dirname(output))) do staging
        open(joinpath(staging, "summary.tsv"), "w") do io
            header = true
            for setting in SURVEILLANCE, (weeks, height) in scenarios
                rows = compare_rules(rng, setting, weeks, height, DRAWS)
                if header
                    println(io, join(keys(first(rows)), '\t'))
                    header = false
                end
                for row in rows
                    println(io, join(tsv_value.(values(row)), '\t'))
                end
            end
        end
        record["ended_utc"] = string(now(UTC))
        open(io -> TOML.print(io, record; sorted=true), joinpath(staging, "run.toml"), "w")
        mv(staging, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12WeakOutbreaks.main(ARGS)
end
