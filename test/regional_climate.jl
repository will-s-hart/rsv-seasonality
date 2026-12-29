module RegionalClimateTests

using Test, Dates, RSVSeasonality
include("dual_number.jl")
include("../scripts/read_m9_bundle.jl")
using .M9FittingInputs
using .M9FittingInputs: FittingBundle, FittingLocation, LocationCoverage, MemberWeather, NativeWeek

# Construct the same member and week types as the M9 reader. The two states
# change population shares daily and the region's total stays fixed.
function site(id, country; shift=0)
    start = country == "JP" ? Date(2012, 12, 31) : Date(2012, 12, 30)
    dates = start:Day(1):(start + Day(20))
    population = fill(100_000, 22)
    function member(name, t, q, r, share)
        people = population .* vcat(share, last(share))
        MemberWeather(name, fill(t + shift, 21), fill(q, 21), fill(r, 21), people, share)
    end
    if country == "JP"
        members = [member(id, 10, 5, 3, ones(21))]
    else
        a = [isodd(d) ? 0.25 : 0.75 for d in 1:21]
        members = [member("a", 0, 2, 0, a), member("b", 20, 10, 15, 1 .- a)]
    end
    weeks = [NativeWeek(dates[i], dates[i+6], i:i+6, 2013, missing, i, country == "JP" ? 5 : 100,
                        missing, "present", :train) for i in (8, 15)]
    coverage = LocationCoverage(2, 2, 0, 0, 0, 0, 0, missing, "available", "")
    return FittingLocation(id, country, id, id, "synthetic", dates, weeks, population,
                           fill(4, 21), members, coverage)
end

# Thirteen Japanese and twelve US days. The run-in and later days still
# need effects for the trajectories, but have no weight in the reference.
reference_day(loc, date) = Date(2013, 1, 1) <= date <= loc.dates[14]
response(id, x) = x[1]^2 / 10 + x[1] / 5

@testset "State responses on the M9 training scale" begin
    jp, us = site("prefecture", "JP"), site("region", "US")
    panel = prepare_climate_panel(reference_day, [jp, us]; rainfall=true)
    t, q, r = panel.scale
    @test t.centre ≈ 10
    @test t.sd ≈ sqrt(50)
    @test q.centre ≈ 5.5
    @test q.sd ≈ sqrt(8.25)
    @test r.centre ≈ log(4)
    @test r.sd ≈ log(4) / sqrt(2)
    calls = Dict(jp.id => 0, us.id => 0)
    result = regional_climate_effects(panel) do id, x
        calls[id] += 1
        response(id, x)
    end
    @test calls == Dict(jp.id => 21, us.id => 42)
    @test result.reference.centre ≈ 0.1
    @test result.effects[jp.id] ≈ fill(-0.1, 21)
    @test result.effects[us.id] ≈ [0.1 + (isodd(d) ? 1 : -1) * sqrt(2) / 10 for d in 1:21]
    a, b = response(us.id, (-sqrt(2),)), response(us.id, (sqrt(2),))
    first_raw = first(result.effects[us.id]) + result.reference.centre
    @test first_raw ≈ 0.25a + 0.75b
    at_mean_temperature = response(us.id, (sqrt(2) / 2,))
    @test first_raw - at_mean_temperature ≈ 0.15
    @info "Synthetic first day" first_raw at_mean_temperature
    @test !isapprox(exp(first_raw), 0.25exp(a) + 0.75exp(b))
    # A derivative in one region also enters the other location via the
    # common centre. Only the US surface returns dual numbers here.
    partial = regional_climate_effects(panel) do id, x
        id == us.id ? Dual(1.0, 1.0) * response(id, x) : response(id, x)
    end
    @test derivative(partial.reference.centre) ≈ 0.1
    @test derivative(first(partial.effects[jp.id])) ≈ -0.1
    @test derivative(first(partial.effects[us.id])) ≈ first_raw - 0.1

    # Run-in, later dates and target weather cannot change the reference.
    jp.members[1].temperature_c[1] = 50
    us.members[1].temperature_c[21] = -40
    reverse!(us.members)
    new_panel = prepare_climate_panel(reference_day, [us, jp]; rainfall=true)
    changed = regional_climate_effects(response, new_panel)
    @test changed.reference.scale == panel.scale
    @test changed.reference.centre ≈ result.reference.centre
    @test changed.effects[us.id][1:20] ≈ result.effects[us.id][1:20]
    @test changed.effects[us.id][21] != result.effects[us.id][21]

    held = site("target", "US"; shift=10)
    bundle = FittingBundle("synthetic", [jp, us, held])
    split = geographic_fold_inputs(bundle, (; targets=[held.id]); rainfall=true)
    target = only(split.targets)
    predicted = target_climate_effect(response, target, result.reference)
    @test first(predicted) ≈ 0.75 * response(held.id, (2sqrt(2),)) - 0.1
    @test length(predicted) == length(held.dates)
    held.members[1].precipitation_mm[1] = missing
    dry_target = only(geographic_fold_inputs(bundle, (; targets=[held.id])).targets)
    @test ismissing(target_climate_effect(response, dry_target, result.reference))
    @test !ismissing(target_climate_effect(response, dry_target,
        regional_climate_effects(response, prepare_climate_panel(reference_day, [jp, us])).reference))
    held.members[1].temperature_c[3] = missing
    unavailable = only(geographic_fold_inputs(bundle, (; targets=[held.id])).targets)
    @test ismissing(target_climate_effect(response, unavailable, result.reference))
