module M13OutbreakInterpretation

using Dates
using RSVSeasonality: outbreak_years, seasonal_outbreaks, interpret_climate_comparison,
    _outbreak_observed_activity
using TOML

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks, weekly_observation, _geographic_week
using .M9FittingInputs.M9BundleFormat: geography, native_week_starts

export outbreak_reference, read_outbreak_reference, outbreak_interpretation,
    write_outbreak_interpretation

const ORIGIN = Date(2013, 1, 1)
const CONFIGURATIONS = ("shared", "rainfall", "japan_baseline_change")
const SERIES = (:observed, :unconstrained, :monotonic)
const FITS = (:unconstrained, :monotonic)

day_number(date) = Dates.value(date - ORIGIN)
week_key(id, week) = (id, week.start_date, week.end_date)
activity(obs) = ismissing(obs) ? missing : _outbreak_observed_activity(obs)

"""
    outbreak_reference(locations, weeks)

Fix the outbreak years and score coverage from surveillance alone. Supply
the scheduled locations (with `id` and `country_code`) and the full M9
native calendar for each, with explicit missing observations. The first
native week can start in December 2012. It provides context for counting,
as in the reported-outbreak tables. Only weeks wholly within 2013–2017
enter the training and geographic score comparisons.
"""
function outbreak_reference(locations, weeks)
    ids = [location.id for location in locations]
    !isempty(ids) && allunique(ids) && Set(ids) == Set(keys(weeks)) ||
        throw(ArgumentError("supply the native calendars for exactly the scheduled locations"))
    sites = map(locations) do (; id, country_code)
        country_code in ("JP", "US") || throw(ArgumentError("unsupported country $country_code"))
        native = weeks[id]
        native_starts = native_week_starts(country_code)
        getproperty.(native, :start_date) == native_starts &&
            all(w -> w.end_date == w.start_date + Day(6) &&
                     w.source_week_year == year(w.start_date + Day(3)), native) ||
            throw(ArgumentError("$id must supply the complete native calendar in date order"))
        starts = day_number.(native_starts)
        observations = [weekly_observation(country_code, w) for w in native]
        reported = activity.(observations)
        native_years = [w.source_week_year => starts[i] for (i, w) in enumerate(native)
                        if i == 1 || native[i - 1].source_week_year != w.source_week_year]
        years = outbreak_years(starts, reported, native_years)
        keys = [week_key(id, w) for w in native]
        denominators = [w.denominator for w in native]
        coverage = (; id, country_code, years=first.(years),
                     weeks=Dict(key => !ismissing(obs) for (key, w, obs) in zip(keys, native, observations)
                                if _geographic_week(w)))
        return (; id, country_code, keys, starts, years, reported, denominators, coverage)
    end
    return (; sites, coverage=getproperty.(sites, :coverage))
end

"""Read only the surveillance and geography tables from a version 1 M9 bundle."""
function read_outbreak_reference(bundle)
    path(name) = joinpath(bundle, name)
    manifest = TOML.parsefile(path("manifest.toml"))
    get(manifest, "schema_version", nothing) === 1 || error("expected M9 bundle schema version 1")
    g = geography(path("locations.csv"), path("hhs_members.csv"))
    locations = [(; id, country_code=g.countries[id]) for id in g.ids]
    return outbreak_reference(locations, read_weeks(path("weekly.csv"), g.ids, g.countries))
end

function check_activity(fits, reference)
    calendar = Dict(key => site.country_code for site in reference.sites for key in site.keys)
    for fit in fits
        ismissing(fit) && continue
        for (key, value) in fit
            haskey(calendar, key) || throw(ArgumentError("fitted activity outside the native calendar: $key"))
            ismissing(value) && continue
            value isa Real && !(value isa Bool) && isfinite(value) && value >= 0 &&
                (calendar[key] == "JP" || value <= 1) ||
                throw(ArgumentError("invalid fitted surveillance activity at $key"))
        end
    end
end

exposed(n) = !ismissing(n) && n > 0

function expected_activity(site, fit)
    return [exposed(denominator) && !ismissing(fit) ? get(fit, key, missing) : missing
            for (key, denominator) in zip(site.keys, site.denominators)]
end

