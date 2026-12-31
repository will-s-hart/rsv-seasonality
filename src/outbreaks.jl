# The caller converts native week dates and calendar-year bounds to the same
# day index, as for the daily demography inputs.

const PROVISIONAL_OUTBREAK_RULE = (smooth_weeks=3, trough_weeks=8, min_separation_weeks=8,
                                   min_trough_drop=1//4)

_outbreak_sum_value(value::Union{Integer,Rational}) = big(value)
_outbreak_sum_value(value::Real) = value

# Keep both the supplied binary value and the arithmetic on it exact.
_outbreak_comparison_value(value::Base.IEEEFloat) = Rational{BigInt}(value)

function _outbreak_comparison_value(value::BigFloat)
    # Use the stored bits without rounding to the current working precision.
    significand, power, sign = Base.decompose(value)
    iszero(significand) && return significand // 1
    trailing = trailing_zeros(significand)
    power += trailing
    # Use local floating-point arithmetic if the exponent would require a
    # much larger integer than the precision of the input.
    abs(power) <= max(16_384, precision(value)) || return value
    numerator = (significand >> trailing) * sign
    return power >= 0 ? (numerator << power) // 1 : numerator // (big(1) << -power)
end

_outbreak_comparison_value(value::Real) = _outbreak_sum_value(value)

_outbreak_mean(total::Integer, weeks) = total // weeks
_outbreak_mean(total::Real, weeks) = total / weeks

_outbreak_window_height(window::AbstractVector{<:Union{Integer,Rational}}) =
    _outbreak_mean(sum(window), length(window))

function _outbreak_window_height(window)
    # Other real types keep their own arithmetic. Sum in a consistent order
    # so that permutations of a window give the same height.
    ordered = sort(window)
    total = sum(ordered)
    isfinite(total) && return _outbreak_mean(total, length(ordered))
    # Scale only this window when its sum overflows.
    largest = last(ordered)
    return largest * (sum(value / largest for value in ordered) / length(ordered))
end

_outbreak_report_height(height, ::Type{T}) where {T<:Union{Base.IEEEFloat,BigFloat}} = T(height)
_outbreak_report_height(height, ::Type) = height

function _outbreak_candidates(heights, trough_weeks, min_trough_drop)
    candidates = Int[]
    left = firstindex(heights)
    while left <= lastindex(heights)
        right = left
        while right < lastindex(heights) && heights[right + 1] == heights[left]
            right += 1
        end
        # An even plateau uses the earlier of its two middle weeks.
        peak = (left + right) ÷ 2
        height = heights[peak]
        if left > firstindex(heights) && right < lastindex(heights) &&
           heights[left - 1] < height && heights[right + 1] < height &&
           trough_weeks < peak <= length(heights) - trough_weeks
            before = minimum(view(heights, (peak - trough_weeks):(peak - 1)))
            after = minimum(view(heights, (peak + 1):(peak + trough_weeks)))
            if height - max(before, after) >= min_trough_drop * height
                push!(candidates, peak)
            end
        end
        left = right + 1
    end
    return candidates
end

function _year_outbreaks(year, days, week_starts, activity;
                         smooth_weeks, trough_weeks, min_separation_weeks, min_trough_drop)
    unavailable = (; year, count=missing, peaks=missing)
    isempty(week_starts) && return unavailable

    anchor = first(week_starts) + 3
    first_midpoint = first(days) + mod(anchor - first(days), 7)
    last_midpoint = last(days) - mod(last(days) - anchor, 7)
    half_window = smooth_weeks ÷ 2
    padding = half_window + trough_weeks + min_separation_weeks - 1
    first_start = first_midpoint - 3 - 7 * padding
    last_start = last_midpoint - 3 + 7 * padding
    first_week = searchsortedfirst(week_starts, first_start)
    last_week = searchsortedlast(week_starts, last_start)
    needed_weeks = (last_start - first_start) ÷ 7 + 1
    last_week - first_week + 1 == needed_weeks || return unavailable
    values = view(activity, first_week:last_week)
    any(ismissing, values) && return unavailable

    comparison_values = map(_outbreak_comparison_value, values)
    window(values, i) = view(values, i:(i + smooth_weeks - 1))
    heights = [_outbreak_window_height(window(comparison_values, i))
               for i in 1:(length(values) - smooth_weeks + 1)]
    first_centre = first_start + 3 + 7 * half_window
    midpoint(index) = first_centre + 7 * (index - 1)
    drop = _outbreak_comparison_value(min_trough_drop)
    candidates = _outbreak_candidates(heights, trough_weeks, drop)
    retained = filter(candidates) do peak
        midpoint(peak) in days || return false
        return !any(candidates) do other
            abs(other - peak) < min_separation_weeks &&
                (heights[other] > heights[peak] ||
                 (heights[other] == heights[peak] && other < peak))
        end
    end
    peaks = map(retained) do peak
        input_type = mapreduce(value -> typeof(_outbreak_sum_value(value)), promote_type,
                               window(values, peak))
        return (; midpoint=midpoint(peak), height=_outbreak_report_height(heights[peak], input_type))
    end
    return (; year, count=length(peaks), peaks)
end

function _validate_outbreak_activity(week_starts, activity)
    Base.require_one_based_indexing(week_starts, activity)
    length(week_starts) == length(activity) ||
        throw(ArgumentError("need one activity value per week start"))
    all(gap -> gap > 0 && gap % 7 == 0, diff(week_starts)) ||
        throw(ArgumentError("week starts must increase on a single seven-day calendar"))
    all(value -> !(value isa Bool) && isfinite(value) && value >= 0, skipmissing(activity)) ||
        throw(ArgumentError("weekly activity must be finite and nonnegative or missing"))
    return nothing
end

"""
    annual_outbreaks(week_starts, activity, years;
                     smooth_weeks, trough_weeks, min_separation_weeks, min_trough_drop)

Count outbreaks and locate their peaks in one weekly series. Supply increasing
native seven-day week starts on a common integer day index, and a vector of
`year => (first_day:last_day)` pairs in chronological order. The ranges give
January 1 through December 31 on that index. Weekly activity is a finite
nonnegative rate or count, or `missing` for an unusable week. Omitted weeks must
be on the same seven-day calendar.

Smooth by a centred mean over an odd number of weeks. A local maximum
represents a candidate peak if the smoothed activity falls by at least
`min_trough_drop` times its height on each side within `trough_weeks`.
Use the middle of a flat maximum, rounding towards the earlier week. A
candidate is dropped if a higher candidate is closer than
`min_separation_weeks`, or if an equally high candidate is that close and
earlier. Comparisons can cross the year boundary.

Return one row per requested year. Each row has a `count` and chronological
`peaks` with the native week `midpoint` and smoothed `height` of each peak.
For integer or rational activity, the smoothed height is an exact rational.
Standard binary floating-point and `BigFloat` inputs are compared using their
exact stored values. At extreme `BigFloat` exponents, affected windows use
floating-point arithmetic to bound the size of the rational representation.
Peak heights are rounded to the floating-point output type for return. Rates
rounded before they are supplied carry that rounding into the comparison.
The midpoint assigns the peak to its year. A year requires every native week
whose midpoint falls in that year, plus `smooth_weeks ÷ 2 + trough_weeks +
min_separation_weeks - 1` weeks on each side. Missing or omitted weeks anywhere
in that span give `missing` for both count and peaks. A complete year with no
qualifying peaks has count zero.
"""
function annual_outbreaks(week_starts::AbstractVector{<:Integer},
                          activity::AbstractVector{<:Union{Real,Missing}},
                          years::AbstractVector{<:Pair};
                          smooth_weeks::Integer, trough_weeks::Integer,
                          min_separation_weeks::Integer, min_trough_drop::Real)
    _validate_outbreak_activity(week_starts, activity)
    smooth_weeks > 0 && isodd(smooth_weeks) && !(smooth_weeks isa Bool) ||
        throw(ArgumentError("smooth_weeks must be a positive odd integer"))
    trough_weeks > 0 && !(trough_weeks isa Bool) ||
        throw(ArgumentError("trough_weeks must be a positive integer"))
    min_separation_weeks > 0 && !(min_separation_weeks isa Bool) ||
        throw(ArgumentError("min_separation_weeks must be a positive integer"))
    0 < min_trough_drop <= 1 && !(min_trough_drop isa Bool) ||
        throw(ArgumentError("min_trough_drop must be in (0, 1]"))

    for (year, days) in years
        year isa Integer && days isa AbstractUnitRange{<:Integer} &&
            length(days) in (365, 366) ||
            throw(ArgumentError("each year must have a 365- or 366-day range"))
    end
    for ((previous_year, previous_days), (year, days)) in zip(years, Iterators.drop(years, 1))
        previous_year < year && last(previous_days) < first(days) ||
            throw(ArgumentError("years must be chronological with disjoint day ranges"))
    end
    return [_year_outbreaks(year, days, week_starts, activity;
                           smooth_weeks, trough_weeks, min_separation_weeks, min_trough_drop)
            for (year, days) in years]
end

_outbreak_observed_activity(obs::JapanObservation) = obs.cases / obs.sites.network_sites

function _outbreak_observed_activity(obs::USObservation)
    obs.method == PCR || throw(ArgumentError("US outbreak summaries require PCR observations"))
    return observed_positivity(obs)
end

_outbreak_expected_activity(obs::JapanObservation, model::NB2) = model.mu / obs.sites.network_sites

function _outbreak_expected_activity(obs::USObservation,
                                     model::Union{BinomialPositivity,BetaBinomialPositivity})
    return lab_coverage(obs) == TestedWeek ? model.p : missing
end

function _second_to_first_peak_height(first_peak, second_peak)
    hasproperty(first_peak, :height) && hasproperty(second_peak, :height) || return missing
    first_height, second_height = first_peak.height, second_peak.height
    all(h -> h isa Real && !(h isa Bool) && isfinite(h), (first_height, second_height)) ||
        return missing
    first_height > 0 && second_height >= 0 || return missing
    ratio = if first_height isa Union{Integer,Rational} && second_height isa Union{Integer,Rational}
        big(second_height) // big(first_height)
    else
        second_height / first_height
    end
    return isfinite(ratio) ? ratio : missing
end

function _outbreak_timing_summary(row)
    ismissing(row.count) &&
        return (; count=missing, first_peak=missing, second_peak=missing, second_to_first=missing)
    first_peak = row.count >= 1 ? row.peaks[1] : nothing
    second_peak = row.count >= 2 ? row.peaks[2] : nothing
    second_to_first = _second_to_first_peak_height(first_peak, second_peak)
    return (; row.count, first_peak, second_peak, second_to_first)
end

function _outbreak_surveillance_activity(observed_starts, observations, expected_starts, models)
    Base.require_one_based_indexing(observed_starts, observations, expected_starts, models)
    length(observed_starts) == length(observations) ||
        throw(ArgumentError("need one observation per observed week start"))
    length(expected_starts) == length(models) ||
        throw(ArgumentError("need one model per expected week start"))
    if !isempty(observed_starts) && !isempty(expected_starts)
        mod(first(observed_starts), 7) == mod(first(expected_starts), 7) ||
            throw(ArgumentError("observed and expected starts must use the same native week calendar"))
    end

    observed_activity = map(obs -> ismissing(obs) ? missing : _outbreak_observed_activity(obs),
                            observations)
    observation_by_start = Dict(zip(observed_starts, observations))
    expected_activity = map(expected_starts, models) do start, model
        obs = get(observation_by_start, start, nothing)
        return isnothing(obs) || ismissing(obs) || ismissing(model) ? missing :
               _outbreak_expected_activity(obs, model)
    end
    return observed_activity, expected_activity
end

function _annual_surveillance_outbreaks(observed_starts, observations,
                                        expected_starts, models, years; rule...)
    observed_activity, expected_activity =
        _outbreak_surveillance_activity(observed_starts, observations, expected_starts, models)
    observed = annual_outbreaks(observed_starts, observed_activity, years; rule...)
    expected = annual_outbreaks(expected_starts, expected_activity, years; rule...)
    return map(observed, expected) do observed_row, expected_row
        comparable = !ismissing(observed_row.count) && !ismissing(expected_row.count)
        (; observed_row.year, observed=_outbreak_timing_summary(observed_row),
           expected=_outbreak_timing_summary(expected_row), comparable)
    end
end

"""
    RSVSeasonality.annual_surveillance_outbreaks(observed_starts, observations,
                                                expected_starts, models, years; rule...)

Summarise annual outbreaks in reported and expected surveillance for one location.
Use increasing starts for native Monday–Sunday weeks in Japan or Sunday–Saturday
weeks in the US, on the same integer day index as the January–December bounds in
`years`. Supply the settings and year ranges used by [`annual_outbreaks`](@ref).
The observed and expected start vectors may cover different weeks. The exposure
for each model is taken from the observation with the same week start.

For Japan, divide the weekly reported case count and the `NB2` mean by the
recorded sentinel network size. A missing case count with known sites affects
the observed series alone. For the US, use reported PCR positives divided by
reported tests and the probability from a `BetaBinomialPositivity` or
`BinomialPositivity` model. Both rates require a positive test count. Missing
exposure or a missing model makes the corresponding rate unavailable, and a
reported zero with positive exposure remains zero.

Return one row per requested year with `observed` and `expected` summaries. Each
has a total `count`, the chronological `first_peak` and `second_peak` with
`midpoint` on the supplied day index and smoothed `height`, and a
`second_to_first` height ratio. A year lacking coverage has `missing` for
its count and peaks. A peak known to be absent in a complete year is
`nothing`, and the ratio is `missing` if it cannot be calculated as a finite
value from two measured peaks with a positive first height. Compare the series
only where `comparable` is true. Both series must cover the same full year
and its required weeks before and after it.
"""
function annual_surveillance_outbreaks(observed_starts::AbstractVector{<:Integer},
                                        observations::AbstractVector{JapanObservation},
                                        expected_starts::AbstractVector{<:Integer},
                                        models::AbstractVector{<:Union{Missing,NB2}},
                                        years::AbstractVector{<:Pair}; rule...)
    return _annual_surveillance_outbreaks(observed_starts, observations,
                                          expected_starts, models, years; rule...)
end

function annual_surveillance_outbreaks(observed_starts::AbstractVector{<:Integer},
                                        observations::AbstractVector{USObservation},
                                        expected_starts::AbstractVector{<:Integer},
                                        models::AbstractVector{<:Union{Missing,BinomialPositivity,
                                                                        BetaBinomialPositivity}},
                                        years::AbstractVector{<:Pair}; rule...)
    return _annual_surveillance_outbreaks(observed_starts, observations,
                                          expected_starts, models, years; rule...)
end

include("second_outbreak.jl")
