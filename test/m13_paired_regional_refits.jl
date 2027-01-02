module ClimateBoundTests
include("m13_climate_bounds.jl")
end

module TestPairedRegionalRefits

using Dates, Test, TOML, RSVSeasonality

include("../scripts/m10_synthetic.jl")
include("../scripts/m13_paired_regional_refits.jl")
const Refits = M13PairedRegionalRefits

mutable struct BlockChoices
    blocks::Vector{Int}
    next::Int
end

function Base.rand(rng::BlockChoices, choices::UnitRange{Int})
    block = rng.blocks[rng.next]
    rng.next += 1
    @test block in choices
    return block
end

function refit_test_panel()
    rows = monotonic_example(; locations=3, prefectures=2, through=Date(2013, 8, 18))
    ids = ("JP-02", "JP-03", "hhs2")
    return map(zip(rows, ids)) do (row, id)
        # The second prefecture has only the final short block. Retain the full
        # daily calendar. The first prefecture has a skipped native week.
        keep = id == "JP-03" ? (27:length(row.weeks)) :
            (id == "JP-02" ? setdiff(eachindex(row.weeks), [15]) : eachindex(row.weeks))
        (; row..., id, weeks=row.weeks[keep], observations=row.observations[keep],
           constants=row.constants[keep])
    end
end

