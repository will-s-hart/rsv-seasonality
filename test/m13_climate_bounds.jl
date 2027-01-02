using Test
include("../scripts/m10_synthetic.jl")
include("../scripts/m13_figure_five_fits.jl")
include("../scripts/m13_regional_profiles.jl")
const Refits = M13RegionalProfiles.M13PairedRegionalRefits

# A controlled endpoint isolates the bound decision from optimisation.
# Only the optimiser's claim of a small final gradient is artificial.
function constructed_endpoint(f, z)
    function search(problem, decode, initial, iterations)
        point = only(initial)
        return [(; decode(point)..., z=point, score=-problem(point),
                 iterations=0, gradient_maximum=0.0, converged=true)]
    end
    return m10_fit(f; initial=[z], search_starts=search)
end

function bound_difference(f, z, j)
    step = zeros(length(z))
    step[j] = 1e-4
    ll(x) = sum(training_scores(f.panel, f.decode(x), f.offset, f.settings.waning))
    return (ll(z + step) - ll(z - step)) / (2step[j])
end

function bound_example(f, raw, readout)
    z = only(m10_starts(f; starts=1))
    z[1:f.nweights] .= 0
    z[2], z[14] = raw, readout
    z[end] += 0.06  # away from the immunity prior median
    return z
end