"""
    outbreak_interpretation(reference; unconstrained=missing, monotonic=missing,
                            figure_five=missing, geography=missing, simulation_complete=false)

Apply the agreed outbreak rule to reports and the two independently fitted
primary models, using the same report-defined years. Each fit is a dictionary
keyed by `(location_id, week_start, week_end)`, with fitted cases per sentinel
site (Japan) or PCR positivity as a proportion (US). Use `missing` for an
unusable fit and omit or mark individual unavailable weeks as `missing`.

Pass the products of `figure_five_summary` and
`summarize_geographic_predictions` directly. The plan comes from the
reference surveillance and cannot shrink when predictions or scores are
missing. Set `simulation_complete=true` only when the planned study has
finished.
"""
function outbreak_interpretation(reference; unconstrained=missing, monotonic=missing,
                                 figure_five=missing, geography=missing, simulation_complete=false)
    check_activity((unconstrained, monotonic), reference)
    annual, peaks, week_gaps = NamedTuple[], NamedTuple[], NamedTuple[]
    for site in reference.sites
        activities = (; observed=site.reported, unconstrained=expected_activity(site, unconstrained),
                       monotonic=expected_activity(site, monotonic))
        counts = map(series -> seasonal_outbreaks(site.starts, series, site.years), activities)
        for (i, (year, days)) in enumerate(site.years)
            start_date, end_date = ismissing(days) ? (missing, missing) :
                (ORIGIN + Day(first(days)), ORIGIN + Day(last(days)))
            push!(annual, (; site.id, site.country_code, year, start_date, end_date,
                           map(rows -> rows[i].count, counts)...))
            for (series, rows) in pairs(counts)
                ismissing(rows[i].peaks) && continue
                for (number, peak) in enumerate(rows[i].peaks)
                    push!(peaks, (; site.id, site.country_code, year, series, number,
                                  date=ORIGIN + Day(peak.midpoint), peak.height))
                end
            end
        end
        for (i, (_, start_date, end_date)) in enumerate(site.keys)
            gaps = map(series -> ismissing(series[i]), activities)
            any(gaps) || continue
            push!(week_gaps, (; site.id, site.country_code, start_date, end_date,
                              exposure_available=exposed(site.denominators[i]), gaps...))
        end
    end
    comparisons = Dict(comparison.configuration => comparison for comparison in
                       (ismissing(figure_five) ? () : figure_five.summaries))
    training_input(name) = haskey(comparisons, name) ? comparisons[name].interpretation : missing
    training, rainfall, japan_baseline = training_input.(CONFIGURATIONS)
    geographic = ismissing(geography) ? missing : geography.scores
    decision = interpret_climate_comparison(annual; reference.coverage, training, rainfall,
                                            japan_baseline, geographic, simulation_complete)
    return (; annual, peaks, week_gaps, decision, comparisons,
            score_inputs=(training, rainfall, japan_baseline, geographic))
end

csv_row(io, fields...) = println(io, join((coalesce(field, "") for field in fields), ','))

function write_rows(directory, file, header, rows)
    open(joinpath(directory, file * ".csv"), "w") do io
        println(io, header)
        for row in rows
            csv_row(io, row...)
        end
    end
end

function write_count_agreement(directory, decision)
    locations = sort!(collect(keys(decision.location_counts)))
    write_rows(directory, "outbreak-locations",
               "location_id,country_code,reported_class,observed_missing_years,unconstrained_missing_years,monotonic_missing_years,unconstrained_agrees,monotonic_agrees",
               ((id, r.country_code, r.reported_class, r.observed.unavailable_years,
                 r.unconstrained.unavailable_years, r.monotonic.unavailable_years,
                 r.unconstrained.agrees, r.monotonic.agrees)
                for id in locations for r in (decision.location_counts[id],)))
    write_rows(directory, "outbreak-countries",
               "country_code,model,reported_class,locations,matched_locations,unavailable_locations,mixed_locations,planned_years,omitted_years,observed_missing_years",
               ((country, model, class, totals..., r.mixed_locations, r.planned_years,
                 r.omitted_years, r.unavailable_observed_years)
                for (country, r) in pairs(decision.country_counts) for model in FITS
                for (class, totals) in pairs(getproperty(r, model))))
end

