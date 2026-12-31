using Test
include("m12_panel_fixture.jl")

function check_recovery_inputs(root)
    generated = recovery_fixture(root)
    directory = joinpath(root, "example-constant")
    (; rows, panel, metadata) = recovery_inputs(directory)
    @test metadata["reporting"] == "constant"
    @test metadata["generator"] == "warm_humid_peak"
    @test !hasproperty(first(panel), :truth)
    @test length.(getproperty.(rows, :weeks)) == [260, 260, 259, 260]
    @test all(r -> length(r.climate.reference_days) == 1826, rows)
    truth = [recovery_series(r, r.truth, r.true_expected) for r in rows]
    for (row, s, input) in zip(rows, truth, generated.inputs)
        @test row.truth == input.transmission.climate_effect
        expected = only(Sim.simulate_location(generated, input, [(; reporting=:constant)], [Xoshiro(1)]).surveillance)
        indices = [k for (k, w) in enumerate(input.loc.weeks)
                   if w.start_date >= Date(2013, 1, 1) && !ismissing(w.count)]
        @test row.true_expected == [expected.weekly[j].expected_count for j in indices]
        @test s.activity == row.true_expected ./ [input.loc.weeks[j].denominator for j in indices]
    end
    seasonal = recovery_inputs(joinpath(root, "example-seasonal")).rows
    @test all(i -> rows[i].true_expected != seasonal[i].true_expected, eachindex(rows))
    years = [y => (Dates.value(Date(y, 1, 1)):Dates.value(Date(y, 12, 31))) for y in 2013:2017]
    predictions = [(; r.id, effect=r.truth, expected=r.true_expected) for r in rows]
    exact = (; predictions, diagnostics=Dict("converged" => true))
    errors = recovery_errors(truth, panel, exact, years)
    @test length(errors) == 20
    @test all(e -> iszero(e.rmse), errors)
    @test count(e -> !ismissing(e.absolute_count_error), errors) == 11
    @test all(e -> ismissing(e.absolute_count_error) == (e.year in (2013, 2017) ||
              (e.id == "hhs1" && e.year == 2015)), errors)
    @test all(iszero, skipmissing([e.absolute_count_error for e in errors]))
    failed = recovery_errors(truth, panel, (; diagnostics=Dict("converged" => false)), years)
    @test length(failed) == 20 && all(e -> ismissing(e.rmse) && ismissing(e.absolute_count_error), failed)
    @test_throws KeyError with_generating_series(panel, root, "absent")

    # Both draws have the same calendar. Relabelling the constant-reporting
    # weeks as the seasonal draw must fail before a fit can start.
    mktempdir(root) do other
        manifest = TOML.parsefile(joinpath(directory, "manifest.toml"))
        manifest["simulation_id"] = "example-seasonal"
        Sim.write_toml(joinpath(other, "manifest.toml"), manifest)
        @test_throws "draw does not match simulation" recovery_inputs(other)
        manifest["data_kind"] = "empirical"
        Sim.write_toml(joinpath(other, "manifest.toml"), manifest)
        @test_throws "recovery requires a synthetic bundle" recovery_inputs(other)
    end
end

@testset "Pair each draw with its own generating climate and surveillance" begin
    if abspath(PROGRAM_FILE) == (@__FILE__) && !isempty(ARGS)
        check_recovery_inputs(mkdir(only(ARGS)))
    else
        mktempdir(check_recovery_inputs)
    end
end
