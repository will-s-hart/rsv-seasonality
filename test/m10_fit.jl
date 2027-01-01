using Test
include("../scripts/m10_preliminary.jl")

function constructed_location(i; japan=isodd(i), n=70)
    first_day = Date(2013, 1, 1) - Day(japan ? 1 : 2)
    dates = first_day:Day(1):first_day + Day(n - 1)
    members = map(1:(japan ? 1 : 2)) do m
        share = japan ? ones(n) : [isodd(t) == (m == 1) ? 0.8 : 0.2 for t in 1:n]
        M9FittingInputs.MemberWeather("member-$m", [4i + 6m + sin(t/5) for t in 1:n],
            [3m + cos(t/8 + i) for t in 1:n], [mod(t + m, 4) for t in 1:n],
            100_000 .* vcat(share, last(share)), share)
    end
    weeks = [M9FittingInputs.NativeWeek(dates[t], dates[t+6], t:t+6, 2013, missing,
             t == 15 ? missing : 3i, japan ? 40 : 140, missing, "present", missing)
             for t in 1:7:n-6]
    coverage = M9FittingInputs.LocationCoverage(0, 0, 0, 0, 0, 0, 0, missing, "available", "")
    return M9FittingInputs.FittingLocation("site-$i", japan ? "JP" : "US", "", "", "",
        dates, weeks, fill(100_000, n+1), fill(3, n), members, coverage)
end

function check_m10_gradient(f, z)
    g = optimizer_gradient(f, z)(similar(z), z)
    @test g ≈ ForwardDiff.gradient(f, z) rtol=1e-10 atol=1e-9
    finite = map(eachindex(z)) do j
        step = zeros(length(z))
        step[j] = 1e-5
        (f(z + step) - f(z - step)) / 2e-5
    end
    @test g ≈ finite rtol=1e-5 atol=1e-5
    return maximum(abs, finite - g)
end

@testset "Overflowing regional trials are rejected before renewal" begin
    rows = monotonic_example(; through=Date(2013, 4, 30))
    trials = ((ClimateFormula(:minimum), 9.0),
              (ClimateNetwork(8; direction=:decreasing), 9.99))
    for (model, raw) in trials, immunity_days in (nothing, 300)
        f = m10_problem(rows, model; immunity_days)
        start = only(m10_starts(f; starts=1))
        z = copy(start)
        w = view(z, 1:f.nweights)
        w .= raw
        response = training_response(w, first(f.panel).features)
        peak = maximum(maximum, values(response.effects))
        @test maximum(abs, w) < CLIMATE_GUARD
        @test isinf(exp(peak))
        @test f(z) == 1e12 + sum(abs2, w)
        g! = optimizer_gradient(f, start)
        g = g!(fill(NaN, length(z)), z)
        @test g == vcat(2 .* w, zeros(length(z) - length(w)))
        @test g == ForwardDiff.gradient(f, z)
        # A larger difference step avoids cancellation against the guard's 1e12.
        h = 0.001
        step = zeros(length(z))
        step[1:f.nweights] .= h
        @test (f(z + step) - f(z - step)) / (2h) ≈ sum(g) atol=0.2
        @test isfinite(f(start)) && f(start) < 1e12
        @test g!(g, start) ≈ ForwardDiff.gradient(f, start) rtol=1e-10 atol=1e-8
    end
end

@testset "Demographically infeasible trials reject the whole objective and gradient" begin
    rows = monotonic_example(; through=Date(2013, 3, 31))
    original = m10_problem(rows, ClimateNetwork())
    z = only(m10_starts(original; starts=1))
    # Force infeasibility in just one location. The remaining locations
    # still have finite likelihoods, but must contribute no derivatives.
    site = last(rows)
    n = length(site.days)
    demo = Demography(vcat(first(site.demo.population), fill(0.001, n)), zeros(n))
    panel = [rows[1:end-1]; (; site..., demo)]
    f = m10_problem(panel, ClimateNetwork())
    scores = training_scores(f.panel, f.decode(z), f.offset, f.settings.waning)
    @test all(isfinite, scores[1:end-1]) && last(scores) == -Inf
    @test f(z) == rejected_trial(z[1:f.nweights])
    g = optimizer_gradient(f, z)(similar(z), z)
    @test g == ForwardDiff.gradient(f, z)
    @test all(iszero, g[f.nweights+1:end])
    step = zeros(length(z))
    step[1] = 0.01
    @test (f(z+step) - f(z-step)) / 0.02 ≈ g[1] atol=0.02
    @test original(z) < 1e12
