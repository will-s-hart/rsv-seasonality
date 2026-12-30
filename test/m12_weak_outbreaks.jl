include("../scripts/m12_weak_outbreaks.jl")
using .M12WeakOutbreaks: count_both_rules, match_pulses, week_starts

@testset "Trial relative-height filter and pulse matching" begin
    starts = week_starts(:Japan)
    high = findfirst(==(39), starts)
    edge = high + 12
    small = edge + 12
    activity = zeros(Int, length(starts))
    activity[[high, edge, small]] = [100, 10, 9]
    counted = count_both_rules(starts, activity)
    @test counted.provisional.count == 3
    @test counted.filtered.peaks == counted.provisional.peaks[1:2]

    high_date, edge_date, small_date = map(i -> starts[i] + 3, (high, edge, small))
    matches = match_pulses(counted.filtered, (high_date, small_date))
    @test matches.exact_count && matches.primary_found
    @test matches.unmatched_peak && !matches.second_found && !matches.both_found
    matches = match_pulses(counted.filtered, (high_date, edge_date + 14))
    @test matches.both_found && !matches.unmatched_peak
    @test matches.error_days == 14 && matches.relative_height == 1//10
    matches = match_pulses(counted.filtered, (high_date - 15, edge_date))
    @test matches.second_found && !matches.both_found
    @test ismissing(matches.error_days) && ismissing(matches.relative_height)

    later_largest = copy(activity)
    later_largest[[high, small]] = [9, 100]
    @test count_both_rules(starts, later_largest).filtered.peaks ==
          count_both_rules(starts, later_largest).provisional.peaks[2:3]
    @test count_both_rules(starts, zero(activity)).filtered.count == 0
    uncovered = Vector{Union{Missing,Int}}(activity)
    uncovered[1] = missing
    counted = count_both_rules(starts, uncovered)
    @test ismissing(counted.provisional.count) && ismissing(counted.filtered.count)
    @test ismissing(match_pulses(counted.filtered, (high_date, small_date)))
    @test ismissing(count_both_rules(starts[2:end], activity[2:end]).filtered.count)
end
