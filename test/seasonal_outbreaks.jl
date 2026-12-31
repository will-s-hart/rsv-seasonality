import Dates
using Dates: Date, Day, dayofweek
using RSVSeasonality
using Test

@testset "Seasonal years follow the native surveillance calendar" begin
    origin = Date(2013, 1, 1)
    for first_weekday in (1, 7) # Monday in Japan, Sunday in the US
        first_native_day(year) = Date(year, 1, 4) -
            Day(mod(dayofweek(Date(year, 1, 4)) - first_weekday, 7))
        native_years = [year => Dates.value(first_native_day(year) - origin) for year in 2013:2017]
        starts = last(first(native_years)):7:(Dates.value(first_native_day(2018) - origin) - 7)
        reports = fill(10, length(starts))
        expected = fill(10, length(starts))
        for (_, start) in native_years
            week_one = searchsortedfirst(starts, start)
            reports[(week_one + 24):(week_one + 26)] .= 1
            expected[(week_one + 39):(week_one + 41)] .= 0
        end
        years = outbreak_years(starts, reports, native_years)
        @test first.(years) == 2013:2016
        @test first.(last.(years)) == last.(native_years[1:4]) .+ 25 * 7
        @test last.(last.(years)) .+ 1 == last.(native_years[2:5]) .+ 25 * 7
        @test sort(length.(last.(years))) == [364, 364, 364, 371]

        sites = SentinelSites(1, ReportingComplete)
        paired = seasonal_surveillance_outbreaks(starts, JapanObservation.(reports, Ref(sites)),
                                                 starts, NB2.(expected, 1), native_years)
        @test paired.years == years
        @test paired.expected == seasonal_outbreaks(starts, expected, years)
        @test outbreak_years(starts, expected, native_years) != years
        no_reports = outbreak_years(starts, fill(missing, length(starts)), native_years)
        @test all(ismissing, last.(no_reports))
        @test all(row -> ismissing(row.count), seasonal_outbreaks(starts, expected, no_reports))

        # Tied week numbers choose the earliest one with an available mean.
        @test first(last(first(outbreak_years(starts, zero(reports), native_years)))) ==
              first(starts)
    end
end

@testset "Adopted peak rule and missing weeks" begin
    starts = 0:7:(7 * 83)
    season = [2013 => (starts[17]:(starts[69] - 1))]
    peaks(activity; thresholds...) = only(seasonal_outbreaks(starts, activity, season; thresholds...))
    midpoint(index) = starts[index] + 3

    activity = zeros(Int, length(starts))
    activity[29:31] .= 16
    activity[37:39] .= 4
    activity[64:66] .= 3
    pair = peaks(activity)
    @test pair.count == 3  # The late peak is outside the 26-week height comparison.
    @test getproperty.(pair.peaks, :midpoint) == midpoint.([30, 38, 65])
    @test getproperty.(pair.peaks, :height) == [16, 4, 3]
    @test peaks(activity; min_relative_height=1//3).count == 2

    bridged = copy(activity)
    bridged[32:36] .= 4
    @test getproperty.(peaks(bridged).peaks, :midpoint) == midpoint.([30, 65])

    competition = zeros(Int, length(starts))
    competition[29:31] .= 12
    competition[36:38] .= 12
    @test getproperty.(peaks(competition).peaks, :midpoint) == [midpoint(30)]
    competition[36:38] .= 16
    @test getproperty.(peaks(competition).peaks, :midpoint) == [midpoint(37)]
    competition[38:40] .= 16
    @test getproperty.(peaks(competition).peaks, :midpoint) == [midpoint(37)]

    # The larger peak across a seasonal-year boundary suppresses its neighbour.
    cross_year = zeros(Int, length(starts))
    cross_year[62:64] .= 12
    cross_year[69:71] .= 16
    @test peaks(cross_year).count == 0
    @test only(seasonal_outbreaks(starts[1:68], cross_year[1:68], season)).count == 1

    flat_top = zeros(Int, length(starts))
    flat_top[28:45] .= 16
    @test getproperty.(peaks(flat_top).peaks, :midpoint) == [midpoint(29)]

    unavailable = Vector{Union{Int,Missing}}(activity)
    unavailable[40] = missing
    @test ismissing(peaks(unavailable).count)
    @test ismissing(only(seasonal_outbreaks(starts[eachindex(starts) .!= 40],
                              activity[eachindex(starts) .!= 40], season)).peaks)
    unavailable[40] = activity[40]
    unavailable[16] = missing
    @test peaks(unavailable).count == pair.count
    @test only(seasonal_outbreaks(starts[17:68], activity[17:68], season)).count == pair.count
    @test ismissing(only(seasonal_outbreaks(starts[18:68], activity[18:68], season)).count)

    # A cut-off peak must show the decline on both sides before the data end.
    edge = zeros(Int, 52)
    edge[1] = 30
    edge[end-2:end] .= 20
    @test only(seasonal_outbreaks(starts[17:68], edge, season)).count == 0
    edge[end-7:end-5] .= 24
    edge[end-2:end] .= 0
    @test only(seasonal_outbreaks(starts[17:68], edge, season)).count == 1

    # Smoothed activity falls enough after the shoulder only once it has
    # exceeded the shoulder's height. That shoulder cannot be a peak.
    shoulder = fill(8, length(starts))
    shoulder[29:31] .= 9
    shoulder[34:36] .= 16
    shoulder[38:end] .= 0
    shoulder[1:24] .= 0
    @test getproperty.(peaks(shoulder).peaks, :midpoint) == [midpoint(35)]
end