end

@testset "Regional trial guard uses the type of log reproduction" begin
    row = only(monotonic_example(; locations=1, prefectures=1, through=Date(2013, 1, 31)))
    climate = (; row.climate..., shares=Float32.(row.climate.shares))
    surface(w, x) = 100f0 * only(w) * Float32(x[1])
    panel = m10_panel([(; row..., climate)], surface, 1)
    template = location_objective(panel, true, false)
    # The usual decoder uses Float64 bounds. Supply a Float32 decoder to
    # exercise the observation likelihood with Float32 reproduction numbers.
    decode(z) = (; weights=z[1:1], locals=[z[2:5]], shape=exp(z[6]), concentration=nothing)
    f = LocationObjective(panel, decode, true, template.settings, template.estimate_immunity,
                          template.nweights, template.slots, template.active)
    z = Float32[1, log(1.8), 0.55, log(0.0003), log(0.002), log(40)]
    fit = decode(z)
    regional = only(panel)
    response = training_response(fit.weights, regional.features)
    _, features = prepared_features(fit.weights, regional.features, response)
    nuisance = only(fit.locals)
    log_reproduction = first(nuisance) .+ features
    @test eltype(log_reproduction) === Float32
    @test isinf(exp(maximum(log_reproduction)))
    @test maximum(abs, log_reproduction) < log(floatmax(Float64)) / 2
    @test f(z) == rejected_trial(fit.weights)
    compressed = optimizer_gradient(f, z)(similar(z), z)
    @test compressed == ForwardDiff.gradient(f, z) == Float32[2, 0, 0, 0, 0, 0]
end

@testset "Synthetic comparison series retain dates, counts and direction" begin
    rows = monotonic_example(; through=Date(2013, 1, 31))
    predicted(k) = (; predictions=[(; row.id, expected=row.true_expected .+ k,
                                    effect=row.truth .- k) for row in rows])
    fits = (free=predicted(1), increasing=predicted(2), decreasing=predicted(3))
    mktempdir() do output
        write_comparison(output, rows, fits)
        weekly = plain_csv(read(joinpath(output, "weekly.csv"), String))
        daily = plain_csv(read(joinpath(output, "daily.csv"), String))
        @test length(weekly) == sum(r -> length(r.weeks), rows)
        @test length(daily) == sum(r -> length(r.days), rows)
        for row in rows
            week = first(filter(r -> r["location"] == row.id, weekly))
            day = last(filter(r -> r["location"] == row.id, daily))
            obs = first(row.observations)
            @test parse(Int, week["simulated_count"]) == (training_is_japan(row) ? obs.cases : obs.positives)
            @test Date(week["week_start"]) == row.days[first(first(row.weeks))]
            @test Date(week["week_end"]) == row.days[last(first(row.weeks))]
            @test Date(day["date"]) == last(row.days)
            for (j, column) in enumerate(("free", "increasing", "decreasing"))
                @test parse(Float64, week[column]) == first(row.true_expected) + j
                @test parse(Float64, day[column]) == last(row.truth) - j
            end
        end
    end
end