@testset "Paired regional refits retain their calendars, endpoints and failures" begin
    rows = refit_test_panel()
    @test length(rows[1].weeks) == 31
    @test length(rows[2].weeks) == 6
    @test length(rows[3].weeks) == 32
    @test_throws ArgumentError Refits.regional_block_groups([(; rows[1]..., id="unknown")])
    @test_throws ArgumentError Refits.regional_block_groups([rows[1], rows[1]])

    mktempdir() do output
        strengths = joinpath(output, "strengths.toml")
        write(strengths, "[shared]\nfree = 0\nmonotonic = 10\n")
        @test_throws ArgumentError Refits.refit_settings(strengths)
        write(strengths, "[shared]\nfree = true\nvarying = 1\nmonotonic = 10\n")
        @test_throws ArgumentError Refits.refit_settings(strengths)
        write(strengths, "[shared]\nfree = 0\nvarying = 1\nmonotonic = 10\n")
        @test Refits.refit_settings(strengths)["draws"] == 100
        settings = Refits.refit_settings(strengths; draws=5)
        @test settings["starts"] == 8
        @test settings["initial_iterations"] == 500
        @test settings["block_weeks"] == 13
        settings["starts"] = 2

        # Draw 1 has a tie between directions. Draw 2 gives JP-03 zero
        # weighted weeks. Draw 3 has no selected model. Draw 4 favours the
        # decreasing direction on the penalised objective. Draw 5 has usable
        # shared and monotonic fits and a nonfinite varying fit.
        choices = BlockChoices([1, 1, 3, 2, 2, 3,
                                1, 2, 2, 1, 2, 3,
                                1, 2, 3, 1, 2, 3,
                                2, 3, 3, 1, 2, 3,
                                1, 3, 3, 1, 2, 3], 1)
        draw_by_multiplicity = Dict((2, 1) => 1, (1, 1) => 3, (0, 2) => 4, (1, 2) => 5)
        calls = NamedTuple[]
        function fake_fit(problem; starts, seed, iterations, initial, search_starts)
            surface = first(problem.panel).features.surface
            varying = surface isa LocationNetwork
            net = varying ? surface.network : surface
            weight = first(problem.panel).week_weights
            draw = draw_by_multiplicity[(first(weight), last(weight))]
            push!(calls, (; draw, problem, starts, seed, iterations, initial))
            z = first(initial)
            if draw == 3 && net.direction === :increasing
                exceptions = [DomainError(-1, "constructed numerical failure"), OverflowError("trial overflow")]
                fetch(Threads.@spawn throw(CompositeException(exceptions)))
            end
            score = if draw == 5 && varying
                NaN
            elseif draw == 4 && net.direction !== :decreasing
                -21.0
            else
                -20.0
            end
            likelihood = net.direction === :increasing ? -19.0 : -20.0
            decoded = problem.decode(z)
            fit = (; decoded..., z, score, iterations, gradient_maximum=1e-5)
            reference = Refits.training_response(fit.weights, first(problem.panel).features)
            diagnostics = Dict("converged" => draw != 3 || net.direction !== :free,
                               "gradient_maximum" => fit.gradient_maximum, "iterations" => iterations,
                               "bound_diagnostics" => [Dict("status" => "interior")])
            return (; fit, reference, diagnostics, runs=fill(fit, starts), loglikelihood=likelihood)
        end
        draws = Dict{String,Any}[]
        Refits.paired_regional_refits(rows, settings; rng=choices, fit_problem=fake_fit) do draw
            path = joinpath(output, "draw-$(draw["draw"]).toml")
            Refits.write_refit_record(path, draw)
            push!(draws, TOML.parsefile(path))
        end
        @test choices.next == 31
        @test getindex.(draws, "draw") == 1:5
        @test length(calls) == 15
        @test getindex.(draws, "status") == ["ok", "unusable", "unusable", "ok", "partial"]
        @test getindex.(draws, "selected_monotonic_direction") ==
            ["increasing", "unavailable", "unavailable", "decreasing", "increasing"]
        @test draws[1]["week_weights"]["JP-02"] == vcat(fill(2, 13), zeros(Int, 12), ones(Int, 6))
        @test draws[1]["week_weights"]["JP-03"] == ones(Int, 6)
        @test draws[1]["week_weights"]["hhs2"] == vcat(zeros(Int, 13), fill(2, 13), ones(Int, 6))
        @test all(iszero, draws[2]["week_weights"]["JP-03"])
        @test draws[2]["zero_weight_locations"] == ["JP-03"]
        @test draws[2]["failure"] == "zero_weight_location"
        @test draws[2]["fits"]["monotonic"]["increasing"]["status"] == "skipped"
        @test draws[3]["failure"] == "no_usable_selected_fit"
        @test draws[3]["fits"]["free"]["free"]["failure"] == "fit_checks_failed"
        @test draws[3]["fits"]["varying"]["free"]["status"] == "blocked"
        @test draws[3]["fits"]["varying"]["free"]["failure"] == "shared_fit_unavailable"
        @test draws[5]["fits"]["varying"]["free"]["failure"] == "nonfinite_fit"
        @test draws[3]["fits"]["monotonic"]["increasing"]["failure"] == "numerical_fit_error"
        @test occursin("constructed numerical failure", draws[3]["fits"]["monotonic"]["increasing"]["error"])
        @test draws[3]["fits"]["monotonic"]["decreasing"]["status"] == "ok"

        @test [call.starts for call in calls] == [2, 3, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 3, 2, 2]
        @test draws[1]["fits"]["varying"]["free"]["shared_warm_start"]
        @test draws[3]["fits"]["monotonic"]["increasing"]["attempted_starts"] == 2
        @test Refits.numerical_refit_error(CompositeException(
            [DomainError(-1), ErrorException("unexpected fitting error")])) === nothing
        @test Refits.numerical_refit_error(InterruptException()) === nothing
        @test Refits.numerical_refit_error(ArgumentError("invalid fitting data")) === nothing
        infeasible = ArgumentError("net exits on day 3 exceed the susceptible and recovered pools")
        @test Refits.numerical_refit_error(infeasible) === infeasible
        @test length(draws[1]["fits"]["varying"]["free"]["starts"]) == 3
        @test [first(call.problem.panel).features.smoothing for call in calls[1:4]] == [0, 1, 10, 10]
        for call in calls
            (; draw, problem) = call
            @test call.seed == settings["optimiser_seed"]
            @test call.iterations == 500
            @test problem.estimate_immunity
            @test problem.settings.l2_penalty == 0.1
            @test problem.settings.deviation_l2_penalty == (first(problem.panel).features.surface isa LocationNetwork ? 0.5 : 0)
            for (row, original) in zip(problem.panel, rows)
                @test row.days === original.days
                @test row.weeks === original.weeks
                @test row.observations === original.observations
                @test row.demo === original.demo
                @test row.climate === original.climate
                @test row.scale === original.scale
                @test row.week_weights == draws[draw]["week_weights"][row.id]
            end
        end

        common = calls[1].problem.nweights
        extra = calls[2].problem.nweights - common
        shared = calls[1].initial[1]
        local_start = calls[2].initial[1]
        @test local_start[1:common] == shared[1:common]
        @test all(iszero, local_start[common+1:common+extra])
        @test local_start[common+extra+1:end] == shared[common+1:end]

        for name in Refits.BUNDLE_INPUTS
            write(joinpath(output, name), "synthetic fixture for $name")
        end
        run = Refits.paired_regional_run_record(output, "synthetic", rows, settings, strengths, now(UTC))
        @test run["geographic_groups"] == Dict("tohoku" => ["JP-02", "JP-03"], "hhs_1_2" => ["hhs2"])
        @test run["locations"] == ["JP-02", "JP-03", "hhs2"]
        @test run["inputs_sha256"]["weekly.csv"] == Refits.digest(joinpath(output, "weekly.csv"))
        restored = Refits.recover_paired_regional_endpoint(rows, run, draws[1], :varying)
        @test restored.fit.weights ≈ calls[2].problem.decode(local_start).weights
        @test restored.waning == Refits.fitted_waning(restored.fit, restored.problem.settings.waning)
        @test restored.reference.centre == draws[1]["fits"]["varying"]["free"]["log_climate_centre"]
        @test all(row -> !hasproperty(row, :week_weights), restored.problem.panel)

        weighted_local = calls[2].problem
        settings_local = weighted_local.settings
        # Recompute the weighted likelihood from the unweighted prediction
        # path. Apply each penalty once, using its original weather and prior.
        weighted_ll = sum(zip(restored.problem.panel, restored.fit.locals, weighted_local.panel)) do (row, z, weighted_row)
            means, _ = Refits.fit_expected_reports(row, restored.fit.weights, z, restored.problem.offset;
                                                  restored.response, restored.waning)
            shape = Refits.training_location_shape(restored.fit.shape, row)
            return sum(zip(weighted_row.week_weights, row.observations, means, row.constants)) do (w, obs, mu, k)
                return w * Refits.training_logmass(obs, mu, k, shape, restored.fit.concentration)
            end
        end
        net_penalty = Refits.fit_penalty(restored.fit.weights, first(restored.problem.panel).features,
            settings_local.l2_penalty, settings_local.deviation_l2_penalty)
        prior = Refits.immunity_penalty(restored.fit.log_immunity_days)
        @test weighted_local(local_start) ≈ -weighted_ll + net_penalty + prior
        probe = copy(local_start)
        probe[end] += 0.17
        probe[common+1] = 0.2
        probe[common+extra] = 0.25
        direction = normalize(sin.(eachindex(probe)))
        gradient = Refits.optimizer_gradient(weighted_local, probe)(similar(probe), probe)
        step = 1e-5
        finite_difference = (weighted_local(probe + step * direction) -
                             weighted_local(probe - step * direction)) / (2step)
        @test dot(gradient, direction) ≈ finite_difference rtol=1e-5 atol=1e-5
        @test Refits.recover_paired_regional_endpoint(rows, run, draws[1], :monotonic).direction == :increasing
        @test Refits.recover_paired_regional_endpoint(rows, run, draws[3], :monotonic) === missing
        @test Refits.recover_paired_regional_endpoint(rows, run, draws[2], :free) === missing
        @test_throws ArgumentError Refits.recover_paired_regional_endpoint(reverse(rows), run, draws[1], :free)
        @test_throws ArgumentError Refits.recover_paired_regional_endpoint(calls[1].problem.panel, run, draws[1], :free)

        # Replace the run record atomically with a finished version.
        path = joinpath(output, "run.toml")
        Refits.write_refit_record(path, run)
        run["finished_at_utc"] = DateTime(2027, 1, 1)
        Refits.write_refit_record(path, run)
        @test TOML.parsefile(path)["week_starts"] == run["week_starts"]
        @test TOML.parsefile(path)["finished_at_utc"] == run["finished_at_utc"]
    end
