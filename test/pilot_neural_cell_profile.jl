module NeuralCellProfileTests
using Test
include("neural_cell_fixture.jl")

@testset "Weather-only common support" begin
    specification = [((18, 10), (20, 18, 22, 21)), ((20, 12), (17, 18, 20, 20)),
                     ((14, 8), (16, 19, 23, 18)), ((22, 12), (16, 18, 22, 20)),
                     ((12, 7), (19, 19, 0, 44)), ((26, 11), (18, 19, 20, 20))]
    z = hcat([repeat([t / 10, q / 10], 1, sum(counts))
              for ((t, q), counts) in specification]...)
    offsets = cumsum([0; [sum(counts) for (_, counts) in specification]])
    cells = map(eachindex(specification)) do i
        key, counts = specification[i]
        split_at = offsets[i] + counts[1] + counts[2]
        jp, us = (offsets[i]+1):split_at, (split_at+1):offsets[i+1]
        (; key, jp, us, counts, support=min(length(jp), length(us)))
    end
    grid = (; cells, ref=(standardised=z,), anchor=1)
    weights = [sin(i * 1.9) / 2 for i in 1:20]
    pair = cell_pair(grid, weights; common_support=true)
    @test (pair.lo, pair.hi) == (3, 1)
    @test abs(pair.span) > 1e-10
    reflected = cell_pair(grid, vcat(weights[1:16], -weights[17:20]); common_support=true)
    @test (reflected.lo, reflected.hi) == (pair.lo, pair.hi)
    @test reflected.span ≈ -pair.span
    zero_gap = cell_pair(grid, vcat(weights[1:16], zeros(4)); common_support=true)
    @test zero_gap.span == 0
    decode = cell_decoder(pair, 0.0, nothing, 2)
    candidate = decode(cell_coordinates(vcat(weights, zeros(10)), pair, false))
    @test cell_diagnostics(grid, pair, candidate.weights, 0.0).observed ≈ 0 atol=1e-10
    @test_throws ArgumentError common_support_cells((; cells=cells[1:2]))
    @test_throws ArgumentError common_support_cells((; cells=cells[[1, 5]]))
end

function short_neural_panel(z)
    days = Date(2013, 1, 1):Day(1):Date(2013, 2, 11)
    weeks = [i:i+6 for i in 1:7:length(days)]
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    raw = map(("JP-01", "hhs1")) do id
        observations = Geo.is_japan(id) ?
            [JapanObservation(2i, SentinelSites(25 + i, ReportingUnknown)) for i in eachindex(weeks)] :
            [USObservation(PCR, 3i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
        constants = Geo.is_japan(id) ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2)
             for o in observations]
        (; id, days, weeks, observations, constants, demo, standardised_weather=z[:, 1:length(days)])
    end
    return training_fit_panel(raw, "country_mixed_neural"; hidden_units=4, reference=z)
end

include("pilot_neural_band_profile.jl")