@testset "Daily population shares and the renewal likelihood" begin
    sites = constructed_location.(1:3)
    through = Date(2013, 2, 25)
    inputs = m10_inputs(sites; through, rainfall=true)
    @test all(row -> length(row.weeks) == 6, inputs.panel)
    @test length(inputs.panel[2].days) == 58
    sites[2].members[1].temperature_c[end] = missing
    @test m10_inputs(sites; through, rainfall=true).reference == inputs.reference
    sites[2].members[1].precipitation_mm[3] = missing
    @test_throws ArgumentError m10_inputs(sites; through, rainfall=true)
    @test length(m10_inputs(sites; through).panel) == 3
    sites[2].members[1].temperature_c[3] = missing
    @test_throws ArgumentError m10_inputs(sites; through)

    calls = Ref(0)
    function surface(w, x)
        calls[] += 1
        w[4] * tanh(sum(j -> w[j] * x[j], 1:3))
    end
    panel = m10_panel(inputs.panel, surface, 4)
    f = location_objective(panel, true, true)
    z = 0.15 .* sin.(eachindex(f.slots))
    expected = sum(row -> length(row.climate.shares), panel)
    f(z)
    @test calls[] == expected
    calls[] = 0
    optimizer_gradient(f, z)(similar(z), z)
    @test calls[] == expected
    err = check_m10_gradient(f, z)
    println("Synthetic member-days = ", expected, ", largest absolute gradient difference = ", err)

    weighted = [(; row..., week_weights=[mod(j + i, 3) for j in eachindex(row.weeks)])
                for (i, row) in enumerate(panel)]
    weighted_objective = location_objective(weighted, true, true)
    fit = weighted_objective.decode(z)
    expected_score = sum(zip(weighted, fit.locals)) do (row, nuisance)
        means, _ = fit_expected_reports(row, fit.weights, nuisance, true)
        sum(row.week_weights[j] * training_logmass(row.observations[j], means[j],
                    row.constants[j], fit.shape, fit.concentration)
            for j in eachindex(row.weeks) if !iszero(row.week_weights[j]))
    end
    @test weighted_objective(z) ≈ -expected_score
    @test weighted_objective(z) != f(z)
    check_m10_gradient(weighted_objective, z)
end

@testset "Fitting and prediction use one regional reference" begin
    sites = constructed_location.(1:3)
    through = Date(2013, 2, 25)
    bundle = M9FittingInputs.FittingBundle("synthetic", sites)
    for rainfall in (false, true)
        inputs = m10_inputs(sites; through, rainfall)
        # Independent full calendars include days after the fit. Only the
        # reference dates contribute to scaling and centring.
        panel = prepare_climate_panel(sites; rainfall) do _, day
            Date(2013, 1, 1) <= day <= through
        end
        @test inputs.reference == panel.scale
        target = only(geographic_fold_inputs(bundle, (; targets=[sites[2].id]); rainfall).targets)
        base = ClimateNetwork(2; rainfall)
        for net in (base, LocationNetwork(base))
            f = m10_problem(inputs.panel, net)
            z = 0.35 .* sin.(eachindex(f.slots))
            z[end] = log(300.0)
            fit = f.decode(z)
            row = f.panel[2]
            response = training_response(fit.weights, row.features)
            result = (; fit, reference=(; scale=inputs.reference, response.centre))
            common = m10_surface(f, result)
            regional = regional_climate_effects(common, panel)
            @test result.reference.centre ≈ regional.reference.centre
            @test target_climate_effect(common, target, result.reference) ≈ regional.effects[row.id]
            # Reapply the fitted local input only for a retained location.
            curve = m10_surface(f, result; index=2)
            predicted = target_climate_effect(curve, target, result.reference)
            fitted = m10_effect(fit.weights[row.weights], row.features, response)
            @test fitted ≈ predicted[eachindex(row.days)]
            if net isa LocationNetwork
                @test !isapprox(predicted, regional.effects[row.id])
            end
        end
    end
end

@testset "Mixed activations, smoothing and monotonicity" begin
    sites = constructed_location.(1:2)
    rows = m10_inputs(sites; through=Date(2013, 2, 25), rainfall=true).panel
    for direction in (:free, :increasing, :decreasing)
        net = ClimateNetwork(4; direction, rainfall=true)
        w = 0.45 .* sin.(1:climate_parameters(net))
        for x in ([0.1, -1.2, 0.0], [-2.0, 3.5, -1.0], [2.5, 0.8, 1.3])
            p = climate_value_slope(net, w, x)
            @test [p.dt, p.dq, p.dr] ≈ ForwardDiff.gradient(y -> net(w, y), x)
            direction == :increasing && @test min(p.dt, p.dq) >= 0
            direction == :decreasing && @test max(p.dt, p.dq) <= 0
        end
        f = m10_problem(rows, net; smoothing=2.0, ridge=0.0)
        z = 0.2 .* cos.(eachindex(f.slots))
        z[end] = log(280.0)
        check_m10_gradient(f, z)
        @test f(z) > m10_problem(rows, net; smoothing=0, ridge=0)(z)
        # Flat temperature/humidity is allowed. The sign of rainfall is free.
        w .= 0
        w[13] = 1
        w[17] = -1
        @test climate_value_slope(net, w, zeros(3)).dr == -1
        w[17] = 1
        @test climate_value_slope(net, w, zeros(3)).dr == 1
    end
    @test_throws ArgumentError ClimateNetwork(3)
    @test_throws ArgumentError ClimateNetwork(4; direction=:both)
