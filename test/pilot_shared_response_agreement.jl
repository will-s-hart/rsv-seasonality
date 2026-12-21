module PilotSharedResponseAgreementTests
using Test
include("../scripts/pilot_shared_response_agreement.jl")

@testset "Shared response agreement" begin
    @test agreement_cell(-0.1, 1.0) == (-2, 1)
    @test agreement_cell(2.0, 1.9) == (2, 1)

    all_days, common = agreement_metrics([2, 4, 6], [true, true, false])
    @test all_days.days == 3
    @test common.days == 2
    @test all_days.fit_centred_rmse ≈ sqrt(56 / 3)
    @test all_days.shape_rmse ≈ sqrt(8 / 3)
    @test common.fit_centred_rmse ≈ sqrt(10)
    @test common.shape_rmse ≈ sqrt(2)
end

end