function write_score_coverage(directory, names, score_totals, score_inputs)
    write_rows(directory, "score-gains",
               "comparison,country_code,locations,scored_locations,observed_weeks,paired_weeks,complete,gain,mean_gain",
               ((name, country, r.expected_locations, r.scored_locations, r.observed_weeks, r.paired_weeks,
                 r.complete, r.complete ? r.gain : missing, r.complete ? r.mean_gain : missing)
                for (name, by_country) in zip(names, score_totals) for (country, r) in pairs(by_country)))
    open(joinpath(directory, "score-coverage.csv"), "w") do io
        println(io, "comparison,country_code,location_id,planned_weeks,planned_observed_weeks,planned_unavailable_weeks,omitted_weeks,unexpected_weeks,observation_mismatches,paired_weeks,rows_missing_unconstrained_mass,rows_missing_monotonic_mass,complete")
        for (name, by_country, scores) in zip(names, score_totals, score_inputs)
            by_location = ismissing(scores) ? Dict() : Dict(r.id => r for r in scores)
            for (country, r) in pairs(by_country), id in sort!(collect(keys(r.coverage)))
                gap = r.coverage[id]
                score = get(by_location, id, missing)
                paired = ismissing(score) ? 0 : score.paired_weeks
                missing_free = ismissing(score) ? 0 : count(w -> w.observed && ismissing(w.free_mass), score.rows)
                missing_mono = ismissing(score) ? 0 : count(w -> w.observed && ismissing(w.mono_mass), score.rows)
                csv_row(io, name, country, id, gap.expected_weeks, gap.planned_observed_weeks,
                        gap.planned_unavailable_weeks, gap.omitted_weeks, gap.unexpected_weeks,
                        gap.observation_mismatches, paired, missing_free, missing_mono, gap.complete)
            end
        end
    end
end

"""
    write_outbreak_interpretation(directory, summary)

Write the Figure 2 companion counts and peak dates, annual count agreement,
and the interpretation criteria with training and geographic coverage.
The seasonal end date is inclusive. Blank fields indicate unavailable
values, and `outbreak-week-gaps.csv` flags weekly gaps by series.
"""
function write_outbreak_interpretation(directory, summary)
    (; annual, peaks, week_gaps, decision, comparisons, score_inputs) = summary
    mkpath(directory)
    write_rows(directory, "annual-outbreaks",
               "location_id,country_code,year,season_start_date,season_end_date,observed,unconstrained,monotonic", annual)
    write_rows(directory, "outbreak-peaks",
               "location_id,country_code,year,series,peak_number,peak_date,smoothed_height", peaks)
    write_rows(directory, "outbreak-week-gaps",
               "location_id,country_code,week_start,week_end,exposure_available,observed_missing,unconstrained_missing,monotonic_missing", week_gaps)
    write_count_agreement(directory, decision)
    training = (decision.primary, decision.with_rainfall, decision.with_baseline_change)
    open(joinpath(directory, "training-criteria.csv"), "w") do io
        println(io, "configuration,cold_dry_rise,hot_humid_rise,both_rises,gain,cutoff,clears_cutoff,calibration_status,calibration_draws,unusable_draws")
        for (name, r) in zip(CONFIGURATIONS, training)
            calibration = haskey(comparisons, name) ? comparisons[name].calibration : missing
            status = ismissing(calibration) ? ("not_supplied", missing, missing) :
                (calibration.status, calibration.total, calibration.unusable)
            csv_row(io, name, r.cold_dry, r.hot_humid, r.shape, r.gain, r.cutoff, r.clears_cutoff, status...)
        end
    end
    score_totals = (map(r -> r.countries, training)..., decision.held_out)
    training_scores = map(r -> ismissing(r) ? missing : r.scores, score_inputs[1:3])
    write_score_coverage(directory, (CONFIGURATIONS..., "geographic"), score_totals,
                         (training_scores..., last(score_inputs)))
    write_rows(directory, "interpretation", "criterion,value", (
        ("unconstrained_count_agreement", decision.free_agrees),
        ("monotonic_count_agreement", decision.mono_agrees),
        ("geographic_prediction_pass", decision.geographic_pass),
        ("training_fits_equivalent", decision.fits_equivalent),
        ("practical_fit_margin", decision.fit_margin),
        ("rainfall_removes_hot_humid_rise", decision.rainfall_removes_hot_humid_rise),
        ("support_criteria_met", decision.support),
        ("simulation_complete", decision.simulation_complete),
        ("conclusion", decision.conclusion)))
    return directory
end

end