end

@testset "One penalised location input" begin
    rows = m10_inputs(constructed_location.(1:3); through=Date(2013, 2, 25)).panel
    base = ClimateNetwork(2)
    net = LocationNetwork(base)
    n = climate_parameters(net)
    f = m10_problem(rows, net; shrinkage=1.5)
    @test maximum(f.slots) == n + 1 + 4 + 2 + 1
    z = 0.3 .* sin.(eachindex(f.slots))
    z[end] = log(270.0)
    check_m10_gradient(f, z)
    shared = z[1:n]
    @test location_surface(net, shared, 0)([1, 2]) ≈ base(shared[1:8], [1, 2])
    @test location_surface(net, shared, 1)(zeros(2)) ≈ location_surface(net, shared, -1)(zeros(2))
    scores(x) = training_scores(f.panel, f.decode(x), true, f.settings.waning)
    other = copy(z)
    other[n+2] += 1
    @test scores(other)[[1, 3]] == scores(z)[[1, 3]]
    @test scores(other)[2] != scores(z)[2]
    @test f(z) - m10_problem(rows, net; shrinkage=0.5)(z) ≈ sum(abs2, z[n+1:n+3])
    @test_throws ArgumentError m10_problem(rows, net; shrinkage=0)
    @test all(iszero, only(m10_starts(f; starts=1))[n+1:n+3])
end

@testset "Formula comparisons and one-off baseline change" begin
    x = [2, 3]
    @test ClimateFormula(:linear)([1, 2], x) == 8
    @test ClimateFormula(:linear; interaction=true)([1, 2, 3], x) == 26
    @test ClimateFormula(:quadratic)([1, 2, 3, 4], x) == 56
    @test ClimateFormula(:quadratic; interaction=true)([1, 2, 3, 4, 5], x) == 86
    bowl = ClimateFormula(:minimum)
    @test bowl([-1, 2], x) == bowl([-1, 2], -x) == 40
    @test bowl([-1, 2], zeros(2)) == 0
    @test_throws ArgumentError ClimateFormula(:minimum; interaction=true)

    rows = m10_inputs(constructed_location.(1:3); through=Date(2013, 2, 25)).panel
    # Shift this short synthetic calendar across the two prescribed Mondays.
    jp = (; rows[1]..., days=rows[1].days .+ Day(Date(2016, 6, 1) - first(rows[1].days)))
    late = (; rows[3]..., id="JP-36", days=rows[3].days .+ Day(Date(2017, 6, 1) - first(rows[3].days)))
    @test jp.days[m10_change_day(jp)] == Date(2016, 7, 4)
    @test late.days[m10_change_day(late)] == Date(2017, 7, 3)
    @test isnothing(m10_change_day(rows[2]))
    @test isnothing(m10_change_day(rows[1]))
    for model in (ClimateFormula(:quadratic; interaction=true), bowl,
                  ClimateNetwork(2; direction=:decreasing), LocationNetwork(ClimateNetwork(2)))
        f = m10_problem([jp, rows[2], late], model; change=true)
        z = 0.1 .* sin.(eachindex(f.slots))
        z[end] = log(320.0)
        check_m10_gradient(f, z)
        weights = f.decode(z).weights
        response = training_response(weights, first(f.panel).features)
        for row in f.panel
            w = weights[row.weights]
            effect = m10_effect(w, row.features, response)
            _, daily = prepared_features(w, row.features, response)
            step = row.features.change
            @test vec(daily) - effect ≈ [isnothing(step) || t < step ? 0.0 : last(w)
                                         for t in eachindex(effect)]
        end
    end
end

