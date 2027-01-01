using Dates, Test
using RSVSeasonality: GeographicWeek, outbreak_years, seasonal_outbreaks, second_outbreak_surveillance

include("../scripts/m13_figure_three_supplement.jl")
using .FigureThreeSupplement: supplement_tables, write_figure_three_supplement

annual(peaks...) = (; count=length(peaks), peaks)
peak(midpoint, height) = (; midpoint, height)
unknown_count = (; count=missing, peaks=missing)

@testset "Paired supplement retains all prescribed draws" begin
    first_key, second_key = ("JP,synthetic", 2013), ("US-synthetic", 2014)
    day_one = Date(2013, 1, 7)
    seasons = Dict(first_key => (; days=101:464, day_one), second_key => (; days=missing, day_one))
    fitted1 = annual(peak(120, 20), peak(230, 10))
    fitted2 = annual(peak(130, 20), peak(missing, 8))
    fitted3 = annual(peak(150, 4))
    fitted7 = annual(peak(170, 0), peak(270, 4))
    singleton = annual(peak(160, 4))
    empty = annual()
    refits = [
        Dict(first_key => (; fitted=fitted1, no_climate=empty, monotonic=singleton,
                       capped=singleton, fixed_susceptibility=fitted1)),
        Dict(first_key => (; fitted=fitted2, no_climate=singleton, monotonic=missing,
                       capped=missing, fixed_susceptibility=fitted1)),
        Dict(first_key => (; fitted=fitted3, no_climate=unknown_count, monotonic=fitted1,
                       capped=singleton, fixed_susceptibility=missing)),
        missing,
        Dict(),
        Dict(first_key => (; fitted=unknown_count, no_climate=singleton, monotonic=unknown_count,
                       capped=fitted1, fixed_susceptibility=empty)),
        Dict(first_key => (; fitted=fitted7, no_climate=singleton, monotonic=missing,
                       capped=empty, fixed_susceptibility=singleton)),
    ]
    monotonic_fit_failed = [false, true, false, true, false, false, false]
    tables = supplement_tables(refits, seasons; planned_draws=7, monotonic_fit_failed)

    transition(scenario, a, b; key=first_key) = only(row for row in tables.transitions
        if (row.location_id, row.year) == key && row.scenario === scenario &&
        (row.fitted_count, row.scenario_count) == (a, b))
    interval(scenario, metric; key=first_key) = only(row for row in tables.intervals
        if (row.location_id, row.year) == key && row.scenario === scenario && row.metric === metric)
    no_climate = transition(:no_climate, 2, 1)
    @test (no_climate.transition_draws, no_climate.frequency_among_pairs) == (2, 2 / 3)
    @test (no_climate.draws, no_climate.documented_share_all_draws) == (7, 2 / 7)
    @test (no_climate.two_to_one_lower_all_draws, no_climate.two_to_one_upper_all_draws) == (2 / 7, 5 / 7)
    @test transition(:no_climate, 2, 0).transition_draws == 1
    cap = transition(:capped, 2, 1)
    @test (cap.fitted_fit_failed, cap.scenario_unavailable, cap.counts_unavailable, cap.pairs_available) == (1, 1, 2, 3)
    @test cap.two_to_one_upper_all_draws == 4 / 7
    monotonic = transition(:monotonic, 2, 1)
    @test (monotonic.fitted_fit_failed, monotonic.monotonic_fit_failed,
           monotonic.scenario_unavailable, monotonic.counts_unavailable, monotonic.pairs_available) == (1, 1, 1, 2, 2)
    @test transition(:fixed_susceptibility, 2, 2).transition_draws == 2
    @test transition(:fixed_susceptibility, 2, 1).transition_draws == 1

    early = interval(:fitted, :first_peak_date)
    @test (early.lower, early.upper) == (day_one + Day(119), day_one + Day(169))
    @test (early.season_start, early.season_end) == (day_one + Day(100), day_one + Day(463))
    late = interval(:fitted, :second_peak_date)
    @test (late.counts_available, late.counts_unavailable, late.fitted_fit_failed) == (4, 2, 1)
    @test (late.peaks_absent, late.defined, late.undefined) == (1, 2, 1)
    @test (late.lower, late.upper) == (day_one + Day(229), day_one + Day(269))
    relative = interval(:fitted, :second_to_first_height)
    @test (relative.peaks_absent, relative.defined, relative.undefined) == (1, 2, 1)
    @test relative.lower ≈ 0.4
    @test relative.upper == 0.5
    @test interval(:monotonic, :first_peak_date).monotonic_fit_failed == 1
    unknown = interval(:no_climate, :first_peak_date; key=second_key)
    @test ismissing(unknown.season_start) && ismissing(unknown.lower)
    @test (unknown.counts_unavailable, unknown.counts_available, unknown.peaks_absent) == (6, 0, 0)
    @test ismissing(transition(:no_climate, 2, 1; key=second_key).frequency_among_pairs)

    for row in tables.intervals
        @test row.draws == row.fitted_fit_failed + row.monotonic_fit_failed +
              row.scenario_unavailable + row.counts_unavailable + row.counts_available
        @test row.counts_available == row.peaks_absent + row.defined + row.undefined
    end
    for row in tables.transitions
        @test row.draws == row.fitted_fit_failed + row.monotonic_fit_failed +
              row.scenario_unavailable + row.counts_unavailable + row.pairs_available
    end
    @test_throws ArgumentError supplement_tables(refits[1:6], seasons; planned_draws=7,
                                                monotonic_fit_failed)
    @test_throws ArgumentError supplement_tables(refits, seasons; planned_draws=7,
                                                monotonic_fit_failed=trues(7))
    mktempdir() do tmp
        output = joinpath(tmp, "supplement")
        export_tables = write_figure_three_supplement(output, refits, seasons;
                                                      planned_draws=7, monotonic_fit_failed)
        @test isequal(export_tables, tables)
        for (name, rows) in (("count_transitions.csv", tables.transitions),
                            ("peak_intervals.csv", tables.intervals))
            lines = readlines(joinpath(output, name))
            @test first(lines) == join(keys(first(rows)), ',')
            @test length(lines) == length(rows) + 1
            @test startswith(lines[2], "\"JP,synthetic\",2013,")
        end
        @test_throws Base.IOError write_figure_three_supplement(output, refits, seasons;
                                                               planned_draws=7, monotonic_fit_failed)
    end
