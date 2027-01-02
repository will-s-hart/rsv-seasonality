# Compress the occupied calendar blocks to indices in the resampling pool.
function _group_week_blocks(week_starts, group, block_weeks)
    occupied = [first(week_starts[i]) for i in group if !isempty(week_starts[i])]
    isempty(occupied) && throw(ArgumentError("each group needs at least one week"))
    origin = minimum(occupied)
    index_by_block = Dict{Int,Int}()
    indices = map(group) do i
        map(week_starts[i]) do start
            elapsed = start - origin
            elapsed % 7 == 0 ||
                throw(ArgumentError("neighbours must use the same native week calendar"))
            calendar_block = elapsed ÷ 7 ÷ block_weeks
            get!(index_by_block, calendar_block, length(index_by_block) + 1)
        end
    end
    return (; indices, blocks=length(index_by_block))
end

"""
    week_block_refits(refit, rng, week_starts, groups; block_weeks, draws)

Call `refit(weights)` once per draw and return its results. Supply the vector of
original weekly starts for each location, in strictly increasing order on a
common integer day index. Use the native seven-day calendar within each group.
The groups partition the location indices. Supply the weeks eligible for the
training likelihood and align the callback's observation rows to those weeks.

Within each group, make consecutive non-overlapping blocks of `block_weeks`
calendar weeks from the earliest start. Keep a shorter final block. Gaps do
not move any date and a block with no supplied weeks is outside the sampling
pool. Sample as many blocks as there are occupied blocks, uniformly with
replacement and independently across groups. Each block has expected weight
one and shares its integer multiplicity across all its dates and locations.

Each `weights[i]` aligns with `week_starts[i]`. The callback applies weights
only to weekly log-likelihood terms. It propagates daily renewal dynamics
and calculates fitted weekly activity in full original time order, including
zero-weight dates, with the original weather, exposure and population.
Priors and penalties are applied once per refit. Return `missing` for a failed
refit. For [`summarize_outbreak_refits`](@ref), return a dictionary of fitted
annual summaries. For [`summarize_paired_outbreak_refits`](@ref), return the
annual summaries for both climate scenarios within the same callback. Errors
thrown by the callback propagate to the caller.
"""
function week_block_refits(refit, rng,
                           week_starts::AbstractVector{<:AbstractVector{<:Integer}},
                           groups::AbstractVector{<:AbstractVector{<:Integer}};
                           block_weeks::Integer, draws::Integer)
    block_weeks > 0 && !(block_weeks isa Bool) ||
        throw(ArgumentError("block_weeks must be a positive integer"))
    draws > 0 && !(draws isa Bool) ||
        throw(ArgumentError("draws must be a positive integer"))
    Base.require_one_based_indexing(week_starts)
    ids = collect(Iterators.flatten(groups))
    !isempty(week_starts) && all(!isempty, groups) && !any(x -> x isa Bool, ids) &&
        sort!(ids) == collect(eachindex(week_starts)) ||
        throw(ArgumentError("groups must partition the locations"))
    for starts in week_starts
        all(gap -> gap > 0 && gap % 7 == 0, diff(starts)) ||
            throw(ArgumentError("week starts must increase on a seven-day calendar"))
    end
    group_blocks = [_group_week_blocks(week_starts, group, block_weeks) for group in groups]
    return map(1:draws) do _
        weights = Vector{Vector{Int}}(undef, length(week_starts))
        for (group, (; indices, blocks)) in zip(groups, group_blocks)
            multiplicities = zeros(Int, blocks)
            for _ in 1:blocks
                multiplicities[rand(rng, 1:blocks)] += 1
            end
            for (location, block_indices) in zip(group, indices)
                weights[location] = multiplicities[block_indices]
            end
        end
        return refit(weights)
    end
end

function _outbreak_refit_interval!(values, level::Rational)
    isempty(values) && return missing
    sort!(values)
    n = length(values)
    tail = (1 - level) / 2
    scaled_tail = widemul(n, numerator(tail))
    divisor = denominator(tail)
    # The upper rank is ceil(n * (1 - tail)) = n - floor(n * tail).
    return (values[max(1, cld(scaled_tail, divisor))], values[n - fld(scaled_tail, divisor)])
end

