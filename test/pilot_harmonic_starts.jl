using Test
include("../scripts/pilot_harmonic_starts.jl")

@testset "One common dispersion per country" begin
    # Rows are trajectories and columns are dispersions. The individual
    # maxima of 9 and 12 cannot coexist at a common dispersion.
    a = [9 7 0; 1 2 3; 0 0 1]
    b = [0 1 2; 3 4 2; 2 12 1]
    best = harmonic_sources([a, b])
    @test best.score == maximum(a[i, d] + b[j, d] for i in 1:3, j in 1:3, d in 1:3) == 19
    @test best.dispersion == 2
    @test best.trajectories == [1, 3]
    @test best.intact == 9
    @test harmonic_sources([b]).score == 12
    @test harmonic_sources([zeros(3, 3)]).trajectories == [1]
end

@testset "Native folds and training-only harmonic starts" begin
    fixture = start_fixture(:harmonic, 202612171)
    @test length(fixture.draw) == 830 + 208
    @test all(w.week_end <= last(TUNING_PERIOD) for w in fixture.draw)
    for fold in START_FOLDS
        config = read_training_fit_configuration(joinpath(ROOT, "configs", "m4", "harmonic-$fold.toml")).config
        rows = fixture_fold(fixture, config["locations"])
        panel = training_fit_panel(recovery_training_row.(rows), "no_climate")
        @test [row.id for row in panel] == config["locations"]
        @test all(length(row.weeks) == (Geo.is_japan(row.id) ? 207 : 208) for row in panel)
        @test all(length(row.weeks) - length(tr.weeks) == 52 for (row, tr) in zip(rows, panel))
        @test_throws ArgumentError harmonic_sensitivity(training_fit_panel(rows, "no_climate"), config)
        n = length(panel)
        decode = training_decoder(4n, n, true, true)
        # Deliberately bad reporting in complementary locations. Keep the
        # climate weights and dispersion coordinates distinct across starts.
        function candidate(sign)
            indices = [findfirst(==(row.id), IDS) for row in panel]
            weights = vec(permutedims(START_TEACHERS.harmonic[indices, :])) .+ sign * 1e-5
            locals = map(enumerate(indices)) do (i, j)
                loc = IllustrativePanel.LOCATIONS[j]
                offset = Geo.is_japan(panel[i].id) ? first(panel[i].observations).sites.network_sites : 1
                scale = isodd(i) == (sign > 0) ? log(loc.ascertainment / offset) : -18.0
                encode_local([loc.intercept, 0.55, log(1e-4), scale])
            end
            z = vcat(weights, reduce(vcat, locals),
                     unbound(log(10.0), log.(JAPAN_SHAPE_BOUNDS)...) + sign * 0.01,
                     unbound(log(120.0), log.(KAPPA_BOUNDS)...) - sign * 0.02)
            fit = decode(z)
            return (; fit..., z, score=-training_objective(panel, fit, true))
        end
        a, b = candidate(1), candidate(-1)
        start = harmonic_start(panel, a, [b])
        @test start.assembled_score > max(a.score, b.score)
        @test start.assembled_score >= start.intact_score - 1e-7
        @test start.sources["shape"] in 0:1
        @test start.sources["concentration"] in 0:1
        for (i, row) in enumerate(panel)
            source = isodd(i) ? a : b
            @test start.sources[row.id] == (isodd(i) ? 0 : 1)
            @test start.decode(start.z).locals[i] == source.locals[i]
            @test start.z[row.weights] == source.z[row.weights]
        end
        @test_throws ArgumentError harmonic_start(training_fit_panel(rows, "linear"), a, [b])
        if fold == "temporal"
            # Check the shared decoder and the full weekly objective together.
            direction = normalize(collect(1.0:length(start.z)))
            derivative = dot(ForwardDiff.gradient(start.objective, start.z), direction)
            h = 1e-6
            fd = (start.objective(start.z + h * direction) - start.objective(start.z - h * direction)) / (2h)
            @test derivative ≈ fd rtol=1e-5 atol=1e-5
        end
    end
end
