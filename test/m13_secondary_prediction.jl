using Dates, Random, Test, RSVSeasonality

include("../scripts/m13_secondary_prediction.jl")
using .M13SecondaryPrediction
const Temporal = M13SecondaryPrediction
const FIT_THROUGH = Date(2017, 9, 28)
const THROUGH = Date(2017, 12, 31)
const WINDOW = (; fit_through=FIT_THROUGH, through=THROUGH)

week_key(target, week) = (target.id, week.start_date, week.end_date)
weeks_by_start(country) = country == "JP" ?
    (Date(2017, 10, 2):Week(1):Date(2017, 12, 25)) :
    (Date(2017, 10, 1):Week(1):Date(2017, 12, 24))

function synthetic_target(country, id)
    dates = Temporal.FIRST_DAY[country]:Day(1):THROUGH
    n = length(dates)
    members = map(1:(country == "JP" ? 1 : 2)) do i
        phase = [2π * (d - 205) / 365.25 + 0.9i for d in 1:n]
        share = 0.6 .+ 0.1 .* sin.(phase .- 0.9i)
        (; id="member-$i", temperature_c=14 .+ 2i .+ 7cos.(phase),
           specific_humidity_g_kg=8 .+ i .+ 3cos.(phase .- 0.5),
           precipitation_mm=zeros(n),
           population_share=country == "JP" ? ones(n) : i == 1 ? share : 1 .- share)
    end
    demo = Demography(800_000 .+ (0:n), fill(20, n))
    exposures = Dict(start => (country == "JP" ? 8 + j : 250 + 30j)
                     for (j, start) in enumerate(weeks_by_start(country)) if j != 3)
    return secondary_target(id, country, members, demo, exposures; WINDOW...)
end

function synthetic_fit_rows(targets)
    rows = map(targets) do target
        n = findfirst(==(FIT_THROUGH), target.dates)
        days = target.dates[1:n]
        demo = Demography(target.demography.population[1:n+1], target.demography.births[1:n])
        return (; target.id, target.country_code, days, demo, weeks=UnitRange{Int}[])
    end
    raw = [Temporal.m10_weather_window(target, row.days) for (target, row) in zip(targets, rows)]
    weather = prepare_climate_panel((_, date) -> date >= Date(2013, 1, 1), raw)
    return [(; row..., climate, weather.scale) for (row, climate) in zip(rows, weather.rows)]
end

# Mock qualified endpoints on the real regional model and fitted-reference APIs.
# Fixed mock coefficients exercise prediction without any optimiser or data files.
function synthetic_endpoints(rows)
    surfaces = (ClimateNetwork(2), LocationNetwork(ClimateNetwork(2)),
                ClimateNetwork(2; direction=:decreasing))
    return NamedTuple{Temporal.SECONDARY_MODELS}(map(enumerate(surfaces)) do (j, surface)
        problem = Temporal.m10_problem(rows, surface)
        monotonic_weights = [0.65, -0.34, 0.43, 0.30, 0.1, -0.17, 0.38, 0.23]
        weights = j == 3 ? monotonic_weights :
            vcat(-monotonic_weights[1:4].^2, monotonic_weights[5:6], monotonic_weights[7:8].^2)
        j == 1 && (weights[2] *= 0.8)
        j == 2 && append!(weights, [0.17, -0.13, 0.8, -1.0])
        locals = [[log(1.85 + 0.01j), 0.57 + 0.04i, log(0.00025),
                   log(i == 1 ? 0.003 : 0.034)] for i in eachindex(rows)]
        fit = (; weights, locals, shape=28.0 + j, concentration=150.0 + 20j,
               log_immunity_days=log(270 + 15j), score=0.0)
        response = Temporal.training_response(weights, first(problem.panel).features)
        result = (; fit, reference=(; first(rows).scale, response.centre),
                   diagnostics=Dict("converged" => true))
        return (; problem, result)
    end)
end

