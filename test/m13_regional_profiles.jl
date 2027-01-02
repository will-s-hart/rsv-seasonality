module TestRegionalProfiles

using Test
include("../scripts/m10_synthetic.jl")
include("../scripts/m13_regional_profiles.jl")
const Profiles = M13RegionalProfiles
const Fitter = Profiles.M13PairedRegionalRefits

@testset "Regional profiles refit on a common calendar" begin
    rows = monotonic_example(; locations=2, prefectures=1, through=Date(2013, 4, 28))
    mktempdir() do output
        strengths = joinpath(output, "strengths.toml")
        write(strengths, "[shared]\nfree = 1\nvarying = 10\nmonotonic = 10\n")
        settings = Profiles.refit_settings(strengths)
        config = Dict("locations" => Dict(rows[1].id => Dict("opening_susceptible_fraction" => [0.85]),
                                         rows[2].id => Dict("reporting_coefficient" => [0.03])))
        grids = Profiles.profile_grids(config, rows)
        @test grids.days == [200, 300, 400]
        @test_throws ArgumentError Profiles.profile_grids(merge(config, Dict("immunity_days" => [200, 400])), rows)
        @test_throws ArgumentError Profiles.profile_grids(Dict("locations" => Dict("unknown" => Dict())), rows)
        @test_throws ArgumentError Profiles.profile_grids(
            Dict("locations" => Dict(rows[1].id => Dict("reporting_coefficient" => [true]))), rows)

        grids = Profiles.profile_grids(merge(config, Dict("immunity_days" => [200, 300, 400, 425])), rows)
        calls = NamedTuple[]
        function mock_fit(problem; initial, iterations, search_starts)
            varying = first(problem.panel).features.surface isa LocationNetwork
            days = problem.estimate_immunity ? nothing : -inv(log1p(-problem.settings.waning))
            push!(calls, (; varying, days, problem, initial))
            !varying && !isnothing(days) && isapprox(days, 200) &&
                throw(DomainError(days, "constructed failure at 200 days"))
            z = copy(first(initial))
            # Give the fixed-duration endpoints coordinates distinct from the free fit.
            isnothing(days) || (z[1] += days / 10_000)
            gradient_maximum = varying && !isnothing(days) && isapprox(days, 400) ? 0.01 : 1e-5
            fit = (; problem.decode(z)..., z, score=-problem(z), iterations, gradient_maximum)
            response = Fitter.training_response(fit.weights, first(problem.panel).features)
            predictions = map(problem.panel) do row
                (; row.id, effect=Fitter.m10_effect(view(fit.weights, row.weights), row.features, response),
                   expected=ones(length(row.weeks)))
            end
            bounds = Fitter.training_bound_diagnostics(problem.panel, fit,
                training_local_lower_bounds(M10_REPRODUCTION_NUMBER_FLOOR);
                waning=fitted_waning(fit, problem.settings.waning))
            diagnostics = Dict("bound_diagnostics" => bounds, "converged" => false,
                               "gradient_maximum" => gradient_maximum)
            return (; fit, predictions, diagnostics, runs=[fit],
                    loglikelihood=sum(Fitter.training_scores(problem.panel, fit, problem.offset, problem.settings.waning)))
        end

        diagnostics = Profiles.write_regional_profile_tables(output, rows, grids, settings; fit_problem=mock_fit)
        summaries = plain_csv(read(joinpath(output, "profiles.csv"), String))
        @test length(summaries) == 14
        @test [length(c.initial) for c in calls] == [8, 9, 9, 10, 9, 10, 9, 10, 9, 9, 9, 10, 9, 10]
        @test [first(c.problem.panel).features.smoothing for c in calls] == repeat([1, 10], 7)
        # At 425 days, the nearest qualified fits are shared at 400 and varying at 300.
        @test calls[7].days ≈ calls[8].days ≈ 425
        @test calls[7].initial[9] == diagnostics[5]["coordinates"]
        @test calls[8].initial[9] == diagnostics[4]["coordinates"]
        @test all(c -> getproperty.(c.problem.panel, :weeks) == getproperty.(rows, :weeks), calls)
        @test all(c -> !any(r -> hasproperty(r, :week_weights), c.problem.panel), calls)
        opening_call, reporting_call = 11, 13
        @test calls[opening_call].problem.estimate_immunity
        for (i, target, decode_parameter, value) in ((opening_call, 1, opening_susceptible_fraction, 0.85),
                                                     (reporting_call, 2, p -> exp(last(p)), 0.03))
            shared = calls[i]
            varying = calls[i+1]
            x = first(shared.initial)
            @test length(x) == length(shared.problem.slots)
            @test length(x) == length(first(calls[1].initial)) - 1
            @test shared.problem.decode(x .+ 0.1).locals[target][3] != shared.problem.decode(x).locals[target][3]
            @test decode_parameter(shared.problem.decode(x .+ 0.1).locals[target]) ≈ value
            @test decode_parameter(varying.problem.decode(last(varying.initial)).locals[target]) ≈ value
            @test varying.problem.decode(last(varying.initial)).locals ≈ shared.problem.decode(x).locals
            gradient = Fitter.optimizer_gradient(shared.problem, x)(similar(x), x)
            numerical = map(eachindex(x)) do k
                e = zeros(length(x))
                e[k] = 1e-5
                (shared.problem(x + e) - shared.problem(x - e)) / (2e[k])
            end
            @test gradient ≈ numerical rtol=1e-5 atol=5e-5
            @test all(d -> (get(d, "location_id", ""), d["parameter"]) !=
                (rows[target].id, i == opening_call ? "opening_fraction" : "log_reporting_scale"),
                diagnostics[i]["bound_diagnostics"])
        end
        opening = calls[opening_call]
        fitted_opening = opening.problem.decode(first(opening.initial)).locals[1]
        @test LOCAL_LOWER[2] <= fitted_opening[2] <= LOCAL_UPPER[2]
        hi = last(Profiles.profile_history_bounds(0.85))
        @test hi < LOCAL_UPPER[3]
        opening_bounds = diagnostics[opening_call]["bound_diagnostics"]
        history = only(d for d in opening_bounds if get(d, "location_id", "") == rows[1].id &&
                       d["parameter"] == "log_prehistory_rate")
        @test history["relative_position"] ≈ (fitted_opening[3] - LOCAL_LOWER[3]) / (hi - LOCAL_LOWER[3])

        fixed = only(r for r in summaries if r["model"] == "varying" && r["fixed_value"] == "200")
        @test parse(Float64, fixed["immunity_penalty"]) ≈ immunity_penalty(log(200))
        call = calls[10]
        @test parse(Float64, fixed["penalised_log_likelihood"]) ≈ -call.problem(diagnostics[10]["coordinates"]) - immunity_penalty(log(200))
        @test fixed["log_likelihood"] != fixed["penalised_log_likelihood"]
        failed = only(r for r in summaries if r["model"] == "free" && r["fixed_value"] == "200")
        @test failed["status"] == "numerical_fit_failure"
        @test isempty(failed["log_likelihood"])
        failed_gradient = only(r for r in summaries if r["model"] == "varying" && r["fixed_value"] == "400")
        @test failed_gradient["status"] == "fit_checks_failed"
        @test !isempty(failed_gradient["log_likelihood"])
        @test isempty(failed_gradient["log_likelihood_change_from_free"])

        daily = plain_csv(read(joinpath(output, "climate.csv"), String))
        weeks = plain_csv(read(joinpath(output, "weekly.csv"), String))
        @test length(daily) == 14 * sum(r -> length(r.climate.reference_days), rows)
        @test length(weeks) == 14 * sum(r -> length(r.weeks), rows)
        @test all(r -> r["status"] == "ok" || isempty(r["centred_log_climate_effect"]), daily)
        @test all(r -> r["status"] == "ok" || isempty(r["fitted_mean"]), weeks)
        baseline = [r for r in daily if r["model"] == "varying" && r["parameter"] == "unconstrained"]
        shifted = [r for r in daily if r["model"] == "varying" && r["fixed_value"] == "200"]
        @test [(r["location_id"], r["date"]) for r in shifted] == [(r["location_id"], r["date"]) for r in baseline]
        @test all(zip(baseline, shifted)) do (base, fixed)
            number(r, column) = parse(Float64, r[column])
            number(fixed, "log_climate_effect_change_from_free") ≈
                number(fixed, "centred_log_climate_effect") - number(base, "centred_log_climate_effect")
        end
        # The raw coefficient check takes a likelihood derivative on the
        # fitted scale, near the guard where qualification can change.
        problem = calls[1].problem
        z = copy(first(calls[1].initial))
        z[1] = CLIMATE_GUARD - 0.01
        bound = only(Fitter.climate_bound_diagnostics(problem, problem.decode(z)))
        direction = zeros(length(z))
        direction[1] = 1e-4
        likelihood(x) = sum(Fitter.training_scores(problem.panel, problem.decode(x),
                                                  problem.offset, problem.settings.waning))
        @test bound["flagged"] && bound["bound"] == "upper"
        @test bound["log_likelihood_derivative"] ≈
            (likelihood(z + direction) - likelihood(z - direction)) / (2direction[1]) atol=1e-6
        # The diagnostics are written to the reproducible run record.
        @test length(TOML.parse(sprint(io -> TOML.print(io, Dict("fits" => diagnostics))))["fits"]) == 14
    end