@testset "Raw climate bounds in Figure 2 refits and Figure 5 scores" begin
    rows = monotonic_example(; through=Date(2013, 4, 30))
    weighted = [(; row..., week_weights=[mod(i, 3) for i in eachindex(row.weeks)]) for row in rows]
    problem = m10_problem(weighted, ClimateNetwork(4); smoothing=10)
    original = m10_problem(rows, ClimateNetwork(4); smoothing=10)
    settings = Dict("units"=>4, "rainfall"=>false, "smoothing"=>Dict("free"=>10),
                    "coefficient_penalty"=>0.1, "location_input_penalty"=>0.5,
                    "japan_baseline_change"=>false, "optimiser_seed"=>SEED,
                    "starts"=>1, "initial_iterations"=>1)
    for (raw, readout, status) in ((9.99, -0.2, "active_bound"), (9.99, 0.2, "inward"),
                                   (-9.99, 0.2, "active_bound"), (-9.99, -0.2, "inward"),
                                   (10.0, 0.0, "stationary"))
        z = bound_example(problem, raw, readout)
        result = constructed_endpoint(problem, z)
        usable = status != "inward"
        @test result.diagnostics["converged"] == usable
        # Supply this endpoint to the paired-refit record writer.
        candidate = Refits.refit_candidate((p; kwargs...) -> result, weighted, settings, :free, :free)
        @test Refits.fit_available(candidate) == usable
        @test candidate["coordinates"] == z
        bound = only(b for b in candidate["bound_diagnostics"] if haskey(b, "coordinate"))
        @test bound["coordinate"] == 2
        @test bound["value"] == raw
        @test bound["bound"] == (raw < 0 ? "lower" : "upper")
        @test bound["status"] == status
        d = bound["log_likelihood_derivative"]
        @test d ≈ bound_difference(problem, z, 2) atol=1e-6
        if !usable
            @test candidate["failure"] == "fit_checks_failed"
            draw = Dict("fits"=>Dict("free"=>Dict("free"=>candidate)))
            @test ismissing(Refits.recover_paired_regional_endpoint(rows, Dict(), draw, :free))
        end

        # Figure 5 uses the original weeks. Resampling changes the derivative.
        full = constructed_endpoint(original, z)
        full_d = last(full.diagnostics["bound_diagnostics"])["log_likelihood_derivative"]
        @test full_d ≈ bound_difference(original, z, 2) atol=1e-6
        # An unresolved monotonic direction must not discard a qualified
        # unconstrained curve or make an unusable one available.
        pair = figure_five_training_pair(original, full, missing, missing)
        scores = pair.unconstrained
        @test ismissing(pair.monotonic)
        @test ismissing(pair.climate) == ismissing(scores) == !usable
        if usable
            @test length(scores) == sum(row -> length(row.weeks), rows)
            @test pair.climate.surface((1.0, 1.0)) == m10_surface(original, full)(nothing, (1.0, 1.0))
        end

        # Supply the fitter's actual diagnostics, including the raw check.
        # A second entry under a different name would evade a key-based count.
        before = deepcopy(full.diagnostics["bound_diagnostics"])
        profile = M13RegionalProfiles.fit_profile_point((p; kwargs...) -> full,
            original, [z], settings, Dict{String,Any}[])
        @test profile.diagnostics["bound_diagnostics"] == before
        @test profile.qualified == profile.diagnostics["converged"] == usable
        @test profile.status == (usable ? "ok" : "fit_checks_failed")
        if status == "active_bound"
            penalised = -optimizer_gradient(problem, z)(similar(z), z)[2]
            @test sign(d) == sign(raw) == -sign(penalised)
            @test abs(d - full_d) > 1e-3
        end
        println((; raw, readout, status, weighted_derivative=d, original_derivative=full_d,
                 refit=candidate["status"], scored_weeks=ismissing(scores) ? 0 : length(scores)))
    end

    for raw in (-9.98, 9.98, -9.979, 9.979, -10.01, 10.01)
        fit = problem.decode(bound_example(problem, raw, 0.0))
        bounds = climate_bound_diagnostics(problem, fit)
        if abs(raw) < 9.98
            @test isempty(bounds)
        else
            @test only(bounds)["status"] == (abs(raw) > 10 ? "outside_guard" : "stationary")
        end
    end
    status(d) = raw_coefficient_bound(problem.panel, 2, 9.99, d)["status"]
    @test status(-1e-4) == status(1e-4) == "stationary"
    @test status(-nextfloat(1e-4)) == "inward"
    @test status(nextfloat(1e-4)) == "active_bound"
    @test status(Inf) == status(NaN) == "nonfinite_derivative"

    # A constant rejection score must not look stationary. The guard applies
    # before the formula squares the two coefficients.
    bowl = m10_problem(rows, ClimateFormula(:minimum))
    z = only(m10_starts(bowl; starts=1))
    z[1:2] .= 9.99
    rejected = climate_bound_diagnostics(bowl, bowl.decode(z))
    @test length(rejected) == 2
    @test all(b -> b["status"] == "nonfinite_derivative", rejected)

    for direction in (:increasing, :decreasing)
        f = m10_problem(weighted, ClimateNetwork(4; direction); smoothing=10)
        for raw in (-9.99, 9.99)
            z = bound_example(f, raw, 0.2)
            b = only(climate_bound_diagnostics(f, f.decode(z)))
            @test b["log_likelihood_derivative"] ≈ bound_difference(f, z, 2) atol=1e-6
            @test b["status"] == (direction === :increasing ? "active_bound" : "inward")
        end
    end
end

@testset "Local inputs and baseline changes share the same raw guard" begin
    # Shift a short four-location calendar to span the proposed change date.
    rows = monotonic_example(; through=Date(2013, 4, 30))
    shifted = [(; row..., days=row.days .+ Week(180)) for row in rows]
    f = m10_problem(shifted, LocationNetwork(ClimateNetwork(4)); change=true, smoothing=10)
    z = bound_example(f, 9.99, 0.2)
    shared = first(f.panel).features.shared
    z[shared-2] = 0.1  # connect the local input to the second hidden unit
    z[shared+3] = 9.99
    z[last(f.panel[2].weights)] = -9.99
    bounds = climate_bound_diagnostics(f, f.decode(z))
    @test getindex.(bounds, "coordinate") == [2, shared+3, f.nweights]
    _, local_input, change = bounds
    @test local_input["parameter"] == "location_input"
    @test local_input["location_id"] == rows[3].id
    @test change["parameter"] == "log_baseline_change"
    @test change["location_id"] == rows[2].id
    for b in bounds
        @test b["log_likelihood_derivative"] ≈ bound_difference(f, z, b["coordinate"]) atol=1e-6 rtol=1e-5
    end
end
