module RelativeCountryContrastTests
using Test
include("../scripts/pilot_relative_country_contrast.jl")

@testset "Relative country contrast agreement" begin
    cells = [(; fixed_ratio, neural_ratio)
             for (fixed_ratio, neural_ratio) in [(0.0, 0.0), (1.0, 2.0), (1.0, 2.0), (3.0, 1.0), (3.0, 2.0)]]
    agreement = relative_country_agreement(cells)
    @test agreement.cells == 5
    @test agreement.pairs == 10
    @test agreement.direction_pairs == 6
    @test agreement.concordant == 4
    @test agreement.discordant == 2
    @test agreement.tied == 4
    @test agreement.concordance == 4 / 6
    @test agreement.pairwise_rms_difference ≈ sqrt(34 / 10)

    shifted = [(; fixed_ratio=cell.fixed_ratio + 3, neural_ratio=cell.neural_ratio - 7) for cell in cells]
    @test relative_country_agreement(shifted) == agreement
    @test relative_country_agreement(reverse(cells)) == agreement

    all_tied = relative_country_agreement(cells[[2, 3, 5]])
    @test all_tied.tied == 3
    @test all_tied.direction_pairs == 0
    @test ismissing(all_tied.concordance)
    @test all_tied.pairwise_rms_difference ≈ sqrt(8 / 3)
    @test_throws ArgumentError relative_country_agreement(cells[1:1])
end
end
