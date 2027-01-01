using Test
include("../scripts/m10_synthetic.jl")
include("../scripts/m13_regional_alternatives.jl")

function comparator_difference(f, point)
    return map(eachindex(point)) do i
        step = zeros(length(point))
        step[i] = 1e-5
        (f(point + step) - f(point - step)) / 2e-5
    end
end

rows = monotonic_example(; through=Date(2013, 3, 31))
keep = setdiff(eachindex(first(rows).weeks), [3])
rows[1] = (; first(rows)..., weeks=rows[1].weeks[keep], observations=rows[1].observations[keep],
    constants=rows[1].constants[keep], true_expected=rows[1].true_expected[keep])

@testset "Regional renewal alternatives use the same immunity and native weeks" begin
    for ((variant, _), size) in zip(REGIONAL_RENEWAL_ALTERNATIVES, (0, 8, 4, 16))
        problem = m10_renewal_problem(training_fit_panel(rows, variant))
        @test problem.nweights == size
        @test problem.estimate_immunity && problem.offset
        start = only(m10_initial_points(problem; starts=1))
        @test last(start) == log(IMMUNITY_PRIOR_MEDIAN_DAYS)
        gradient = optimizer_gradient(problem, start)(similar(start), start)
        @test gradient ≈ comparator_difference(problem, start) atol=1e-5 rtol=1e-5
        start[end] += 0.1
        fit = problem.decode(start)
        @test fit.shape ≈ 15
        @test fit.concentration ≈ 350
        @test fitted_waning(fit, problem.settings.waning) ≈ -expm1(-exp(-last(start)))
        scores = regional_renewal_scores(problem, fit)
        @test Set(keys(scores)) == Set(regional_week_keys(rows))
        @test sum(values(scores)) ≈ -problem(start) + immunity_penalty(last(start)) atol=1e-8
    end
end

@testset "Calendar gradients include each location and shared country dispersion" begin
    for country in ("JP", "US")
        panel = map(filter(row -> row.country_code == country, rows)) do row
            basis = [calendar_basis(row.days[first(week)]) for week in row.weeks]
            (; row.id, basis, row.observations, row.constants)
        end
        f = CalendarObjective(panel)
        start = last(calendar_initial_points(panel, country == "JP" ? 15.0 : 350.0; starts=2))
        gradient = optimizer_gradient(f, start)(similar(start), start)
        @test gradient ≈ ForwardDiff.gradient(f, start) atol=1e-7 rtol=1e-7
        @test gradient ≈ comparator_difference(f, start) atol=1e-5 rtol=1e-5
    end
end

@testset "Figure 5 requires all eligible complete native weeks" begin
    problem = m10_problem(rows, ClimateNetwork(2; direction=:increasing))
    z = only(m10_starts(problem; starts=1))
    mock = (fit=(; problem.decode(z)..., score=-problem(z)), diagnostics=Dict("converged" => true))
    reference = regional_monotonic_scores(problem, mock)
    @test isempty(regional_monotonic_scores(problem, missing))
    @test isempty(regional_monotonic_scores(problem, (; mock..., diagnostics=Dict("converged" => false))))
    native = regional_week_keys(rows)
    @test dayofweek(native[1][2]) == 1
    @test dayofweek(first(key[2] for key in native if key[1] == rows[3].id)) == 7
    alternative = Dict(reverse([key => reference[key] + 0.5 for key in native]))
    gained = regional_alternative_gain(rows, reference, alternative)
    @test gained.gain ≈ length(native) / 2
    @test gained.status == "available"
    @test gained.coverage["JP"]["paired_weeks"] == length(rows[1].weeks) + length(rows[2].weeks)
    alternative[first(native)] = -Inf
    partial = regional_alternative_gain(rows, reference, alternative)
    @test ismissing(partial.gain) && partial.status == "unavailable"
    @test partial.coverage["JP"]["paired_weeks"] == gained.coverage["JP"]["paired_weeks"] - 1
    @test partial.coverage["US"] == gained.coverage["US"]
    @test ismissing(regional_alternative_gain(rows, empty(reference), alternative).gain)
    id, start, stop = first(native)
    @test_throws ArgumentError regional_alternative_gain(rows, reference,
        merge(alternative, Dict((id, start + Day(1), stop + Day(1)) => -1.0)))

    mktempdir() do output
        reference_path = joinpath(output, "reference.csv")
        write_regional_reference_scores(reference_path, problem, mock)
        @test read_regional_reference_scores(reference_path, rows) == reference
        @test read_regional_reference_scores(reference_path, reverse(rows)) == reference
        different = copy(rows)
        site = rows[1]
        observations = copy(site.observations)
        obs = first(observations)
        observations[1] = JapanObservation(obs.cases + 1, obs.sites)
        different[1] = (; site..., observations)
        @test_throws ArgumentError read_regional_reference_scores(reference_path, different)
        write_regional_reference_scores(reference_path, problem, missing)
        @test all(ismissing, values(read_regional_reference_scores(reference_path, rows)))
        fits = Dict(variant => (; scores=alternative) for (variant, _) in REGIONAL_ALTERNATIVES)
        comparisons = Dict(variant => variant == "no_climate" ? partial : gained
                           for (variant, _) in REGIONAL_ALTERNATIVES)
        write_regional_alternative_tables(output, rows, fits, comparisons)
        alternatives = readlines(joinpath(output, "alternative-scores.csv"))
        @test length(alternatives) == 6
        @test alternatives[1] == "model,gain"
        @test alternatives[5] == "\"Annual and six-monthly, local\","
        weekly = plain_csv(read(joinpath(output, "weekly-scores.csv"), String))
        @test length(weekly) == 5 * length(native)
        @test count(row -> isempty(row["log_mass"]), weekly) == 5
    end
end

@testset "Numerical failures leave unavailable scores" begin
    failed = regional_fit_or_unavailable() do
        fetch(Threads.@spawn throw(DomainError(0)))
    end
    @test isempty(failed.scores)
    @test !failed.diagnostics["converged"]
    @test regional_numerical_fit_failure(CompositeException([DomainError(0), OverflowError("trial overflow")]))
    mixed = CompositeException([DomainError(0), InterruptException()])
    @test_throws CompositeException regional_fit_or_unavailable(() -> throw(mixed))
    @test_throws ArgumentError regional_fit_or_unavailable(() -> throw(ArgumentError("bad configuration")))
end
