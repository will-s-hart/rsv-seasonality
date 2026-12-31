const SEASONAL_OUTBREAK_WINDOW = 26
const SEASONAL_OUTBREAK_SEPARATION = 8

function _seasonal_weekly_activity(week_starts, activity)
    _validate_outbreak_activity(week_starts, activity)
    n = isempty(week_starts) ? 0 : (last(week_starts) - first(week_starts)) ÷ 7 + 1
    values = Vector{Union{Missing,Real}}(missing, n)
    for (start, value) in zip(week_starts, activity)
        values[(start - first(week_starts)) ÷ 7 + 1] = ismissing(value) ? missing :
            _outbreak_comparison_value(value)
    end
    return values
end

function _seasonal_smoothed_activity(values)
    heights = Vector{Union{Missing,Real}}(missing, length(values))
    for i in 2:(length(values) - 1)
        window = view(values, (i - 1):(i + 1))
        any(ismissing, window) && continue
        heights[i] = _outbreak_window_height(collect(skipmissing(window)))
    end
    return heights
end

"""
    outbreak_years(week_starts, reported_activity, native_year_starts)

Find the quietest recurring native week from a location's reported series and use
it as the start of each seasonal year. Supply integer native week starts on a
common day axis and consecutive `year => first_week_start` pairs for the
reporting calendar used to calculate the quiet week (2013–2017 for the main
analysis). Each week starts seven days after the previous week, except omitted
weeks, and adjacent native years have 52 or 53 weeks.

Average the available centred three-week means for each native week number from
1 to 52. Week 53 contributes to smoothing but cannot be a recurring year start.
The earliest week number wins an exact tie. Return one `year => day_range` pair
per starting year except the last, with an inclusive range ending the day before
the next seasonal year. Return missing ranges if no centred mean is available.
Reuse the ranges for every fitted or counterfactual series compared to these
reports. Derive them separately from each dataset's own reports in simulations.
"""
function outbreak_years(week_starts::AbstractVector{<:Integer},
                        reported_activity::AbstractVector{<:Union{Real,Missing}},
                        native_year_starts::AbstractVector{<:Pair{<:Integer,<:Integer}})
    Base.require_one_based_indexing(native_year_starts)
    length(native_year_starts) >= 2 || throw(ArgumentError("need at least two native year starts"))
    for ((year, start), (next_year, next_start)) in
            zip(native_year_starts, Iterators.drop(native_year_starts, 1))
        next_year == year + 1 && next_start - start in (364, 371) ||
            throw(ArgumentError("native year starts must be consecutive and 52 or 53 weeks apart"))
    end
    anchor = last(first(native_year_starts))
    all(start -> mod(start - anchor, 7) == 0, week_starts) ||
        throw(ArgumentError("reported and native year starts must use the same week calendar"))
    native_starts = last.(native_year_starts)
    values = _seasonal_weekly_activity(week_starts, reported_activity)
    heights = _seasonal_smoothed_activity(values)
    quiet_week = nothing
    quiet_mean = missing
    offsets = isempty(week_starts) ? Int[] : [(start - first(week_starts)) ÷ 7 for start in native_starts]
    for week in 1:52
        indices = offsets .+ week
        seasonal = [heights[i] for i in indices if checkbounds(Bool, heights, i) && !ismissing(heights[i])]
        isempty(seasonal) && continue
        average = _outbreak_window_height(seasonal)
        if ismissing(quiet_mean) || average < quiet_mean
            quiet_week, quiet_mean = week, average
        end
    end
    return map(1:(length(native_year_starts) - 1)) do i
        year, start = native_year_starts[i]
        isnothing(quiet_week) && return year => missing
        offset = 7 * (quiet_week - 1)
        return year => ((start + offset):(native_starts[i + 1] + offset - 1))
    end
end

function _outbreak_falls_before_rising(heights, peak, direction, drop)
    height = heights[peak]
    for distance in 1:SEASONAL_OUTBREAK_WINDOW
        i = peak + direction * distance
        checkbounds(Bool, heights, i) || return false
        other = heights[i]
        (ismissing(other) || other > height) && return false
        height - other >= drop * height && return true
    end
    return false
end

