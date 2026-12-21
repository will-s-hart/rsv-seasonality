module OmissionContrastSupportTests
using Test
include("../scripts/pilot_omission_contrast_support.jl")

@testset "Omission fits on three-group weather support" begin
    days = first(REFERENCE):Day(1):first(REFERENCE) + Day(2)
    series = (
        ((-1.0, 2.1), (-1.5, 2.3), (2.0, 5.0)),
        ((-0.2, 2.5), (1.0, 4.5), (2.1, 5.1)),
        ((-0.9, 2.2), (1.3, 4.7), (2.2, 5.2)),
        ((-1.0, 2.4), (-1.2, 2.1), (1.9, 4.2)),
    )
    weather = Dict(id => Dict(zip(days, weather_points)) for (id, weather_points) in zip(LOCATIONS, series))
    grid = omission_weather_grid(weather, days)
    @test grid.anchor == (-1.0, 2.1)
    @test [cell.key for cell in grid.cells] == [(-2, 2), (0, 4), (2, 5)]
    @test [cell.counts for cell in grid.cells] == [(2, 1, 1, 2), (0, 1, 1, 1), (1, 1, 1, 0)]
    @test [cell.min_group_days for cell in grid.cells] == [1, 0, 1]

    fits = ((; centre=(0.0, 0.0), scale=(2.0, 1.0), japan_minus_us=-0.4),
            (; centre=(1.0, 2.0), scale=(1.0, 2.0), japan_minus_us=-0.1))
    rows = omission_cell_contrasts(grid, fits)
    @test length(rows) == 2
    first_group, second_group, third_group = (series[1][1:2], series[2][1:1],
                                            (series[3][1], series[4][1:2]...))
    for (i, fit) in enumerate(fits)
        ratio(point) = fixed_mixed_log_ratio(point..., grid.anchor, fit.centre, fit.scale, fit.japan_minus_us)
        balanced = (sum(ratio, first_group) / 2 + ratio(only(second_group)) +
                    sum(ratio, third_group) / 3) / 3
        @test first(rows).contrasts[i] ≈ balanced
        @test last(rows).contrasts[i] ≈ mean(ratio, (series[1][3], series[2][3], series[3][3]))
    end

    summary = only(omission_agreement(rows, ("a", "b"), 1))
    @test summary.cells == summary.same_nonzero_sign == 2
    @test summary.rms_difference ≈ sqrt(sum(abs2(row.contrasts[1] - row.contrasts[2]) for row in rows) / 2)
    @test isempty(omission_agreement(rows, ("a", "b"), 2))
end
end
