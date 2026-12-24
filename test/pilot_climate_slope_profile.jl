using Test
include("../scripts/pilot_climate_slope_profile.jl")
include("../scripts/pilot_climate_slope_profile_figure.jl")

@testset "Synthetic profile curvature in raw slope coordinates" begin
    # The minimising nuisance vector is -A * weights. The joint slope block
    # contains extra curvature from the nuisance vector that profiling removes.
    A = [3.0 2.0; -1.0 4.0]
    profiled = [2.0 -0.6; -0.6 1.0]
    scale = [2.0, 5.0]
    f(z) = (dot(z[1:2], profiled * z[1:2]) + sum(abs2, z[3:4] + A * z[1:2])) / 2
    z = [0.1, -0.3, 0.2, 0.4]
    h = 1e-5
    units = Matrix(1.0I, length(z), length(z))
    finite_difference = [(f(z + h * e) - f(z - h * e)) / (2h) for e in eachcol(units)]
    @test ForwardDiff.gradient(f, z) ≈ finite_difference
    H = ForwardDiff.hessian(f, z)
    geometry = slope_profile_curvature(H, scale)
    @test geometry.directions' * geometry.directions ≈ Matrix(1.0I, 2, 2)
    @test geometry.directions * Diagonal(inv.(geometry.se .^ 2)) * geometry.directions' ≈
          Diagonal(scale) * profiled * Diagonal(scale)
    for k in 1:2
        weighted = (geometry.directions[:, k] .* geometry.se[k]) .* scale
        @test f(vcat(weighted, -A * weighted)) ≈ 0.5
    end
end

@testset "Synthetic fixed slopes refit both starts" begin
    scale = [2., 5.]
    fixed_slopes = [-0.02, 0.01]
    loss(z) = sum(abs2, z[3:4] - 2z[1:2]) + sum(abs2, z[5:6])
    problem = (; scale, loss)
    result = slope_profile_point(problem, fixed_slopes, fill(-1., 4), fill(1., 4))
    @test length(result.runs) == 2
    @test result.fit.z ≈ vcat(2 .* fixed_slopes .* scale, zeros(2))
    @test result.fit.gradient_maximum <= SLOPE_GRADIENT_LIMIT
    points = Dict(CartesianIndex(0, 0) => (fit=(score=0.,),),
                  CartesianIndex(0, 1) => (fit=(score=-1.,),),
                  CartesianIndex(1, 1) => (fit=(score=-3.,),))
    @test slope_grid_neighbour(points, CartesianIndex(1, 0)) == CartesianIndex(0, 0)
    @test slope_grid_neighbour(points, CartesianIndex(1, 2)) == CartesianIndex(0, 1)
    @test slope_profile_edge_drop(points, 0., 1) == 1.
end

@testset "Synthetic profile contour interpolation" begin
    grid = Dict((i, j) => (raw=[2.0i, 3.0j], drop=Float64(i + j)) for i in 0:1 for j in 0:1)
    segments = slope_contour_segments(grid, 0.75)
    @test !isempty(segments)
    @test all(x / 2 + y / 3 ≈ 0.75 for segment in segments for (x, y) in segment)
    @test isempty(slope_contour_segments(grid, 3.0))
end
