using Test
include("../scripts/pilot_country_profile_radius.jl")

@testset "Joint country profile radius validation" begin
    observations = RetainedObservationFiles("", "", nothing)
    for rms_radius in (0.0, -0.01, Inf, NaN)
        @test_throws ArgumentError run_joint_country_profile(observations, "", "", ""; rms_radius)
    end
end

@testset "Simultaneous country contrasts with fixed weather features" begin
    days = Date(2013, 1, 1):Day(1):Date(2013, 3, 11)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weeks = [i:i+6 for i in 1:7:length(days)]
    japan = [JapanObservation(3i, SentinelSites(25 + 4i, ReportingUnknown)) for i in eachindex(weeks)]
    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
    raw = map(enumerate(zip(("JP-47", "hhs5"), (japan, pcr)))) do (j, (id, observations))
        features = [sin(t / (8 + 2k) + j) for k in 1:2, t in eachindex(days)]
        constants = Geo.is_japan(id) ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2) for o in pcr]
        (; id, days, weeks, demo, features, observations, constants)
    end
    panel = separate_temperature_panel(training_fit_panel(raw, "fixed_mixed"))
    design = temperature_design(panel, :separate)
    (; directions, singular_values, common_shift) = joint_country_geometry(design)
    common = design[:, 1:2] + design[:, 3:4]
    contrast = (design[:, 3:4] - design[:, 1:2]) / 2
    residual = contrast - common * common_shift
    @test common' * residual ≈ zeros(2, 2) atol=1e-12
    @test directions' * directions ≈ Matrix(I, 2, 2)
    @test sum(abs2, residual * directions[:, 1]) > sum(abs2, residual * directions[:, 2])
    @test_throws ArgumentError joint_country_geometry(hcat(design[:, 1], design[:, 1], design[:, 3:4]))

    native = [-0.4, 0.15, 0.3, -0.22, -0.3, 0.25, -0.8, 0.5, 0.4, -0.7, -0.9, 0.6, -0.55, 0.35]
    native_fit = training_decoder(4, 2, true, true)(native)
    center = joint_country_coordinates(native, directions)
    full_decode = joint_country_decoder(2, directions)
    @test full_decode(center).weights ≈ native_fit.weights
    @test full_decode(center).locals == native_fit.locals
    @test full_decode(center).shape == native_fit.shape
    @test full_decode(center).concentration == native_fit.concentration
    @test design * native[1:4] ≈ common * center[1:2] + contrast * directions * center[3:4]

    for axis in 1:2, signed_rms in (-JOINT_PROFILE_RMS, JOINT_PROFILE_RMS)
        direction = directions[:, axis]
        displacement = signed_rms * sqrt(size(design, 1)) / singular_values[axis]
        @test displacement ≈ signed_rms * PoolingGrid.contrast_per_rms(design, vcat(-direction, direction))
        @test norm(residual * (displacement * direction)) / sqrt(size(design, 1)) ≈ abs(signed_rms)
        target = center[2 + axis] + displacement
        decode = joint_profile_decoder(2, direction * target, directions[:, [3 - axis]])
        z = vcat(center[1:2], center[2 + (3 - axis)], center[5:end])
        fit = decode(z)
        @test dot(direction, fit.weights[3:4] - fit.weights[1:2]) ≈ target
        @test fit.locals == native_fit.locals
        @test fit.shape == native_fit.shape
        @test fit.concentration == native_fit.concentration

        moved = copy(z)
        moved[3] += 0.2
        contrast_change = (decode(moved).weights - fit.weights)
        @test contrast_change[3:4] - contrast_change[1:2] ≈ 0.2 .* directions[:, 3 - axis]

        loss(x) = training_objective(panel, decode(x), true)
        fd = map(eachindex(z)) do k
            step = zeros(length(z))
            step[k] = 1e-5
            (loss(z + step) - loss(z - step)) / 2e-5
        end
        @test ForwardDiff.gradient(loss, z) ≈ fd atol=2e-6 rtol=1e-5
    end

    @testset "Both projections fixed" begin
        for strong in (-JOINT_PROFILE_RMS, JOINT_PROFILE_RMS), weak in (-JOINT_PROFILE_RMS, JOINT_PROFILE_RMS)
            displacement = [strong, weak] .* sqrt(size(design, 1)) ./ singular_values
            @test norm(residual * directions * displacement) / sqrt(size(design, 1)) ≈ hypot(strong, weak)
            targets = center[3:4] + displacement
            decode = joint_profile_decoder(2, directions * targets, directions[:, Int[]])
            z = vcat(center[1:2], center[5:end])
            fit = decode(z)
            @test directions' * (fit.weights[3:4] - fit.weights[1:2]) ≈ targets
            @test fit.locals == native_fit.locals
            @test fit.shape == native_fit.shape
            @test fit.concentration == native_fit.concentration

            compensated = copy(z)
            compensated[1:2] -= common_shift * directions * displacement
            @test design * (decode(compensated).weights - native_fit.weights) ≈ residual * directions * displacement

            loss(x) = training_objective(panel, decode(x), true)
            fd = map(eachindex(z)) do k
                step = zeros(length(z))
                step[k] = 1e-5
                (loss(z + step) - loss(z - step)) / 2e-5
            end
            @test ForwardDiff.gradient(loss, z) ≈ fd atol=2e-6 rtol=1e-5
        end
    end
end

@testset "Directional two-log-unit brackets" begin
    for crossing in (0.0036, 0.008, 0.0143, 0.029)
        tested_radii = [0.0]
        bracket = bracket_country_radius() do radius
            push!(tested_radii, radius)
            return 2 * (radius / crossing)^2
        end
        @test bracket.inner.radius < crossing <= bracket.outer.radius
        @test bracket.inner.loss < 2 <= bracket.outer.loss
        @test bracket.outer.radius - bracket.inner.radius <= COUNTRY_RADIUS_TOLERANCE
        @test all(in(tested_radii), [bracket.inner.radius, bracket.outer.radius])
    end
    @test_throws ErrorException bracket_country_radius(_ -> 1.0)
    @test_throws ErrorException bracket_country_radius(_ -> NaN)
    @test Set(last.(COUNTRY_RADIUS_RAYS)) == Set((i, j) for i in -1:1 for j in -1:1 if (i, j) != (0, 0))
end
