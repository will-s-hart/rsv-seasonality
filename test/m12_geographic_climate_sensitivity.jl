using Dates: Date
using Test
using RSVSeasonality: geographic_sensitivity_omissions

include("../scripts/m12_geographic_climate_sensitivity.jl")
using .M12GeographicClimateSensitivity: compare_geographic_climate_effects

@testset "Climate effect after geographic omission" begin
    day1, day2 = Date(2015, 1, 1), Date(2015, 1, 2)
    hokkaido = ("JP-01", day1)
    okinawa1, okinawa2 = ("JP-47", day1), ("JP-47", day2)
    region1 = ("hhs1", day1)
    weather = [region1, okinawa2, hokkaido, okinawa1]
    full = Dict(hokkaido => 0.5, okinawa1 => -0.25, okinawa2 => 0.25, region1 => 0.5)
    shifted = Dict(day => full[day] + 2 for day in (okinawa1, okinawa2, region1))
    changed = Dict(hokkaido => 0.5, okinawa1 => -0.5, okinawa2 => 0.5)
    incomplete = merge(full, Dict(okinawa2 => Inf))
    refits = Dict(:hokkaido => shifted, :hhs_1 => changed, :okinawa => missing, :shikoku => incomplete)
    results = compare_geographic_climate_effects(weather, full, refits)
    @test getproperty.(results, :id) == getproperty.(geographic_sensitivity_omissions(), :id)
    by_id = Dict(result.id => result for result in results)

    first = by_id[:hokkaido]
    @test first.status === :ok
    @test first.planned_days == first.paired_days == 3
    @test getproperty.(first.daily, :location) == ["JP-47", "JP-47", "hhs1"]
    @test getproperty.(first.daily, :full_log_effect) == [-0.5, 0.0, 0.25]
    @test all(iszero, getproperty.(first.daily, :difference))

    second = by_id[:hhs_1]
    @test second.status === :ok
    @test getproperty.(second.daily, :difference) == [0.0, -0.25, 0.25]

    @test by_id[:shikoku].status === :incomplete_effects
    @test by_id[:shikoku].planned_days == 4 && by_id[:shikoku].paired_days == 3
    @test ismissing(by_id[:shikoku].daily)
    @test by_id[:okinawa].status === :unusable_refit
    @test by_id[:kyushu].status === :refit_not_supplied
    first_status(days, values) = compare_geographic_climate_effects(days, values, refits)[1].status
    @test first_status([hokkaido], full) === :no_retained_weather
    @test first_status(weather, missing) === :unusable_full_fit
    @test_throws ArgumentError compare_geographic_climate_effects([weather; [hokkaido]], full, refits)
    @test_throws ArgumentError compare_geographic_climate_effects(weather, full, Dict(:unplanned => full))
end

# Exercise the retained-location fits and transfer through the Figure 5 summary.
include("m13_geographic_fits.jl")