@testset "One shared duration of immunity" begin
    rows = m10_inputs(constructed_location.(1:3); through=Date(2013, 2, 25)).panel
    net = ClimateNetwork(2)
    f = m10_problem(rows, net)
    z = only(m10_starts(f; starts=1))
    @test f.decode(z).log_immunity_days == log(300)
    @test all(indices -> last(indices) == length(z), f.active)
    @test count(==(last(f.slots)), f.slots) == 1
    fixed_coordinates = z[1:end-1]
    previous_scores = nothing
    for days in (200, 300, 400)
        fixed = m10_problem(rows, net; immunity_days=days)
        waning = -expm1(-1 / days)
        @test fixed.settings.waning ≈ waning
        z[end] = log(days)
        fit = f.decode(z)
        fixed_fit = fixed.decode(fixed_coordinates)
        @test fit.locals == fixed_fit.locals
        @test fit.concentration == fixed_fit.concentration
        @test fit.shape == fixed_fit.shape
        scores = training_scores(f.panel, fit, f.offset, f.settings.waning)
        @test scores ≈ training_scores(fixed.panel, fixed_fit, fixed.offset, waning)
        @test f(z) - fixed(fixed_coordinates) ≈ (log(days / 300) / 0.20)^2 / 2 atol=1e-10
        if !isnothing(previous_scores)
            @test all(scores .!= previous_scores)
        end
        previous_scores = scores
    end
    check_m10_gradient(f, z)
    gradient! = optimizer_gradient(f, z)
    weights = view(z, 1:f.nweights)
    for log_days in (-1000.0, 1000.0, Inf, NaN)
        z[end] = log_days
        @test f(z) == rejected_trial(weights)
        g = gradient!(similar(z), z)
        @test g == vcat(2 .* weights, zeros(length(z) - length(weights)))
        @test g == ForwardDiff.gradient(f, z)
    end
    z[end] = log(310.0)
    @test gradient!(similar(z), z) ≈ ForwardDiff.gradient(f, z)
    for invalid in (0, -1, Inf, NaN, true, 0.001)
        @test_throws ArgumentError m10_problem(rows, net; immunity_days=invalid)
    end
end

@testset "Inner smoothing comparison retains the training reference" begin
    @test smoothing_choice([(smoothing=10, score=-1), (smoothing=1, score=-1)]) == 1
    @test ismissing(smoothing_choice([(smoothing=0, score=missing), (smoothing=1, score=-1)]))
    sites = [constructed_location(i; n=1830) for i in 1:3]
    training = m10_inputs(sites; through=Date(2016, 12, 31), rainfall=true)
    net = LocationNetwork(ClimateNetwork(2; rainfall=true))
    f = m10_problem(training.panel, net)
    z = 0.1 .* cos.(eachindex(f.slots))
    z[end] = log(200.0)
    fit = f.decode(z)
    response = training_response(fit.weights, first(f.panel).features)
    result = (; fit, reference=(; scale=training.reference, response.centre), loglikelihood=-f(z))
    score = tuning_logscore(f, result, sites)
    @test isfinite(score)
    for days in (200, 400)
        fixed = m10_problem(training.panel, net; immunity_days=days)
        fixed_result = (; result..., fit=fixed.decode(z[1:end-1]))
        fixed_score = tuning_logscore(fixed, fixed_result, sites)
        if days == 200
            @test score ≈ fixed_score
        else
            @test score != fixed_score
        end
    end
    # At the same waning, replacing two Japanese shapes changes only their NB2
    # contributions. The US region retains its state weights and PCR concentration.
    shapes = (; Symbol(sites[1].id) => 12.0, Symbol(sites[3].id) => 30.0)
    local_dispersion = (; result..., fit=(; fit..., shape=shapes))
    shape_difference = sum((1, 3)) do i
        full = m10_inputs(sites; rainfall=true)
        row = full.panel[i]
        curve = m10_surface(f, result; index=i)
        window = m10_weather_window(sites[i], row.days)
        effect = RSVSeasonality._apply_climate_reference(curve, window, result.reference)
        means, _ = local_predictions(row, [1], fit.locals[i], reshape(effect, 1, :);
                                     waning=-expm1(-1 / 200))
        sum(eachindex(row.weeks)) do j
            row.days[first(row.weeks[j])] < Date(2017, 1, 1) && return 0.0
            obs = row.observations[j]
            mean_cases = means[j] * obs.sites.network_sites
            observation_loglikelihood(obs, NB2(mean_cases, shapes[Symbol(row.id)])) -
                observation_loglikelihood(obs, NB2(mean_cases, fit.shape))
        end
    end
    @test tuning_logscore(f, local_dispersion, sites) - score ≈ shape_difference atol=1e-8
    @test_throws ArgumentError tuning_logscore(f, result, reverse(sites))
    sites[2].members[1].temperature_c[1500:1700] .+= 5
    @test m10_inputs(sites; through=Date(2016, 12, 31), rainfall=true).reference == training.reference
    @test tuning_logscore(f, result, sites) != score
    @test_throws ArgumentError tune_network(sites, :free; grid=(1, 1))
