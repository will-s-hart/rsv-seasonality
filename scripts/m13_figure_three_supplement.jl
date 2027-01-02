module FigureThreeSupplement

using Dates: Date, Day
using RSVSeasonality: summarize_outbreak_refits, summarize_paired_outbreak_refits

const SCENARIOS = (:fitted, :no_climate, :monotonic, :capped, :fixed_susceptibility)

calendar_date(day_one, day) = day_one + Day(day - 1)

function annual_scenario(fit, key, scenario, monotonic_refit_failed)
    ismissing(fit) && return (; row=missing, status=:fitted_fit_failed)
    annual = get(fit, key, missing)
    row = ismissing(annual) ? missing : getproperty(annual, scenario)
    if scenario === :monotonic && monotonic_refit_failed
        ismissing(row) || throw(ArgumentError("failed monotonic fit supplies an annual row"))
        return (; row, status=:monotonic_fit_failed)
    end
    status = !ismissing(annual) && ismissing(row) ? :scenario_unavailable : :count
    return (; row, status)
end

function peak_intervals!(table, season, day_one, scenario, selected, level)
    (; key) = season
    fitted_fit_failed = count(draw -> draw.status === :fitted_fit_failed, selected)
    monotonic_fit_failed = count(draw -> draw.status === :monotonic_fit_failed, selected)
    scenario_unavailable = count(draw -> draw.status === :scenario_unavailable, selected)
    samples = map(selected) do (; row, status)
        status in (:fitted_fit_failed, :monotonic_fit_failed) ? missing : Dict(key => row)
    end
    summary = only(summarize_outbreak_refits(samples, [key]; level))
    (; draws, counts_available) = summary
    counts_unavailable = summary.counts_unavailable - scenario_unavailable
    (; location_id, year, season_start, season_end) = season
    common = (; location_id, year, season_start, season_end, scenario, draws, fitted_fit_failed,
              monotonic_fit_failed, scenario_unavailable, counts_available, counts_unavailable,
              level=float(level))
    for (metric, peak) in ((:first_peak_date, summary.first_peak),
                           (:second_peak_date, summary.second_peak))
        lower, upper = ismissing(peak.interval) ? (missing, missing) :
                       calendar_date.(Ref(day_one), peak.interval)
        push!(table, (; common..., metric, peaks_absent=peak.absent, defined=peak.dates_available,
                      undefined=peak.dates_missing, lower, upper))
    end
    ratio = summary.second_to_first
    lower, upper = ismissing(ratio.interval) ? (missing, missing) : float.(ratio.interval)
    push!(table, (; common..., metric=:second_to_first_height, peaks_absent=summary.second_peak.absent,
                  defined=ratio.ratios_available, undefined=ratio.ratios_missing, lower, upper))
    return nothing
end

function count_transitions!(table, season, scenario, fitted, changed)
    (; key, location_id, year, season_start, season_end) = season
    samples = map(fitted, changed) do full, alternative
        if full.status === :fitted_fit_failed
            return missing
        end
        # The existing paired helper only calls the alternative "capped". It also
        # uses known counts on either side to bound the two-to-one share.
        return Dict(key => (; fitted=full.row, capped=alternative.row))
    end
    paired = only(summarize_paired_outbreak_refits(samples, [key]))
    (; draws, pairs_available) = paired
    fitted_fit_failed = paired.failed
    monotonic_fit_failed = count(draw -> draw.status === :monotonic_fit_failed, changed)
    scenario_unavailable = sum(zip(fitted, changed)) do (full, alternative)
        alternative.status !== :monotonic_fit_failed &&
            (full.status === :scenario_unavailable || alternative.status === :scenario_unavailable)
    end
    counts_unavailable = draws - fitted_fit_failed - monotonic_fit_failed -
                         scenario_unavailable - pairs_available
    transitions = sort!(union(collect(keys(paired.transition_frequencies)), [(2, 1)]))
    for (fitted_count, scenario_count) in transitions
        result = get(paired.transition_frequencies, (fitted_count, scenario_count),
                     (; draws=0, frequency=pairs_available == 0 ? missing : 0.0))
        lower, upper = (fitted_count, scenario_count) == (2, 1) ?
                       paired.two_to_one.all_draws_bounds : (missing, missing)
        push!(table, (; location_id, year, season_start, season_end, scenario, fitted_count,
                      scenario_count, draws, fitted_fit_failed, monotonic_fit_failed,
                      scenario_unavailable, counts_unavailable, pairs_available,
                      transition_draws=result.draws, frequency_among_pairs=result.frequency,
                      documented_share_all_draws=result.draws / draws,
                      two_to_one_lower_all_draws=lower, two_to_one_upper_all_draws=upper))
    end
    return nothing
