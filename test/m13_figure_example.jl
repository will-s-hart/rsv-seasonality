module TestFigureExample

using Test
include("../scripts/m13_figure_example.jl")

@testset "Synthetic figure starts at the generating opening state" begin
    rows = monotonic_example(; through=Date(2013, 12, 31))
    problem = m10_problem(rows, ClimateNetwork(); immunity_days=FIGURE_FIXED_IMMUNITY_DAYS)
    susceptible = 0.55
    history = 0.003
    countries = Dict(country => Dict(
        "log_baseline" => log(1.8), "susceptible_fraction" => susceptible,
        "prehistory_fraction" => history) for country in ("JP", "US"))
    locations = Dict(row.id => Dict("reporting_scale" => 0.004,
        "dispersion" => training_is_japan(row) ? 54.0 : 1800.0) for row in rows)
    generator = Dict("country_parameters" => countries, "location_parameters" => locations,
        "climate_multipliers" => Dict("moderate_multiplier" => 1.2))

    features = first(problem.panel).features
    loss, coefficients = figure_projection_problem(features.surface, features.panel, 1.2)
    gradient = optimizer_gradient(loss, coefficients)(similar(coefficients), coefficients)
    direction = normalize(sin.(eachindex(coefficients)))
    step = 1e-5
    finite = (loss(coefficients + step * direction) -
              loss(coefficients - step * direction)) / (2step)
    @test dot(gradient, direction) ≈ finite rtol=1e-7 atol=1e-9

    start, projection_rmse = figure_recovery_start(problem, generator)
    fit = problem.decode(start)
    @test projection_rmse < 0.025
    @test maximum(abs, fit.weights) < CLIMATE_GUARD
    @test all(local_fit -> opening_susceptible_fraction(local_fit) ≈ susceptible, fit.locals)
    @test all(local_fit -> local_fit[3] ≈ log(history), fit.locals)
    @test fit.shape ≈ 54.0
    @test fit.concentration ≈ 1800.0

    network_generator = merge(generator, Dict("generating_network_weights" => fit.weights))
    network_start, projection = figure_recovery_start(problem, network_generator)
    @test isnothing(projection)
    @test network_start ≈ start .+ FIGURE_START_PERTURBATION .* sin.(eachindex(start))
    weather = [-1 0 1; -1 0 1]
    @test figure_generating_effect(network_generator, weather) ≈
        [ClimateNetwork()(fit.weights, x) for x in eachcol(weather)]
end

end
