module PilotPoolingContrastTests
using Test
include("../scripts/pilot_pooling_contrast_grid.jl")

@testset "Country contrasts after adjusting the other climate weights" begin
    # Removing the country-specific joint feature leaves temperature residuals
    # of squared lengths 2 in Japan and 8 in the US.
    z = [1, -1, 0, 0]
    v = [0, 0, 1, -1]
    jp = hcat(2z + v, z)
    us = hcat(-z + 2v, z)
    separate = vcat(design_block(jp, true, :separate), design_block(us, false, :separate))
    @test contrast_per_rms(separate, [-1, 0, 1, 0]) ≈ sqrt(8 * (1/2 + 1/8))
    @test_throws ArgumentError contrast_per_rms(separate[1:4, :], [-1, 0, 1, 0])

    # Independent least-squares adjustment for the existing mixed comparison.
    mixed = vcat(design_block(jp, true, :mixed), design_block(us, false, :mixed))
    unit_change = (mixed[:, 3] - mixed[:, 2]) / 2
    common = hcat(mixed[:, 1], mixed[:, 2] + mixed[:, 3])
    residual = unit_change - common * (common \ unit_change)
    @test contrast_per_rms(mixed, [0, -1, 1]) ≈ sqrt(8) / norm(residual)

    days = Date(2012, 12, 30):Day(1):last(REFERENCE)
    weather = Dict(id => Dict(d => (sin(i/15 + k), cos(i/29 - k))
                              for (i, d) in enumerate(days))
                   for (k, id) in enumerate(LOCATIONS))
    buffer = IOBuffer()
    write_pooling_grid(buffer, weather)
    rows = split.(split(chomp(String(take!(buffer))), '\n')[2:end], ',')
    @test length(rows) == 10
    for (group, design, weight) in ((rows[1:5], "mixed", "joint"),
                                   (rows[6:10], "separate", "temperature"))
        @test all(row -> row[1:4] == [design, weight, "0", "5838"], group)
        @test [parse(Float64, row[5]) for row in group] == [-0.02, -0.01, 0, 0.01, 0.02]
        differences = [parse(Float64, row[6]) for row in group]
        @test differences[4] > 0
        @test differences ≈ [-2, -1, 0, 1, 2] .* differences[4]
    end
end
end