end

"""
    supplement_tables(refits, seasons; planned_draws, monotonic_fit_failed, level=0.95)

Consume one entry per prescribed resampling draw, in plan order, using
`missing` for a failed fitted neural model. Successful entries index annual
scenario rows from `second_outbreak_surveillance` by `(location_id, year)`.
For each key, `seasons` supplies a named tuple with `days` from
`outbreak_years` and `day_one`, the calendar date of model day 1. Pass a
Boolean vector in the same draw order for failures of the monotonic refit.
An omitted annual row or a row with a missing count is count unavailable.
A scenario with value `missing` in an annual row marks an unavailable trajectory.

Return paired count-transition rows and conditional peak interval rows.
Each row carries the total number of prescribed draws and its own eligible
denominator. Tables have one fitted neural model per call.
"""
function supplement_tables(refits::AbstractVector, seasons::AbstractDict;
                           planned_draws::Integer, monotonic_fit_failed::AbstractVector{Bool},
                           level::Real=0.95)
    Base.require_one_based_indexing(refits, monotonic_fit_failed)
    planned_draws > 0 && !(planned_draws isa Bool) && length(refits) == planned_draws ||
        throw(ArgumentError("supply one slot for each prescribed draw"))
    length(monotonic_fit_failed) == planned_draws ||
        throw(ArgumentError("supply one Boolean monotonic fit failure flag per draw"))
    !isempty(seasons) || throw(ArgumentError("supply the report-defined location and season keys"))
    for fit in skipmissing(refits)
        fit isa AbstractDict && all(key -> haskey(seasons, key), keys(fit)) ||
            throw(ArgumentError("each successful draw needs a dictionary of requested annual keys"))
    end
    transitions = NamedTuple[]
    intervals = NamedTuple[]
    for key in sort!(collect(keys(seasons)))
        location_id, year = key
        (; days, day_one) = seasons[key]
        day_one isa Date || throw(ArgumentError("day_one must be a calendar date"))
        season_start, season_end = ismissing(days) ? (missing, missing) :
                                   calendar_date.(Ref(day_one), (first(days), last(days)))
        season = (; key, location_id, year, season_start, season_end)
        selected = map(SCENARIOS) do scenario
            [annual_scenario(fit, key, scenario, failed) for (fit, failed) in zip(refits, monotonic_fit_failed)]
        end
        for (scenario, rows) in zip(SCENARIOS, selected)
            peak_intervals!(intervals, season, day_one, scenario, rows, level)
            scenario === :fitted || count_transitions!(transitions, season, scenario, first(selected), rows)
        end
    end
    return (; transitions, intervals)
end

csv_field(::Missing) = ""
function csv_field(value)
    field = string(value)
    return any(in((',', '"', '\r', '\n')), field) ? "\"" * replace(field, "\"" => "\"\"") * "\"" : field
end

function write_csv(path, rows)
    open(path, "w") do io
        println(io, join(keys(first(rows)), ','))
        for row in rows
            println(io, join(map(csv_field, values(row)), ','))
        end
    end
end

"""
    write_figure_three_supplement(output, refits, seasons; options...)

Write `count_transitions.csv` and `peak_intervals.csv` to a new directory.
Pass the planned draws and interval level as in [`supplement_tables`](@ref).
"""
function write_figure_three_supplement(output, refits, seasons; options...)
    tables = supplement_tables(refits, seasons; options...)
    mkpath(dirname(output))
    mkdir(output)
    write_csv(joinpath(output, "count_transitions.csv"), tables.transitions)
    write_csv(joinpath(output, "peak_intervals.csv"), tables.intervals)
    return tables
end

end