end

# Keep the regional parameter decoding and diagnostics, with a controlled
# objective that fails at specified starts and has a known stationary point.
struct RefitStartFixture{P,F}
    problem::P
    loss::F
end
Base.getproperty(f::RefitStartFixture, name::Symbol) = getproperty(getfield(f, :problem), name)
(f::RefitStartFixture)(z) = getfield(f, :loss)(z)

@testset "Paired refits keep completed optimiser starts after a numerical error" begin
    row = only(monotonic_example(; locations=1, prefectures=1, through=Date(2013, 4, 30)))
    weighted = [(; row..., id="JP-02", week_weights=ones(Int, length(row.weeks)))]
    mktempdir() do output
        strengths = joinpath(output, "strengths.toml")
        write(strengths, "[shared]\nfree = 0\nvarying = 1\nmonotonic = 10\n")
        settings = Refits.refit_settings(strengths; draws=1)
        settings["starts"] = 2
        settings["initial_iterations"] = 5

        function controlled_fit(problem; initial, fail_both=false, nonfinite=false, unexpected=false, kwargs...)
            target = copy(last(initial))
            bad = copy(target)
            bad[1] -= 2
            second = copy(target)
            second[1] += fail_both ? -3 : 0.1
            function loss(z)
                if z[1] < target[1] - 1
                    unexpected && error("unexpected optimisation error")
                    nonfinite && return oftype(first(z), NaN)
                    throw(DomainError(z[1], "infeasible start"))
                end
                return sum(abs2, z .- target)
            end
            fixture = RefitStartFixture(problem, loss)
            return Refits.m10_fit(fixture; initial=[bad, second], kwargs...)
        end

        record = Refits.refit_candidate(controlled_fit, weighted, settings, :free, :free)
        @test record["status"] == "ok"
        @test record["converged"]
        @test record["attempted_starts"] == 2
        @test getindex.(record["starts"], "status") == ["failed", "completed"]
        @test occursin("infeasible start", record["starts"][1]["error"])
        @test record["starts"][2]["objective"] ≈ 0 atol=1e-12
        @test record["gradient_maximum"] <= Refits.TRAINING_GRADIENT_TOLERANCE
        @test all(isfinite, record["coordinates"])
        path = joinpath(output, "candidate.toml")
        Refits.write_refit_record(path, record)
        @test TOML.parsefile(path)["starts"] == record["starts"]

        nonfinite_start(problem; kwargs...) = controlled_fit(problem; nonfinite=true, kwargs...)
        finite = Refits.refit_candidate(nonfinite_start, weighted, settings, :free, :free)
        @test finite["status"] == "ok"
        @test getindex.(finite["starts"], "status") == ["failed", "completed"]
        @test occursin("nonfinite start objective", finite["starts"][1]["error"])
        @test finite["coordinates"] == record["coordinates"]

        both_fail(problem; kwargs...) = controlled_fit(problem; fail_both=true, kwargs...)
        failed = Refits.refit_candidate(both_fail, weighted, settings, :free, :free)
        @test failed["status"] == "unusable"
        @test failed["failure"] == "numerical_fit_error"
        @test getindex.(failed["starts"], "status") == ["failed", "failed"]
        @test failed["starts"][1]["error"] != failed["starts"][2]["error"]

        unexpected_error(problem; kwargs...) = controlled_fit(problem; unexpected=true, kwargs...)
        @test_throws CompositeException Refits.refit_candidate(unexpected_error, weighted, settings, :free, :free)
    end
end

end # module

include("m13_outbreak_interpretation.jl")
include("m13_outbreak_interpretation_fits.jl")
include("m13_figure_two.jl")