end

@testset "Daily trajectories use the reporting season for every change" begin
    day_one = Date(2012, 12, 31)
    day_date(t) = day_one + Day(t - 1)
    starts = collect(1:7:728)
    weeks = [GeographicWeek(day_date(t), day_date(t + 6), t:(t + 6), 10) for t in starts]
    reported = fill(2, length(weeks))
    reported[8:10] .= reported[60:62] .= 0
    years = [first(outbreak_years(starts, reported, [2013 => 1, 2014 => 365, 2015 => 729]))]
    @test years == [2013 => (57:420)]
    daily_reports = zeros(728)
    daily_reports[starts[13:15]] .= (3, 9, 3)
    daily_reports[starts[35:37]] .= (1.5, 4.5, 1.5)
    fitted = (; daily_reports)
    altered = (; daily_reports=copy(daily_reports))
    altered.daily_reports[starts[35:37]] .= 0
    scenarios = (; fitted, no_climate=(; daily_reports=zeros(728)), monotonic=altered,
                  capped=altered, fixed_susceptibility=fitted)
    annual_row = only(second_outbreak_surveillance(scenarios, weeks, years;
                                                   country_code="JP", counter=seasonal_outbreaks))
    key = ("JP-synthetic", annual_row.year)
    seasons = Dict(key => (; days=last(only(years)), day_one))
    tables = supplement_tables([Dict(key => annual_row)], seasons; planned_draws=1,
                               monotonic_fit_failed=[false])
    @test only(row for row in tables.transitions if row.scenario === :capped).frequency_among_pairs == 1
    peak_row(metric) = only(row for row in tables.intervals if row.scenario === :fitted && row.metric === metric)
    @test peak_row(:first_peak_date).lower == day_date(starts[14] + 3)
    @test peak_row(:second_peak_date).upper == day_date(starts[36] + 3)
    @test peak_row(:second_to_first_height).lower == 0.5
end
