using Dates
using RSVSeasonality
using Test

@testset "Annual outbreak counts and peak dates" begin
    origin = Date(2018, 1, 1)
    day(date) = Dates.value(date - origin)
    year_days(y) = y => (day(Date(y, 1, 1)):day(Date(y, 12, 31)))
    years = year_days.(2019:2020)
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=1//4)

    for first_start in (Date(2018, 9, 2), Date(2018, 9, 3))
        starts = day.(first_start:Week(1):Date(2021, 5, 1))
        midpoints = starts .+ 3
        winter_2019 = findfirst(>=(day(Date(2019, 2, 1))), midpoints)
        summer_2019 = winter_2019 + 24
        # The weekly interval begins in December and its midpoint is in January.
        winter_2020 = findfirst(>=(day(Date(2020, 1, 1))), midpoints)
        summer_2020 = winter_2020 + 24
        @test origin + Day(starts[winter_2020]) < Date(2020, 1, 1)
        @test year(origin + Day(midpoints[winter_2020])) == 2020

        wave(peak, height) = [max(0, height - 3abs(i - peak)) for i in eachindex(starts)]
        one_and_two = 2 .+ wave(winter_2019, 18) .+ wave(winter_2020, 15) .+ wave(summer_2020, 12)
        result = annual_outbreaks(starts, one_and_two, years; rule...)
        @test getproperty.(result, :year) == [2019, 2020]
        @test getproperty.(result, :count) == [1, 2]
        @test getproperty.(result[1].peaks, :midpoint) == midpoints[[winter_2019]]
        @test getproperty.(result[2].peaks, :midpoint) == midpoints[[winter_2020, summer_2020]]
        @test getproperty.(result[2].peaks, :height) == [15, 12]

        # A four-week crest has an even plateau after smoothing.
        plateau = fill(big"0.0", length(starts))
        plateau[summer_2019:(summer_2019 + 3)] .= 12
        only_peak = only(only(annual_outbreaks(starts, plateau, years[1:1]; rule...)).peaks)
        @test only_peak.midpoint == midpoints[summer_2019 + 1]
        @test only_peak.height == 12 && only_peak.height isa BigFloat

        # Relative comparisons give the same count on a different activity scale.
        proportion = one_and_two .// 100
        relative = annual_outbreaks(starts, proportion, years; rule...)
        @test getproperty.(relative, :count) == [1, 2]

        flat_years = annual_outbreaks(starts, zeros(Int, length(starts)), years; rule...)
        @test getproperty.(flat_years, :count) == [0, 0]
        @test all(isempty, getproperty.(flat_years, :peaks))

        # Missing or omitted midyear observations invalidate only affected years.
        with_gap = convert(Vector{Union{Int,Missing}}, one_and_two)
        with_gap[summer_2019] = missing
        result = annual_outbreaks(starts, with_gap, years; rule...)
        @test ismissing(result[1].count) && ismissing(result[1].peaks)
        @test result[2].count == 2
        keep = setdiff(eachindex(starts), [summer_2019])
        @test isequal(annual_outbreaks(starts[keep], one_and_two[keep], years; rule...), result)

        between_2019_and_2020 = copy(with_gap)
        between_2019_and_2020[summer_2019] = one_and_two[summer_2019]
        between_2019_and_2020[winter_2020] = missing
        @test all(ismissing, getproperty.(
            annual_outbreaks(starts, between_2019_and_2020, years; rule...), :count))

        # One fewer week than the required margin on each side is unavailable.
        padding = 16
        first_2020 = winter_2020
        last_2020 = findlast(<=(day(Date(2020, 12, 31))), midpoints)
        for extra_left in (0, 1), extra_right in (0, 1)
            keep = (first_2020 - padding + extra_left):(last_2020 + padding - extra_right)
            row = only(annual_outbreaks(starts[keep], one_and_two[keep], years[2:2]; rule...))
            @test isequal(row.count, extra_left == extra_right == 0 ? 2 : missing)
        end
    end

    starts = day.(Date(2018, 9, 2):Week(1):Date(2021, 5, 1))
    midpoints = starts .+ 3
    winter = findfirst(>=(day(Date(2020, 1, 1))), midpoints)
    unsmoothed = merge(rule, (; smooth_weeks=1))
    series = zeros(Int, length(starts))
    # A December and January peak compete on the same calendar. An equal
    # January peak loses to the earlier one when fewer than eight weeks apart.
    series[winter - 3] = 16
    series[winter + 4] = 16
    result = annual_outbreaks(starts, series, years; unsmoothed...)
    @test getproperty.(result, :count) == [1, 0]
    @test only(result[1].peaks).midpoint == midpoints[winter - 3]
    series[winter + 4] = 17
    @test getproperty.(annual_outbreaks(starts, series, years; unsmoothed...), :count) == [0, 1]

    # Eight weeks apart satisfies minimum separation, but the drop from both
    # peaks still has to meet the threshold.
    series[winter - 3:winter + 5] .= 13
    series[winter - 3] = series[winter + 5] = 16
    @test getproperty.(annual_outbreaks(starts, series, years; unsmoothed...), :count) == [0, 0]
    series[winter] = 12
    @test getproperty.(annual_outbreaks(starts, series, years; unsmoothed...), :count) == [1, 1]

    # A drop from 4 to 3 meets the threshold at either count scale.
    boundary = fill(3, length(starts))
    boundary[winter:winter + 2] .= [4, 3, 5]
    for counts in (boundary, 10 .* boundary, Float64.(boundary), boundary .// 10)
        row = only(annual_outbreaks(starts, counts, years[2:2]; rule...))
        @test row.count == 1
        @test row.peaks[1].midpoint == midpoints[winter + 1]
    end

    # The drop from a mean of 4/3 to 1 also meets the threshold exactly.
    for counts in (ones(Int, length(starts)), ones(length(starts)))
        counts[winter] = 2
        row = only(annual_outbreaks(starts, counts, years[2:2]; rule...))
        @test row.count == 1
        @test row.peaks[1].midpoint == midpoints[winter]
    end

    # Doubling weekly PCR positivity from 5% to 10% gives a smoothed
    # peak whose drop meets the 25% threshold.
    for rate in (1//20, 0.05f0, 0.05)
        positivity = fill(rate, length(starts))
        positivity[winter] = 2rate
        row = only(annual_outbreaks(starts, positivity, years[2:2]; rule...))
        @test row.count == 1
        @test getproperty.(row.peaks, :midpoint) == midpoints[[winter]]
        expected_type = rate isa Rational ? Rational{BigInt} : typeof(rate)
        @test all(peak -> peak.height isa expected_type, row.peaks)
    end

    positivity = fill(0.05, length(starts))
    positivity[winter] = prevfloat(0.10)
    @test only(annual_outbreaks(starts, positivity, years[2:2]; rule...)).count == 0

    # A BigFloat peak at the exact threshold counts, including when its
    # stored precision exceeds the working precision used by the counter.
    stored_precision = precision(BigFloat) + 64
    arbitrary_precision = fill(BigFloat(5; precision=stored_precision), length(starts))
    arbitrary_precision[winter] = BigFloat(10; precision=stored_precision)
    row = only(annual_outbreaks(starts, arbitrary_precision, years[2:2]; rule...))
    @test row.count == 1
    @test getproperty.(row.peaks, :midpoint) == midpoints[[winter]]

    # An extreme later window still leaves the first peak at the threshold.
    arbitrary_precision[winter + 30:winter + 32] .= floatmax(BigFloat)
    row = only(annual_outbreaks(starts, arbitrary_precision, years[2:2]; rule...))
    @test row.count == 2
    @test getproperty.(row.peaks, :midpoint) == midpoints[[winter, winter + 31]]
    @test last(row.peaks).height == floatmax(BigFloat)

    arbitrary_precision[winter] = prevfloat(arbitrary_precision[winter])
    row = only(annual_outbreaks(starts, arbitrary_precision, years[2:2]; rule...))
    @test row.count == 1
    @test getproperty.(row.peaks, :midpoint) == midpoints[[winter + 31]]

    # All three central windows contain the same values, so the peak is the
    # middle week for both counts and rates.
    crest = fill(2, length(starts))
    crest[winter:winter + 4] .= [3, 2, 7, 3, 2]
    for (activity, height) in ((crest, 4), (crest ./ 36, 4 / 36))
        row = only(annual_outbreaks(starts, activity, years[2:2]; rule...))
        @test row.count == 1
        @test getproperty.(row.peaks, :midpoint) == midpoints[[winter + 2]]
        @test getproperty.(row.peaks, :height) ≈ [height]
    end

    large_counts = zeros(Int, length(starts))
    large_counts[winter:winter + 2] .= typemax(Int)
    peak = only(only(annual_outbreaks(starts, large_counts, years[2:2]; rule...)).peaks)
    @test peak.height == typemax(Int)

    large = zeros(length(starts))
    large[winter:winter + 2] .= floatmax(Float64)
    peak = only(only(annual_outbreaks(starts, large, years[2:2]; rule...)).peaks)
    @test peak.height == floatmax(Float64)

    separated_waves = ones(length(starts))
    separated_waves[winter] = 2
    early_peak = only(only(annual_outbreaks(starts, separated_waves, years[2:2]; rule...)).peaks)
    # Overflow in a later window must leave the exact-boundary peak intact.
    separated_waves[winter + 30:winter + 32] .= floatmax(Float64)
    row = only(annual_outbreaks(starts, separated_waves, years[2:2]; rule...))
    @test row.count == 2
    @test getproperty.(row.peaks, :midpoint) == midpoints[[winter, winter + 31]]
    @test first(row.peaks) == early_peak
    @test last(row.peaks).height == floatmax(Float64)

    # A smaller shoulder joins a higher peak if the intervening trough is shallow.
    series[winter + 5] = 32
    series[winter] = 13
    @test getproperty.(annual_outbreaks(starts, series, years; unsmoothed...), :count) == [0, 1]

    @test ismissing(only(annual_outbreaks(Int[], Int[], years[1:1]; rule...)).count)
    @test_throws ArgumentError annual_outbreaks(reverse(starts), series, years; rule...)
    off_calendar = copy(starts)
    off_calendar[2] += 1
    @test_throws ArgumentError annual_outbreaks(off_calendar, series, years; rule...)
    @test_throws ArgumentError annual_outbreaks(starts, series[2:end], years; rule...)
    @test_throws ArgumentError annual_outbreaks(starts, series, reverse(years); rule...)
    @test_throws ArgumentError annual_outbreaks(starts, series, years; merge(rule, (; smooth_weeks=4))...)
    @test_throws ArgumentError annual_outbreaks(starts, series, years; merge(rule, (; trough_weeks=0))...)
    @test_throws ArgumentError annual_outbreaks(starts, series, years; merge(rule, (; min_separation_weeks=0))...)
    @test_throws ArgumentError annual_outbreaks(starts, series, years; merge(rule, (; min_trough_drop=NaN))...)
    for invalid_value in (-1, Inf, NaN, true)
        invalid = Real[series...]
        invalid[1] = invalid_value
        @test_throws ArgumentError annual_outbreaks(starts, invalid, years; rule...)
    end
end
