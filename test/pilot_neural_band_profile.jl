@testset "Weather-defined neural contrasts relative to mild conditions" begin
    # Unequal days and cells, exact edges, one sparse cell and one US-only cell.
    function example_cell(t, h, jp, us)
        (; key=(t,h), jp, us, counts=(length(jp), 0, length(us), 0),
           support=min(length(jp), length(us)))
    end
    cells = [example_cell(-2, 1, 1:10, 11:26), example_cell(8, 3, 27:46, 47:56),
             example_cell(10, 5, 57:70, 71:81), example_cell(18, 7, 82:92, 93:102),
             example_cell(20, 8, 103:112, 113:134), example_cell(24, 9, 135:143, 144:156),
             example_cell(28, 11, 1:0, 157:170)]
    z = permutedims(hcat(collect(range(-2, 2; length=170)), sin.((1:170) ./ 17)))
    grid = (; cells, ref=(standardised=z,), anchor=17)
    groups = weather_bands(grid)
    @test groups == (cold=[1, 2], mild=[3, 4], warm=[5])
    @test_throws ArgumentError weather_bands((; grid..., cells=cells[1:4]))
    @test_throws ArgumentError band_contrast(grid, groups, :mild)
    weights = copy(CELL_TRUTH)
    estimates = band_estimates(grid, groups, weights)
    # Direct evaluation without a reference point or map code.
    hidden = reshape(weights[1:12], 4, 3)
    raw = tanh.(hidden[:, 1:2] * z .+ hidden[:, 3])
    values = vec(2 .* weights[17:20]' * raw)
    paired(c) = (mean(values[c.jp]) + mean(values[c.us])) / 2
    avg(indices) = mean(i -> paired(cells[i]), indices)
    panel = short_neural_panel(z)
    full = vcat(weights, repeat(encode_local([log(1.8), 0.45, log(1e-4), -5.0]), 2), -0.6, 0.2)
    for band in (:cold, :warm)
        b = band_contrast(grid, groups, band)
        g = cell_direction(weights[1:12], b)
        @test sum(b.coefficients) ≈ 0 atol=1e-14
        @test sum(abs, b.coefficients) ≈ 4
        @test estimates[band].difference ≈ avg(groups[band]) - avg(groups.mild)
        @test estimates[band].difference ≈ dot(g, weights[17:20])
        @test band_estimates((; grid..., anchor=110), groups, weights)[band].difference ≈ estimates[band].difference
        initial = cell_coordinates(full, b, false)
        setup = band_initialisation(panel, full, b, SEED)
        starts = band_starts(setup, nothing)
        @test length(starts) == 8
        @test first(starts) == initial
        @test starts[2][17:19] == zeros(3)
        @test starts[2][20:end] == initial[20:end]
        rng = Xoshiro(SEED)
        @test starts[3] == initial .+ 0.05 .* randn(rng, length(initial))
        @test starts[4] == initial .+ 0.2 .* randn(rng, length(initial))
        fresh = training_starts(panel, 20, true, true; starts=4, seed=SEED)
        @test starts[5:8] == [cell_coordinates(z, b, false) for z in fresh]
        @test length(unique(band_coordinate_digest.(starts))) == 8
        # Both signs inherit the equality fit. Only their noise draws differ.
        equality = initial .+ 0.01
        for _ in 1:2
            signed = band_starts(setup, equality)
            @test signed[3] == equality
            @test signed[4] == equality .+ 0.2 .* randn(rng, length(initial))
            @test signed[5:8] == starts[5:8]
        end
        @test cell_decoder(b, estimates[band].difference, nothing, 2)(initial).weights ≈ weights
        for target in BAND_TARGETS
            decode = cell_decoder(b, target, nothing, 2)
            moved = initial .+ 0.02
            e = band_estimates(grid, groups, decode(moved).weights)[band]
            @test e.japan - e.us ≈ target atol=1e-12
            loss(x) = cell_loss(panel, decode(x))
            fd = map(eachindex(moved)) do i
                delta = zeros(length(moved))
                delta[i] = 1e-5
                (loss(moved + delta) - loss(moved - delta)) / 2e-5
            end
            @test ForwardDiff.gradient(loss, moved) ≈ fd atol=2e-6 rtol=1e-5
        end
    end
    saved = (; estimates, qualified=true, objective=99.0)
    rows = [(; saved..., qualified=false, target=0.0, band=:cold)]
    svg = sprint(io -> write_band_figure(io, groups, saved, rows, true))
    @test occursin("SYNTHETIC CHECK", svg)
    @test occursin("Gradient check failed", svg)
    @test !occursin(r"NaN|Inf", svg)
end