function _peak_refit_summary(rows, order, level)
    days = Int[]
    present = 0
    for row in rows
        row.count < order && continue
        present += 1
        ismissing(row.peaks) && continue
        length(row.peaks) >= order ||
            throw(ArgumentError("need the first two peak entries when present, using missing for unknown dates"))
        peak = row.peaks[order]
        ismissing(peak) && continue
        day = peak.midpoint
        ismissing(day) && continue
        day isa Integer && !(day isa Bool) ||
            throw(ArgumentError("peak midpoints must be integer day indices or missing"))
        push!(days, day)
    end
    absent = length(rows) - present
    frequency = isempty(rows) ? missing : present / length(rows)
    n = length(days)
    interval = _outbreak_refit_interval!(days, level)
    return (; present, absent, frequency, dates_available=n, dates_missing=present - n, interval)
end

function _peak_height_refit_summary(rows, second_peak, level)
    ratios = Real[]
    for row in rows
        (row.count < 2 || ismissing(row.peaks)) && continue
        ratio = _second_to_first_peak_height(row.peaks[1], row.peaks[2])
        ismissing(ratio) || push!(ratios, ratio)
    end
    n = length(ratios)
    return (; ratios_available=n, ratios_missing=second_peak.present - n,
            interval=_outbreak_refit_interval!(ratios, level))
end

function _successful_annual_refits(refits, annual_keys)
    !isempty(refits) || throw(ArgumentError("need at least one refit"))
    requested = Set(annual_keys)
    !isempty(requested) && length(requested) == length(annual_keys) ||
        throw(ArgumentError("annual keys must be nonempty and unique"))
    successful = collect(skipmissing(refits))
    for fit in successful
        fit isa AbstractDict && all(in(requested), keys(fit)) ||
            throw(ArgumentError("each successful refit must be a dictionary of requested annual keys"))
    end
    return successful
end

function _annual_refit_count(row)
    ismissing(row) && return missing
    hasproperty(row, :count) || throw(ArgumentError("an annual row must have a count"))
    count = row.count
    ismissing(count) || (count isa Integer && !(count isa Bool) && count >= 0) ||
        throw(ArgumentError("an annual count must be a nonnegative integer or missing"))
    return count
end

"""
    summarize_outbreak_refits(refits, annual_keys; level=0.95)

For each requested key (typically `(location, year)`), summarise all bootstrap
draws. A failed refit is `missing`. A successful refit is a dictionary from
annual keys to rows with `count` and chronological `peaks` as returned by the
annual outbreak rule. An omitted key, missing row or missing count means
the annual count is unavailable. When the count is known, supply at least
the first two peak entries that exist, each with its integer day `midpoint`.
A present peak with no date can have a missing entry, midpoint or peaks list.
Include the smoothed `height` of each peak when available. A peak can have a
height and a missing midpoint.
For an annual surveillance summary, supply the expected count and use
`(expected.first_peak, expected.second_peak)` for the peaks.

The count and peak occurrence frequencies use draws with a known annual count.
Peak occurrence refers to the first or second peak in chronological order.
Peak date intervals use only draws with a date for that peak. They are
equal-tailed empirical quantiles (inverse empirical distribution) on the
original day index. Ranks use exact integer division. Floating-point levels
use the simplest rational within half the floating-point spacing.
The `second_to_first.interval` uses the same quantiles
for the second peak height divided by the first, conditional on a defined
ratio. The heights must be finite, with a positive first height and a
nonnegative second height, and the ratio must be finite. There is no interval
if no draw has a defined ratio. An undated peak can contribute to the ratio.
The output records failed refits, unavailable counts among successful refits,
and dates available and missing among present peaks. The `second_to_first`
counts `ratios_available` and `ratios_missing` sum to `second_peak.present`.
Draws with fewer than two peaks are counted in `second_peak.absent`.
"""
function summarize_outbreak_refits(refits::AbstractVector, annual_keys::AbstractVector;
                                   level::Real=0.95)
    0 < level < 1 && !(level isa Bool) ||
        throw(ArgumentError("interval level must be in (0, 1)"))
    exact_level = if level isa Rational
        Rational{BigInt}(level)
    else
        nominal_level = float(level)
        rationalize(BigInt, nominal_level; tol=eps(nominal_level) / 2)
    end
    successful = _successful_annual_refits(refits, annual_keys)
    failed = length(refits) - length(successful)

    return map(annual_keys) do key
        rows = [row for row in (get(fit, key, missing) for fit in successful)
                if !ismissing(_annual_refit_count(row))]
        counts = Dict{Int,Int}()
        available = length(rows)
        for row in rows
            count = row.count
            counts[count] = get(counts, count, 0) + 1
        end
        count_frequencies = Dict(count => (; draws=n, frequency=n / available)
                                 for (count, n) in counts)
        first_peak = _peak_refit_summary(rows, 1, exact_level)
        second_peak = _peak_refit_summary(rows, 2, exact_level)
        return (; key, draws=length(refits), failed, counts_available=available,
                counts_unavailable=length(successful) - available, count_frequencies,
                first_peak, second_peak, level,
                second_to_first=_peak_height_refit_summary(rows, second_peak, exact_level))
    end
