using Test

include(joinpath(@__DIR__, "..", "scripts", "pilot_recovery_grid_summary.jl"))

@testset "Synthetic shared-neural promotion gains" begin
    # Different settings win in Japan and the US. Neither improves both countries.
    gains = [8 -3; 4 -4; -2 7; -5 9]
    result = recovery_grid_gains(gains)
    @test result.overall == 9
    @test result.index == CartesianIndex(4, 2)
    @test result.local_maxima == [8, 4, 7, 9]
    @test result.both_countries == -2

    # A weaker local winner can improve the two countries under one setting.
    result = recovery_grid_gains(hcat(gains, [1, 0, 2, -1]))
    @test result.overall == 9
    @test result.both_countries == 1
end

@testset "Pair grid scores within a synthetic replicate" begin
    mktempdir() do scratch
        simple = joinpath(scratch, "simple")
        grid = joinpath(scratch, "grid")
        key = joinpath("harmonic-null", "replicate-1")
        function write_fixture(directory, scores; converged=true, settings...)
            mkpath(directory)
            open(joinpath(directory, "locations.csv"), "w") do io
                csv(io, "replicate", "variant", "location_id", "tuning_weeks", "tuning_log_score",
                    "training_converged")
                for (variant, score) in scores, location in IDS
                    csv(io, 1, variant, location, 52, score, converged)
                end
            end
            record = Dict("synthetic" => true, "scenario_weeks_sha256" => "null-replicates",
                          (string(name) => value for (name, value) in settings)...)
            open(io -> TOML.print(io, record), joinpath(directory, "run.toml"), "w")
        end
        write_fixture(joinpath(simple, key), zip(NULL_REFIT_VARIANTS, (-100, -99)))
        for ((width, penalty), score) in zip(RECOVERY_GRID, (-105, -98, -101, -105))
            directory = joinpath(grid, key, "width-$width-l2-$penalty")
            write_fixture(directory, [("shared_neural", score)]; converged=score != -98,
                          hidden_units=width, l2_penalty=penalty)
        end
        io = IOBuffer()
        synthetic_grid_summary(io, simple, grid, 1:2)
        row = only(plain_csv(String(take!(io))))
        @test row["scenario"] == "harmonic-null"
        @test row["replicate"] == "1"
        @test row["max_location_gain"] == "1.0"
        @test row["same_setting_both_countries_gain"] == "1.0"
        @test row["simple_converged"] == "true" && row["passing_neural_settings"] == "3"
        @test row["converged_settings_max_location_gain"] == "-2.0"
        @test row["converged_settings_both_countries_gain"] == "-2.0"
        @test all(id -> row["winner_$id"] == "shared_neural", IDS)

        write_fixture(joinpath(simple, key), zip(NULL_REFIT_VARIANTS, (-98, -99)))
        synthetic_grid_summary(io, simple, grid, 1:1)
        tied_row = only(plain_csv(String(take!(io))))
        @test all(id -> tied_row["winner_$id"] == "tie", IDS)
    end
end

# The standalone control includes the grid script and its fitting dependencies.
module LinearPromotionTests
include("synthetic_linear_promotion.jl")
end

module SyntheticTransferPoolingTests
include("synthetic_transfer_pooling.jl")
end