function synthetic_observations(targets, predictions)
    rng = Xoshiro(20270102)
    return Dict(target.id => Dict(map(enumerate(target.weeks)) do (j, week)
        key = week_key(target, week)
        if j == 6 || !haskey(predictions.monotonic[target.id], key)
            return key => missing
        end
        law = predictions.monotonic[target.id][key].distribution
        n = week.denominator
        observation = if target.country_code == "JP"
            JapanObservation(sample_reports(rng, law), SentinelSites(n, ReportingUnknown))
        else
            USObservation(PCR, sample_positives(rng, n, law), ReportedTests(PCR, n))
        end
        return key => observation
    end) for target in targets)
end

function test_same_trajectory(target, prediction, endpoint, i)
    (; problem, result) = endpoint
    (; fit) = result
    fitted_row = problem.panel[i]
    # Include every unscored gap in the check against the fitted renewal code.
    weather = Temporal.m10_weather_window(target, target.dates)
    # Apply the fit's pooled scale and effect centre to each member separately.
    raw = RSVSeasonality._member_inputs(weather, false)
    standardised = RSVSeasonality._standardise_members(raw, result.reference.scale)
    surface = fitted_row.features.surface
    coefficients = view(fit.weights, fitted_row.weights)
    curve = if surface isa LocationNetwork
        location_surface(surface, view(coefficients, 1:length(coefficients)-1), last(coefficients))
    else
        x -> surface(coefficients, x)
    end
    daily_effect = RSVSeasonality._daily_log_effect((_, x) -> curve(x), standardised) .-
        result.reference.centre
    weeks = [week for week in target.weeks if !ismissing(week.denominator)]
    row = (; target.country_code, demo=target.demography, weeks=[week.days for week in weeks])
    waning = Temporal.fitted_waning(fit, problem.settings.waning)
    signal, trajectory = Temporal.local_predictions(row, [1], fit.locals[i],
                                                     reshape(daily_effect, 1, :); waning)
    @test population_balance_error(trajectory, target.demography) < 1e-10
    for (reported, week) in zip(signal, weeks)
        law = prediction[week_key(target, week)].distribution
        if target.country_code == "JP"
            @test law.mu ≈ week.denominator * reported
            @test law.phi == fit.shape
        else
            @test law.p ≈ conditional_test_positivity(reported, week.denominator)
            @test law.concentration == fit.concentration
        end
    end
end

