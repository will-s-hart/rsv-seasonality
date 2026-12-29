# The caller converts native week dates and calendar-year bounds to the same
# day index, as for the daily demography inputs.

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
    Base.require_one_based_indexing(week_starts, activity)
    length(week_starts) == length(activity) ||
        throw(ArgumentError("need one activity value per week start"))
    all(gap -> gap > 0 && gap % 7 == 0, diff(week_starts)) ||
        throw(ArgumentError("week starts must increase on a single seven-day calendar"))
    all(value -> !(value isa Bool) && isfinite(value) && value >= 0, skipmissing(activity)) ||
        throw(ArgumentError("weekly activity must be finite and nonnegative or missing"))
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