end

module ProfileBundleFixture
include("m12_panel_fixture.jl")
end

@testset "Regional profile command reads only the M9 fitting bundle" begin
    mktempdir() do root
        ProfileBundleFixture.recovery_fixture(root; draws=[(; simulation_id="profile-input",
            reporting=:constant, seed=2027010205)])
        strengths = joinpath(root, "strengths.toml")
        grid = joinpath(root, "grid.toml")
        output = joinpath(root, "profiles")
        write(strengths, "[shared]\nfree = 1\nvarying = 10\n")
        write(grid, "[locations.JP-01]\nopening_susceptible_fraction = [0.60]\n")
        function unavailable(problem; kwargs...)
            @test all(r -> last(r.days) == Date(2017, 12, 31), problem.panel)
            @test length.(getproperty.(problem.panel, :weeks)) == [260, 260, 259, 260]
            throw(DomainError(nothing, "constructed failed fit"))
        end
        bundle = joinpath(root, "profile-input")
        @test Profiles.run_regional_profiles(bundle, strengths, grid, output; fit_problem=unavailable) == output
        @test_throws ArgumentError Profiles.run_regional_profiles(bundle, strengths, grid, output;
                                                                 fit_problem=unavailable)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["synthetic"]
        @test record["settings"]["smoothing"] == Dict("free" => 1, "varying" => 10)
        @test record["inputs_sha256"]["profile_grids"] == digest(grid)
        @test length(record["fits"]) == 10
        @test all(f -> f["status"] == "numerical_fit_failure", record["fits"])
    end
end

end # module