@testset "Secondary prediction on complete synthetic native weeks" begin
    targets = [synthetic_target("JP", "synthetic-prefecture"), synthetic_target("US", "synthetic-region")]
    endpoints = synthetic_endpoints(synthetic_fit_rows(targets))
    predictions = secondary_predictions(targets, endpoints; WINDOW...)
    future_reference = prepare_climate_panel((_, d) -> d >= Date(2013, 1, 1), targets)
    @test future_reference.scale != endpoints.free.result.reference.scale
    observations = synthetic_observations(targets, predictions)
    scores = score_secondary_predictions(targets, observations, predictions; WINDOW...)

    for (i, target) in enumerate(targets)
        country = getproperty(scores.countries, Symbol(target.country_code))
        @test [week.start_date for week in target.weeks] == weeks_by_start(target.country_code)
        @test country.planned_weeks == 13
        @test country.exposed_weeks == 12
        @test country.observed_weeks == country.paired_weeks == 11
        @test country.missing_exposure == country.missing_observation == 1
        @test country.missing_prediction == 0
        @test country.free_gain ≈ country.free - country.monotonic
        @test country.varying_gain ≈ country.varying - country.monotonic
        for model in Temporal.SECONDARY_MODELS
            test_same_trajectory(target, getproperty(predictions, model)[target.id],
                                 getproperty(endpoints, model), i)
        end
    end

    jp, us = targets
    key = week_key(jp, first(jp.weeks))
    drop = copy(predictions.varying[jp.id])
    delete!(drop, key)
    incomplete = (; predictions..., varying=merge(predictions.varying, Dict(jp.id => drop)))
    paired = score_secondary_predictions(targets, observations, incomplete; WINDOW...)
    first_jp = only(row for row in scores.rows if row.key == key)
    @test paired.countries.JP.paired_weeks == 10
    @test paired.countries.JP.missing_prediction == 1
    @test paired.countries.JP.missing_varying == 1
    @test paired.countries.JP.free ≈ scores.countries.JP.free - first_jp.masses.free
    @test paired.countries.JP.monotonic ≈ scores.countries.JP.monotonic - first_jp.masses.monotonic
    @test paired.countries.US == scores.countries.US

    changed = deepcopy(observations)
    old = changed[jp.id][key]
    changed[jp.id][key] = JapanObservation(old.cases + 100, old.sites)
    changed_scores = score_secondary_predictions(targets, changed, predictions; WINDOW...)
    @test changed_scores.countries.JP.free != scores.countries.JP.free
    @test changed_scores.countries.US == scores.countries.US
    impossible = deepcopy(predictions)
    for arm in (impossible.free, impossible.monotonic)
        arm[jp.id][key] = (; denominator=old.sites.network_sites, distribution=NB2(0.0, 1.0))
    end
    impossible_scores = score_secondary_predictions(targets, changed, impossible; WINDOW...)
    @test impossible_scores.countries.JP.paired_weeks == scores.countries.JP.paired_weeks
    @test impossible_scores.countries.JP.free == impossible_scores.countries.JP.monotonic == -Inf
    @test ismissing(impossible_scores.countries.JP.free_gain)
    @test impossible_scores.countries.JP.undefined_free_gain == 1
    @test impossible_scores.countries.JP.varying_gain == Inf

    # Marking a previously unexposed week exposed changes its own distribution
    # only. Other scores and states are independent of the reporting calendar.
    extra = Dict(w.start_date => coalesce(w.denominator, 17) for w in jp.weeks)
    new_jp = secondary_target(jp.id, jp.country_code, jp.members, jp.demography, extra; WINDOW...)
    extra_predictions = secondary_predictions([new_jp, us], endpoints; WINDOW...)
    for model in Temporal.SECONDARY_MODELS
        original = getproperty(predictions, model)[jp.id]
        expanded = getproperty(extra_predictions, model)[jp.id]
        @test length(expanded) == length(original) + 1
        @test all(expanded[key] == value for (key, value) in original)
    end

    failed = (; endpoints.free.problem,
              result=(; endpoints.free.result..., diagnostics=Dict("converged" => false)))
    absent = secondary_predictions(targets, (; endpoints..., free=failed); WINDOW...)
    @test ismissing(absent.free)
    absent_scores = score_secondary_predictions(targets, observations, absent; WINDOW...)
    @test all(country.paired_weeks == 0 && country.missing_free == country.observed_weeks &&
              ismissing(country.free_gain) for country in absent_scores.countries)
    unavailable = secondary_target(jp.id, jp.country_code, jp.members, missing, extra; WINDOW...)
    @test ismissing(secondary_predictions([unavailable, us], endpoints; WINDOW...).free[jp.id])
    @test_throws ArgumentError secondary_target(jp.id, jp.country_code, jp.members, jp.demography,
                                               Dict(FIT_THROUGH => 1); WINDOW...)
    @test_throws ArgumentError secondary_predictions(targets, endpoints; fit_through=FIT_THROUGH,
                                                      through=Date(2018, 1, 1))
    bad = deepcopy(observations)
    bad[jp.id][key] = JapanObservation(old.cases, SentinelSites(99, ReportingUnknown))
    @test_throws ArgumentError score_secondary_predictions(targets, bad, predictions; WINDOW...)

    mktempdir() do output
        write_secondary_scores(output, paired)
        weekly = readlines(joinpath(output, "secondary-weekly.csv"))
        summary = readlines(joinpath(output, "secondary-country.csv"))
        @test length(weekly) == 27
        @test length(summary) == 3
        @test endswith(weekly[2], "true,false,true,,,,,")
    end
    if !isempty(ARGS)
        write_secondary_scores(only(ARGS), scores)
    end
end