@testset "Refitting a fixed pair of weather cells" begin
    # Two supported cells with unequal samples, a nine-day cell and a one-country cell.
    z = [sin(i / 29) + i / 20 for k in 1:2, i in 1:82] .- [2.0, 1.5]
    z[2, :] .= cos.((1:82) ./ 14)
    function cell(i, jp, us)
        (; key=(2i, i), jp, us, counts=(length(jp), 0, length(us), 0),
           support=min(length(jp), length(us)))
    end
    cells = [cell(1, 1:10, 11:30), cell(2, 31:46, 47:58),
             cell(3, 59:67, 68:80), cell(4, 81:82, 1:0)]
    grid = (; cells, ref=(standardised=z,), anchor=10)
    weights = [sin(i * 1.9) / 2 for i in 1:20]
    pair = cell_pair(grid, weights)
    @test pair.eligible == [1, 2]
    @test Set((pair.lo, pair.hi)) == Set((1, 2))
    @test cell_pair((; grid..., anchor=67), weights).span ≈ pair.span
    @test_throws ArgumentError cell_pair((; grid..., cells=cells[2:4]), weights)
    @test_throws ArgumentError cell_pair(grid, vcat(weights[1:16], zeros(4)))
    @test_throws ArgumentError cell_coordinates(zeros(30), pair, true)
    g = cell_direction(weights[1:12], pair)
    @test dot(g, weights[17:20]) ≈ pair.span
    frame = hcat(g / norm(g), cell_frame(g))
    @test frame' * frame ≈ I
    @test cell_frame([0, 1.0, 0, 0])' * [0, 1.0, 0, 0] == zeros(3)

    panel = short_neural_panel(z)
    full = vcat(weights, repeat(encode_local([log(1.8), 0.45, log(1e-4), -5.0]), 2), -0.6, 0.2)
    for fixed in (true, false)
        hidden = fixed ? weights[1:12] : nothing
        model = fixed ? fixed_hidden_country_panel(panel, weights) : panel
        initial = cell_coordinates(full, pair, fixed)
        saved = cell_decoder(pair, pair.span, hidden, 2)(initial)
        @test saved.weights ≈ weights
        @test cell_loss(model, saved) ≈ cell_loss(panel, training_decoder(20, 2, true, true)(full))
        for scale in CELL_SCALES
            target = scale * pair.span
            decode = cell_decoder(pair, target, hidden, 2)
            moved = initial .+ 0.02
            fit = decode(moved)
            @test (fit.weights[1:12] == weights[1:12]) == fixed
            @test fit.weights[13:16] ≈ weights[13:16] .+ 0.02
            @test cell_diagnostics(grid, pair, fit.weights, target).observed ≈ target atol=1e-10
            @test cell_loss(model, fit) ≈ cell_loss(panel, fit)
            @test norm(fit.weights[17:20]) > 0
            loss(x) = cell_loss(model, decode(x))
            fd = map(eachindex(moved)) do i
                delta = zeros(length(moved))
                delta[i] = 1e-5
                (loss(moved + delta) - loss(moved - delta)) / 2e-5
            end
            @test ForwardDiff.gradient(loss, moved) ≈ fd atol=2e-6 rtol=1e-5
        end
    end
    # Exchanging high and low leaves the reselected span unchanged.
    reflected = vcat(weights[1:16], -weights[17:20])
    flipped = cell_diagnostics(grid, pair, reflected, -pair.span)
    @test flipped.range ≈ pair.span
    @test cell_pair(grid, reflected).lo == pair.hi

    @testset "Synthetic replay on the selected pair" begin
        truth = mixed_weather_map(grid, CELL_TRUTH)
        difference = truth[pair.hi].contrast.paired - truth[pair.lo].contrast.paired
        selected = cell_selection(grid, weights)
        @test selected["high_cell"] == collect(cells[pair.hi].key)
        @test selected["low_cell"] == collect(cells[pair.lo].key)
        @test selected["fitted_difference"] ≈ pair.span
        @test selected["generating_difference"] ≈ difference
        @test cell_selection(grid, reflected)["generating_difference"] ≈ -difference

        original = cell_input_digests(panel, grid)
        changed = deepcopy(panel)
        changed[1].standardised_weather[1, 1] += 0.01
        weather = cell_input_digests(changed, grid)
        @test weather["standardised_weather_sha256"] != original["standardised_weather_sha256"]
        @test weather["counts_and_exposures_sha256"] == original["counts_and_exposures_sha256"]
        changed = deepcopy(panel)
        changed[2].observations[1] = USObservation(PCR, 3, ReportedTests(PCR, 102))
        redraw = cell_input_digests(changed, grid)
        @test redraw["standardised_weather_sha256"] == original["standardised_weather_sha256"]
        @test redraw["counts_and_exposures_sha256"] != original["counts_and_exposures_sha256"]
    end

    # Reject a failed point in the visual comparison, keeping its diagnostic.
    record = Dict("synthetic" => true, "eligible_cells" => 2, "saved_span" => pair.span,
                  "source_fit" => Dict("selected_fit" => Dict("objective" => 100.0)),
                  "gradient_tolerance" => 1e-4,
                  "low" => Dict("temperature_lower_c" => 2, "humidity_lower_g_kg" => 1),
                  "high" => Dict("temperature_lower_c" => 4, "humidity_lower_g_kg" => 2),
                  "fits" => [Dict("basis" => "free", "target" => 0.0, "objective" => 99.0,
                                  "reselected_span" => 0.0, "gradient_maximum" => 1e-3)])
    svg = sprint(write_cell_profile_svg, record)
    @test occursin("SYNTHETIC CHECK", svg) && occursin("Crosses", svg)
    @test !occursin(r"NaN|Inf", svg)
    saturated = cell_decoder(pair, 0.0, nothing, 2)(zeros(29))
    @test cell_loss(panel, saturated) >= 1e12
    @test_throws ArgumentError fit_cell_profiles(panel, grid, full; starts=2)
    @test_throws ErrorException cell_diagnostics(grid, pair, weights, 0)
end

end
