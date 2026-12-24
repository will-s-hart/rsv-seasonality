# Separate numerical diagnostic for any failed synthetic band-profile points.
include("neural_cell_fixture.jl")

function refine_band_fixture(dir)
    path = joinpath(dir, "run.toml")
    record = TOML.parsefile(path)
    @assert record["synthetic"] && record["training_only"]
    failed = filter(r -> !r["qualified"], record["fits"])
    isempty(failed) && return
    panel, grid = cell_fixture(record["source_fit"]["draw_seed"])
    @assert all(record["source_fit"][k] == v for (k,v) in cell_input_digests(panel, grid))
    groups = weather_bands(grid)
    band = Symbol(record["band"])
    b = band_contrast(grid, groups, band)
    output = dir * "-newton"
    ispath(output) && error("choose a fresh continuation directory")
    record["continuation_script_sha256"] = digest(@__FILE__)
    record["profile_sha256"] = digest(path)
    record["continuation_start_utc"] = now(UTC)
    record["continuation"] = map(failed) do r
        decode = cell_decoder(b, r["target"], nothing, 4)
        loss(x) = cell_loss(panel, decode(x))
        z = r["coordinates"]
        @assert isapprox(loss(z), r["objective"]; atol=1e-6, rtol=0)
        # Require positive curvature. Allow only the same numerical tolerance
        # as the existing selected-fit polish in pilot_training_profile.jl.
        curvature = cholesky(Symmetric(ForwardDiff.hessian(loss, z)))
        x = z - curvature \ ForwardDiff.gradient(loss, z)
        loss(x) <= loss(z) + 1e-8 || error("Newton step increased the objective")
        gradient = maximum(abs, ForwardDiff.gradient(loss, x))
        fit = (; decode(x)..., score=-loss(x), gradient_maximum=gradient)
        row = band_endpoint(panel, grid, groups, fit, band, r["target"])
        println(row)
        Dict("target" => r["target"], "initial_gradient" => r["gradient_maximum"],
             "initial_objective" => r["objective"], "coordinates" => x,
             "gradient_maximum" => gradient, "objective" => row.objective,
             "log_likelihood" => row.total, "iterations" => 1, "qualified" => row.qualified,
             "cold_gap" => row.estimates.cold.difference, "warm_gap" => row.estimates.warm.difference,
             "maximum_step" => maximum(abs, x .- z))
    end
    record["continuation_method"] = "One Newton step with positive definite Hessian and objective tolerance 1e-8"
    record["continuation_end_utc"] = now(UTC)
    open(io -> TOML.print(io, record; sorted=true), joinpath(mkdir(output), "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    isempty(ARGS) && error("supply at least one synthetic band profile directory")
    foreach(refine_band_fixture, ARGS)
end