function _seasonal_peak_indices(heights, min_trough_drop, min_relative_height)
    candidates = filter(eachindex(heights)) do peak
        height = heights[peak]
        (ismissing(height) || iszero(height)) && return false
        _outbreak_falls_before_rising(heights, peak, -1, min_trough_drop) &&
            _outbreak_falls_before_rising(heights, peak, 1, min_trough_drop) || return false
        lo = max(firstindex(heights), peak - SEASONAL_OUTBREAK_WINDOW)
        hi = min(lastindex(heights), peak + SEASONAL_OUTBREAK_WINDOW)
        nearby = lo:hi
        return height >= min_relative_height * maximum(skipmissing(view(heights, nearby)))
    end
    # A flat maximum represents one peak even if it spans eight or more weeks.
    earliest = [i for (j, i) in enumerate(candidates)
                if j == 1 || candidates[j - 1] != i - 1 || heights[i - 1] != heights[i]]
    sort!(earliest; by=i -> (-heights[i], i))
    retained = Int[]
    for peak in earliest
        all(other -> abs(other - peak) >= SEASONAL_OUTBREAK_SEPARATION, retained) &&
            push!(retained, peak)
    end
    return sort!(retained)
end

"""
    seasonal_outbreaks(week_starts, activity, years; min_trough_drop=1//4, min_relative_height=1//4)

Count and date outbreaks from the centred three-week mean, using seasonal years
from [`outbreak_years`](@ref). Dates and activity use the conventions of
[`annual_outbreaks`](@ref). Use the same years for all series compared with the
reports. The two thresholds are configurable for sensitivity analyses.

In each direction, a candidate must fall by at least the specified fraction
within 26 weeks and before exceeding the candidate's height. A missing centred
mean breaks this search. The candidate must also reach the specified fraction
of the largest available mean within 26 weeks on either side. Consider
candidates in descending height, then in date order, retaining peaks at least
eight weeks from all previously retained peaks. Use the earliest qualifying
week of a flat maximum. These comparisons may cross a seasonal-year boundary.

Return one row per year, with `year`, `count`, and chronological `peaks`. Each
peak gives the native week `midpoint` on the day axis and its smoothed `height`.
A year with any missing or omitted raw week has missing count and peaks. Edge
weeks without a centred mean do not qualify, and a complete year can have zero
peaks. Supply weekly context where it is available.
"""
function seasonal_outbreaks(week_starts::AbstractVector{<:Integer},
                            activity::AbstractVector{<:Union{Real,Missing}},
                            years::AbstractVector{<:Pair};
                            min_trough_drop::Real=1//4, min_relative_height::Real=1//4)
    for threshold in (min_trough_drop, min_relative_height)
        0 < threshold <= 1 && !(threshold isa Bool) ||
            throw(ArgumentError("peak fractions must be in (0, 1]"))
    end
    values = _seasonal_weekly_activity(week_starts, activity)
    heights = _seasonal_smoothed_activity(values)
    peak_indices = _seasonal_peak_indices(heights, _outbreak_comparison_value(min_trough_drop),
                                         _outbreak_comparison_value(min_relative_height))
    input_type = Base.nonmissingtype(eltype(activity))
    return map(years) do (year, days)
        unavailable = (; year, count=missing, peaks=missing)
        ismissing(days) && return unavailable
        days isa AbstractUnitRange{<:Integer} && length(days) in (364, 371) ||
            throw(ArgumentError("seasonal year ranges must span 52 or 53 native weeks"))
        isempty(values) && return unavailable
        first_day = first(week_starts)
        (first(days) - first_day) % 7 == 0 ||
            throw(ArgumentError("seasonal years must start on the supplied native week calendar"))
        first_week = (first(days) - first_day) ÷ 7 + 1
        last_week = first_week + length(days) ÷ 7 - 1
        weeks = first_week:last_week
        checkbounds(Bool, values, weeks) && !any(ismissing, view(values, weeks)) || return unavailable
        peaks = map(filter(in(weeks), peak_indices)) do peak
            return (; midpoint=first_day + 7 * (peak - 1) + 3,
                    height=_outbreak_report_height(heights[peak], input_type))
        end
        return (; year, count=length(peaks), peaks)
    end
end

"""
    seasonal_surveillance_outbreaks(reported_starts, observations, expected_starts, models,
                                    native_year_starts; thresholds...)

Derive years from the reported series using [`outbreak_years`](@ref), then apply
[`seasonal_outbreaks`](@ref) to reported and fitted surveillance on those same
years. Use Japan observations with `NB2` weekly means or US PCR observations
with binomial or beta-binomial positivity models. Supply exposures on the
reported calendar, matched to the expected models by native week start.
Return the shared `years` and the two vectors of annual rows, `reported` and
`expected`, including every qualifying peak date.
"""
function seasonal_surveillance_outbreaks(reported_starts, observations, expected_starts,
                                         models, native_year_starts; thresholds...)
    reported_activity, expected_activity =
        _outbreak_surveillance_activity(reported_starts, observations, expected_starts, models)
    years = outbreak_years(reported_starts, reported_activity, native_year_starts)
    reported = seasonal_outbreaks(reported_starts, reported_activity, years; thresholds...)
    expected = seasonal_outbreaks(expected_starts, expected_activity, years; thresholds...)
    return (; years, reported, expected)
end