end

function logmass(location, effect)
    model = RenewalModel(DiscreteDelay([0.4, 0.6]; first_lag=1),
                         DiscreteDelay([0.0, 0.3, 0.7]; first_lag=1))
    delay = DiscreteDelay([0.2, 0.5, 0.3])
    reports = training_reports([1], reshape(effect, 1, :), renewal_demography(location), model, delay;
                               intercept=log(1.4), susceptible_fraction=0.7,
                               prehistory_daily_fraction=0.001, log_reporting=log(0.02),
                               waning=0.003, importation_fraction=2e-6)
    means = weekly_totals(reports.daily, [w.days for w in location.weeks])
    return sum(zip(location.weeks, means)) do (week, mean)
        law = location.country_code == "JP" ? NB2(mean * week.denominator, 12) :
              BetaBinomialPositivity(conditional_test_positivity(mean, week.denominator), 150)
        observation_loglikelihood(weekly_observation(location, week), law)
    end
end

@testset "Synthetic renewal likelihood with unequal, changing populations" begin
    locations = [site("prefecture", "JP"), site("region", "US")]
    for rainfall in (false, true)
        panel = prepare_climate_panel(reference_day, locations; rainfall)
        function contributions(p)
            result = regional_climate_effects(panel) do id, x
                rain = rainfall ? p[5] * x[3] : zero(p[1])
                p[4] * tanh(p[1] * x[1] + p[2] * x[2] + p[3] + rain)
            end
            return [logmass(l, result.effects[l.id]) for l in locations]
        end
        p = [0.4, -0.2, 0.3, 0.15, -0.1][1:(rainfall ? 5 : 4)]
        joint(x) = sum(contributions(x))
        gradient = dual_gradient(joint, p)
        finite = central_difference_gradient(joint, p)
        @test all(abs.(gradient) .> 1e-5)
        @test gradient ≈ finite rtol=1e-5 atol=1e-7
        by_location = map(eachindex(locations)) do i
            local_mass(x) = contributions(x)[i]
            g = dual_gradient(local_mass, p)
            @test g ≈ central_difference_gradient(local_mass, p) rtol=1e-5 atol=1e-7
            return g
        end
        @test gradient ≈ sum(by_location)
        @info "Synthetic regional check" rainfall loglikelihood=joint(p) max_error=maximum(abs, gradient - finite)
    end
end

@testset "Keep the whole regional footprint" begin
    jp, us = site("prefecture", "JP"), site("region", "US")
    prepare(; rain=false) = prepare_climate_panel(reference_day, [jp, us]; rainfall=rain)
    @test_throws ArgumentError prepare_climate_panel(reference_day, [us, us])
    @test_throws ArgumentError prepare_climate_panel(reference_day, [jp])
    @test_throws ArgumentError prepare_climate_panel((l, d) -> false, [jp, us])
    us.members[1].precipitation_mm[1] = missing
    @test length(prepare().scale) == 2
    @test_throws ArgumentError prepare(rain=true)
    us.members[1].population_share[1] = 0.5
    @test_throws ArgumentError prepare()
    us.members[1].population_share[1] = missing
    @test_throws ArgumentError prepare()
    us.members[1].population_share[1] = 0.25
    us.members[2].specific_humidity_g_kg[2] = missing
    @test_throws ArgumentError prepare()
end
end