end

@testset "Location curvature and deterministic score order" begin
    rows = m10_inputs(constructed_location.(1:16); through=Date(2013, 2, 25)).panel
    f = m10_problem(rows, ClimateFormula(:linear))
    z = 0.05 .* cos.(eachindex(f.slots))
    z[end] = log(310.0)
    g! = optimizer_gradient(f, z)
    H = location_curvature(f, z, g!)
    direction = normalize(sin.(eachindex(z)))
    step = 1e-5 .* direction
    @test H * direction ≈ (g!(similar(z), z + step) - g!(similar(z), z - step)) / 2e-5 rtol=1e-5
    @test iszero(H[3:6, 7:10])
    @test map_location_scores(i -> i^2, rows, first(f.panel).features) == (1:16).^2
    @test polish_locations(f, (; z, gradient_maximum=0.0)).z == z
end

@testset "Resume optimisation when a Newton step has negative curvature" begin
    # One negative and one stiff positive direction at the starting point.
    loss(z) = (z[1]^2 - 1)^2 + 500(z[2] - z[1])^2
    gradient!(storage, point) = ForwardDiff.gradient!(storage, loss, point)
    z = [0.2, 0.2]
    H = Symmetric(ForwardDiff.hessian(loss, z))
    @test !isposdef(H)
    @test isnothing(newton_refinement(loss, (; z), gradient!, H))
    candidate, steps = curvature_restart(loss, z, gradient!, H)
    @test 0 < steps <= 500
    @test loss(candidate) < loss(z)
    @test maximum(abs, gradient!(similar(z), candidate)) <= TRAINING_GRADIENT_TOLERANCE
    @test abs.(candidate) ≈ ones(2) atol=1e-4
end

@testset "Preliminary fit uses the pilot subset and weekly observation units" begin
    function named_site(i, id)
        site = constructed_location(i; japan=Geo.is_japan(id))
        return M9FittingInputs.FittingLocation(id, site.country_code, id, "", "", site.dates,
            site.weeks, site.population, site.births, site.members, site.coverage)
    end
    sites = [named_site(i, id) for (i, id) in enumerate(IDS)]
    extra = constructed_location(5)
    bundle = M9FittingInputs.FittingBundle("synthetic", [extra; reverse(sites)])
    @test preliminary_locations(bundle) == sites
    @test_throws KeyError preliminary_locations(M9FittingInputs.FittingBundle("synthetic", [extra; sites[2:end]]))
    rows = m10_inputs(sites; through=Date(2013, 2, 25)).panel
    series = map(rows) do row
        effect = zeros(length(row.days))
        effect[first(row.weeks[1])] = 7log(1.1)
        p = (; row.id, expected=fill(7, length(row.weeks)), effect)
        @test_throws ArgumentError preliminary_series(row, (; p..., id="other"), row.id)
        preliminary_series(row, p, row.id)
    end
    for (i, s) in enumerate(series)
        scale = s.japan ? 1/40 : 100/140
        @test s.observed ≈ fill(3i * scale, 6)
        @test s.fitted ≈ fill(7 * scale, 6)
        @test first(s.climate) ≈ 1.1
        @test first(s.dates) == rows[i].days[11]
        @test count(==('M'), weekly_path(s.dates, s.fitted, Dates.value, identity)) == 2
    end
    svg = sprint(io -> preliminary_svg(io, series; synthetic=true))
    @test occursin("Synthetic example", svg)
    @test !occursin("Known multiplier", svg)
    @test !occursin("NaN", svg)
end