end

"""
    summarize_paired_outbreak_refits(refits, annual_keys)

Summarise the change in expected annual outbreak counts after capping the
hot, humid rise in the fitted climate effect. Each [`week_block_refits`](@ref)
callback returns one dictionary keyed by `(location, year)`, or `missing` if
the fit fails. At each key, return `(; fitted, capped)` with annual rows from
the two trajectories simulated from that refit. Use the same weekly calendar,
outbreak rule and observation scale for both rows. Rows from
[`annual_outbreaks`](@ref) or the `expected` rows from
`annual_surveillance_outbreaks` can be used directly.

Use `capped=missing` when the weather cap is unavailable. When both scenarios
are available but the annual count cannot be determined, pass a row with
`count=missing` for that scenario. An omitted key, missing pair or
`fitted=missing` also indicates unavailable counts. The draw totals are
`failed`, `cap_unavailable`, `counts_unavailable` and `pairs_available`.
When a pair records an unavailable cap, it is counted in `cap_unavailable`
even if the fitted annual count is missing. A known count of zero is usable.

`transition_frequencies` gives the number and proportion of usable pairs for
each observed `(fitted_count, capped_count)`. `two_to_one` reports the same
quantities for exactly `(2, 1)` even if no usable pair shows that transition.
Its `frequency` is `missing` if no pair is usable. Its `all_draws_bounds` span
the share of all draws if none or all of those with an unresolved transition
were assigned to `(2, 1)`. A draw with a known fitted count other than two or
a known capped count other than one cannot contribute to the upper bound.
Assigning unresolved draws in this calculation is hypothetical, including
when the weather cap is unavailable. These are descriptive summaries of the
resampling refits.
"""
function summarize_paired_outbreak_refits(refits::AbstractVector, annual_keys::AbstractVector)
    successful = _successful_annual_refits(refits, annual_keys)
    draws = length(refits)
    failed = draws - length(successful)

    return map(annual_keys) do key
        transitions = Dict{Tuple{Integer,Integer},Int}()
        pairs_available = cap_unavailable = 0
        unresolved = failed
        for fit in successful
            pair = get(fit, key, missing)
            if ismissing(pair)
                unresolved += 1
                continue
            end
            hasproperty(pair, :fitted) && hasproperty(pair, :capped) ||
                throw(ArgumentError("each annual pair must have fitted and capped rows"))
            fitted_count = _annual_refit_count(pair.fitted)
            capped_count = _annual_refit_count(pair.capped)
            cap_unavailable += ismissing(pair.capped)
            if ismissing(fitted_count) || ismissing(capped_count)
                unresolved += (ismissing(fitted_count) || fitted_count == 2) &&
                              (ismissing(capped_count) || capped_count == 1)
                continue
            end
            transition = (fitted_count, capped_count)
            transitions[transition] = get(transitions, transition, 0) + 1
            pairs_available += 1
        end
        counts_unavailable = length(successful) - pairs_available - cap_unavailable
        transition_frequencies = Dict(transition => (; draws=n, frequency=n / pairs_available)
                                      for (transition, n) in transitions)
        n = get(transitions, (2, 1), 0)
        frequency = pairs_available == 0 ? missing : n / pairs_available
        all_draws_bounds = (n / draws, (n + unresolved) / draws)
        two_to_one = (; draws=n, frequency, all_draws_bounds)
        return (; key, draws, failed, cap_unavailable, counts_unavailable, pairs_available,
                transition_frequencies, two_to_one)
    end
end
