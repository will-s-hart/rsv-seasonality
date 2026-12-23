# Synthetic draw 1 from PR #594. Run separately from the fast tests.
using Test
include("neural_cell_fixture.jl")
include("neural_band_examples.jl")

# On #594 the constrained decoder is available as well. Recover its three
# free readout coordinates before differentiating. A full-space gradient
# need not vanish at an equality-constrained solution.
function replay_band_gradient(panel, grid, point)
    z = point.coordinates
    if point.constraint == :none
        decode = training_decoder(20, length(panel), true, true)
    else
        band = point.constraint
        direction = band_contrast(grid, weather_bands(grid), band)
        z = cell_coordinates(z, direction, false)
        decode = cell_decoder(direction, 0.0, nothing, length(panel))
    end
    loss(x) = cell_loss(panel, decode(x))
    @test isapprox(loss(z), point.objective; rtol=0, atol=1e-7)
    g = maximum(abs, ForwardDiff.gradient(loss, z))
    @test (g <= FIXED_HIDDEN_GRADIENT_TOL) == point.qualified
    return g
end

function band_replay_inputs()
    points = band_examples()
    panel, grid = cell_fixture()
    @testset "Synthetic draw 1 inputs" begin
        @test length(unique(p.coordinates for p in points)) == 8
        @test HISTORY_MAX == 0.02
        @test CELL_WEATHER_SEED == 2026122101
        @test CELL_DRAW_SEED == 2026122102
        @test SEED == 20261209
        @test digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")) ==
            "ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0"
        inputs = cell_input_digests(panel, grid)
        @test inputs["standardised_weather_sha256"] ==
            "7f0e3bfa1960881d42982c316432195c30634b969f8ae30159e3ea7f8840de3a"
        @test inputs["counts_and_exposures_sha256"] ==
            "2b1dba84ad4111e1bd53b7bf2a5c8a492288c731cae15612f2e7a026578ae887"
        @test sum(r -> length(r.weeks), panel) == 830
    end
    return points, panel, grid
end

# Evaluate the full parameter vectors without fitting or assuming the optimiser
# selected the same local solution. This path also runs before #594 is merged.
function replay_band_points()
    points, panel, grid = band_replay_inputs()
    decode = training_decoder(20, length(panel), true, true)
    refs = Dict(p.reference_start => cell_loss(panel, decode(p.coordinates))
                for p in points if p.constraint == :none)
    @testset "Fixed synthetic band endpoints" begin
        @test Set(keys(refs)) == Set((1, 6))
        @test length(points) == 9
        for p in points
            fit = decode(p.coordinates)
            objective = cell_loss(panel, fit)
            # The paired map already weights the two countries equally per cell.
            rows = filter(c -> c.support >= CELL_MIN_DAYS, mixed_weather_map(grid, fit.weights))
            t(c) = first(c.key)
            groups = (filter(c -> t(c) < 10, rows), filter(c -> 10 <= t(c) < 20, rows),
                      filter(c -> t(c) >= 20, rows))
            @test length.(groups) == (16, 15, 12)
            cold, mild, warm = map(g -> mean(c -> c.contrast.paired, g), groups)
            @test isapprox(cold - mild, p.cold; rtol=0, atol=1e-10)
            @test isapprox(warm - mild, p.warm; rtol=0, atol=1e-10)
            if p.constraint != :none
                @test abs(p.constraint == :cold ? cold - mild : warm - mild) <= 1e-8
            end
            @test isapprox(objective, p.objective; rtol=0, atol=1e-7)
            g = isdefined(@__MODULE__, :band_contrast) ? replay_band_gradient(panel, grid, p) : missing
            println((p.id, objective, objective - refs[p.reference_start],
                     cold - mild, warm - mild, g))
        end
    end
end

# Construct the equality problem from the exact input to the original
# constrained search, independent of which unconstrained start wins locally.
function band_replay_problem(points, panel, grid, ref, band)
    point = only(p for p in points if p.id == "reference$ref")
    initial = point.coordinates
    reference = cell_loss(panel, training_decoder(20, length(panel), true, true)(initial))
    @assert isapprox(reference, point.objective; atol=1e-7, rtol=0)
    @assert replay_band_gradient(panel, grid, point) <= FIXED_HIDDEN_GRADIENT_TOL
    groups = weather_bands(grid)
    # Exactly the equality starts in fit_band_profiles. The last four are independent
    # of the unconstrained solution. Compare their hashes across the two references.
    direction = band_contrast(grid, groups, band)
    decode = cell_decoder(direction, 0.0, nothing, length(panel))
    saved = cell_coordinates(initial, direction, false)
    shared = copy(saved)
    shared[17:19] .= 0
    rng = Xoshiro(SEED)
    fresh = training_starts(panel, 20, true, true; starts=4, seed=SEED)
    starts = [saved, shared, saved .+ 0.05 .* randn(rng, length(saved)),
              saved .+ 0.2 .* randn(rng, length(saved)),
              [cell_coordinates(x, direction, false) for x in fresh]...]

    return (; groups, decode, starts, reference)
