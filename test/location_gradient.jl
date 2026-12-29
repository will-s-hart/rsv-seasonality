# Included by pilot_training_profile.jl in the fitting environment.
# Recreate the former scalar objective with each neural response centred
# independently. Neither the compressed Jacobian nor training_scores is used.
function dense_training_loss(f, z)
    p = f.decode(z)
    maximum(abs, p.weights; init=0) > CLIMATE_GUARD && return 1e12 + sum(abs2, p.weights)
    total = zero(eltype(z))
    for (row, nuisance) in zip(f.panel, p.locals)
        total += training_location_loglikelihood(row, p.weights, nuisance, f.offset,
            p.shape, p.concentration; waning=f.settings.waning)
    end
    return -total + fit_penalty(p.weights, first(f.panel).features,
                                f.settings.l2_penalty, f.settings.deviation_l2_penalty)
end

function gradient_fixture(i)
    # Opaque identifiers deliberately carry no country information.
    japan = isodd(i)
    days = Date(2013, 1, 1):Day(1):Date(2013, 1, 28) + Day(7 * (i % 3))
    demo = constant_demography(100_000 + i, length(days); births_per_day=5)
    weeks = [t:t+6 for t in 1:7:length(days)]
    weather = [sin(i + t / (5k)) for k in 1:2, t in eachindex(days)]
    observations = japan ?
        [JapanObservation(2t, SentinelSites(30 + t, ReportingUnknown)) for t in eachindex(weeks)] :
        [USObservation(PCR, t, ReportedTests(PCR, 80 + t)) for t in eachindex(weeks)]
    return (; id="site-$i", country_code=japan ? "JP" : "US", days, demo, weeks,
            features=weather, standardised_weather=weather, observations, constants=zeros(length(weeks)))
end

# Count accesses to the training reference independently of the number of
# days a location contributes to the likelihood.
struct CountedReference{T} <: AbstractMatrix{T}
    values::Matrix{T}
    reads::Base.RefValue{Int}
end
Base.size(r::CountedReference) = size(r.values)
function Base.getindex(r::CountedReference, i::Int, j::Int)
    r.reads[] += 1
    return r.values[i, j]
end

@testset "Location gradients and the training mean" begin
    rows = gradient_fixture.([2, 1, 3, 4, 5])
    reference = hcat((row.standardised_weather for row in rows)...)
    for variant in TRAINING_VARIANTS
        panel = training_fit_panel(rows, variant; hidden_units=2, reference)
        f = location_objective(panel, true, true; l2_penalty=0.1, deviation_l2_penalty=0.4,
                               waning=1/300, reproduction_number_floor=0.5)
        z = 0.15 .* sin.(eachindex(f.slots))
        g! = optimizer_gradient(f, z)
        g = g!(fill(NaN, length(z)), z)
        dense(x) = dense_training_loss(f, x)
        @test f(z) ≈ dense(z) rtol=1e-13
        @test g ≈ ForwardDiff.gradient(dense, z) rtol=1e-11 atol=1e-9
        # Include shared weights, local blocks, dispersions and the penalty.
        direction = normalize(cos.(eachindex(z)))
        step = 1e-5 .* direction
        @test dot(g, direction) ≈ (dense(z + step) - dense(z - step)) / 2e-5 rtol=1e-5 atol=1e-6
        if f.nweights > 0
            z[1] = CLIMATE_GUARD + 1
            @test g!(g, z) == ForwardDiff.gradient(dense, z)
        end
    end

    counted = CountedReference(reference, Ref(0))
    panel = training_fit_panel(rows, "shared_neural"; hidden_units=2, reference=counted)
    function reference_reads(subset)
        f = location_objective(subset, true, true)
        z = 0.15 .* sin.(eachindex(f.slots))
        counted.reads[] = 0
        f(z)
        ordinary = counted.reads[]
        counted.reads[] = 0
        optimizer_gradient(f, z)(similar(z), z)
        return ordinary, counted.reads[]
    end
    single = reference_reads(panel[1:1])
    @test all(>(0), single)
    @test reference_reads(panel) == single

    for (subset, offset, beta) in ((rows[[2, 3]], true, false), (rows[[1, 4]], false, true),
                                    (rows[1:1], false, false))
        panel = training_fit_panel(subset, "linear")
        f = location_objective(panel, offset, beta)
        z = only(training_starts(panel, 2, offset, beta; starts=1, seed=SEED))
        @test optimizer_gradient(f, z)(similar(z), z) ≈ ForwardDiff.gradient(f, z)
    end

    # The width of the differentiated renewal calculation is independent of
    # the number of locations, even with separate seasonal coefficients.
    many = gradient_fixture.(1:57)
    panel = training_fit_panel(many, "no_climate")
    f = location_objective(panel, true, true)
    @test length(f.slots) == 8 * length(panel) + 2
    @test maximum(f.slots) == 10
    z = 0.05 .* cos.(eachindex(f.slots))
    g = optimizer_gradient(f, z)(similar(z), z)
    @test all(isfinite, g)
    direction = normalize(sin.(eachindex(z)))
    step = 1e-5 .* direction
    @test dot(g, direction) ≈ (f(z + step) - f(z - step)) / 2e-5 rtol=1e-5 atol=1e-5
    @test_throws ArgumentError location_objective([panel[1], panel[1]], true, true)
end
