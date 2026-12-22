module FixedCountryProfileFigureTests
using Test
include("../scripts/pilot_fixed_country_profile_figure.jl")

function example_profile_record(radius, losses)
    config = Dict{String,Any}(
        "training_only" => true, "synthetic" => false,
        "training_bounds" => ["2013-01-01", "2016-12-31"],
        "variant" => "fixed_separate", "profile_signed_daily_rms" => [-radius, radius],
    )
    # Most metadata only needs to agree between the two fixture records.
    record = Dict{String,Any}(key => key for key in FIXED_PROFILE_KEYS)
    record["axis_order"] = ["strong", "weak"]
    record["training_weeks"] = 830
    record["run_configuration"] = config
    record["center_score"] = -200.0
    record["center_projections"] = [0.1, 0.2]
    record["profiles"] = [
        Dict("axis" => axis, "signed_daily_rms" => sign * radius, "log_likelihood_change" => -loss,
             "selected_fit" => Dict("converged" => true, "log_likelihood" => -200.0 - loss))
        for ((axis, sign), loss) in zip(Iterators.product(FIXED_PROFILE_AXES, (1, -1)), losses)
    ]
    return record
end

@testset "Figure of matched separate fixed-feature country profiles" begin
    inner = example_profile_record(0.01, [1.6, 1.2, 1.8, 1.3])
    outer = example_profile_record(0.02, [6.1, 4.1, 6.7, 4.3])
    points = matched_fixed_profiles(inner, outer)
    @test [(point.axis, point.rms, point.loss) for point in points] ==
          [("strong", -0.02, 6.7), ("strong", -0.01, 1.8), ("strong", 0.01, 1.6), ("strong", 0.02, 6.1),
           ("weak", -0.02, 4.3), ("weak", -0.01, 1.3), ("weak", 0.01, 1.2), ("weak", 0.02, 4.1)]

    svg = sprint(write_fixed_country_profile_svg, points, inner["training_weeks"])
    @test count("class=\"profile-point\"", svg) == 8
    @test count("class=\"saved-center\"", svg) == 1
    @test occursin("2 log units · descriptive reference", svg)
    @test occursin("Strong direction, RMS −0.020: loss 6.700", svg)
    @test occursin("Weak direction, RMS +0.010: loss 1.200", svg)

    different_geometry = deepcopy(outer)
    different_geometry["contrast_directions"] = [[0, 1], [1, 0]]
    @test_throws ErrorException matched_fixed_profiles(inner, different_geometry)
    wrong_period = deepcopy(outer)
    wrong_period["run_configuration"]["training_bounds"][2] = "2017-12-31"
    @test_throws ErrorException matched_fixed_profiles(inner, wrong_period)
    repeated_endpoint = deepcopy(outer)
    repeated_endpoint["profiles"][1] = repeated_endpoint["profiles"][2]
    @test_throws ErrorException matched_fixed_profiles(inner, repeated_endpoint)
end
end