end

# Optional, slower diagnostic for the existing PR. It uses that branch's
# decoder and checks the native weekly likelihood at every fitted endpoint.
function refit_band_starts(ref, dest, name)
    isdefined(@__MODULE__, :band_contrast) || error("refits need PR #594 with the 1739f5d review changes")
    ispath(dest) && error("choose a new directory")
    ref in ("1", "6") || error("choose reference 1 or 6")
    name in ("cold", "warm") || error("choose cold or warm")
    band = Symbol(name)
    started = now(UTC)
    points, panel, grid = band_replay_inputs()
    (; groups, decode, starts, reference) = band_replay_problem(points, panel, grid, ref, band)
    loss(z) = cell_loss(panel, decode(z))

    function replay(i)
        fit, raw = fit_model(loss, decode, [starts[i]]; iterations=1000)
        r = only(raw)
        e = band_endpoint(panel, grid, groups, fit, band, 0.0)
        return Dict("start" => i, "initial_sha256" => bytes2hex(sha256(join(bitstring.(starts[i])))),
                    "before" => -r.score, "before_gradient" => r.gradient_maximum,
                    "objective" => e.objective, "loss" => e.objective - reference,
                    "gradient" => e.gradient, "qualified" => e.qualified,
                    "log_likelihood" => e.total, "penalty" => e.penalty,
                    "iterations" => fit.iterations, "coordinates" => fit.z)
    end

    record = Dict{String,Any}(
        "started_at_utc" => started, "synthetic" => true, "training_only" => true,
        "weather_seed" => CELL_WEATHER_SEED, "draw_seed" => CELL_DRAW_SEED,
        "variant" => "country_mixed_neural", "hidden_units" => 4, "lag_days" => 0,
        "screen" => "baseline", "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "history_max" => HISTORY_MAX, "locations" => collect(IDS),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "l2_penalty" => 0.1, "deviation_l2_penalty" => 0.4,
        "gradient_tolerance" => FIXED_HIDDEN_GRADIENT_TOL,
        "commit" => haskey(ENV, "RSV_SOURCE_COMMIT") ? ENV["RSV_SOURCE_COMMIT"] :
                    readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !ispath(joinpath(ROOT, ".git")) || !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")), "julia" => string(VERSION),
        "examples_sha256" => digest(joinpath(@__DIR__, "neural_band_examples.jl")), "reference" => reference,
        "seed" => SEED, "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(), "starts" => 8,
        "iterations_limit" => 1000, "temperature_edges_c" => collect(BAND_EDGES),
        "minimum_days_per_country" => CELL_MIN_DAYS, "fixture_sha256" => digest(joinpath(ROOT, "test/neural_cell_fixture.jl")),
        "profile_sha256" => digest(joinpath(ROOT, "scripts/pilot_neural_band_profile.jl")),
        "weeks" => [length(r.weeks) for r in panel], "band" => name, "target" => 0.0,
        "reference_start" => parse(Int, ref))
    merge!(record, cell_input_digests(panel, grid))

    # Keep the production winner (minimum before refinement) even if another
    # endpoint later achieves a lower objective or a smaller gradient.
    rows = fetch.([Threads.@spawn replay(i) for i in eachindex(starts)])
    record["selected_start"] = argmin([r["before"] for r in rows])
    record["best_three_spread"] = sort([r["before"] for r in rows])[3] - minimum(r -> r["before"], rows)
    record["fits"] = rows
    record["finished_at_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(mkpath(dest), "run.toml"), "w")
    for r in rows
        println((r["start"], r["before"], r["objective"], r["loss"], r["gradient"], r["qualified"]))
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if isempty(ARGS)
        replay_band_points()
    elseif length(ARGS) == 4 && first(ARGS) == "--refit"
        refit_band_starts(ARGS[2:end]...)
    else
        error("usage: neural_band_replay.jl [--refit 1|6 NEW_OUTPUT cold|warm]")
    end
end
