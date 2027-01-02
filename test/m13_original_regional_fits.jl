module TestOriginalRegionalFits

using Dates, Test, TOML, RSVSeasonality
include("../scripts/m13_original_regional_fits.jl")
include("../scripts/m13_figure_five.jl")
const O = M13OriginalRegionalFits
const R = O.R
module Fixture
include("m12_panel_fixture.jl")
end

const STRENGTHS = """
[shared]
free = 0
varying = 1
monotonic = 10
[rainfall]
free = 10
monotonic = 100
[japan_baseline_change]
free = 1
varying = 100
monotonic = 0
[shared_8]
free = 100
monotonic = 1
[rainfall_8]
free = 0
monotonic = 10
[japan_baseline_change_8]
free = 10
monotonic = 100
"""

# Use real parameter decoding, weather, calendars and weekly prediction.
# Construct the optimiser endpoints, likelihoods and qualification flags.
function constructed_fit(problem; initial, starts, iterations, seed, qualified=true, kwargs...)
    features = first(problem.panel).features
    varying = features.surface isa LocationNetwork
    net = varying ? features.surface.network : features.surface
    @test problem.estimate_immunity
    @test starts == length(initial) == 8 + varying
    @test iterations == 500 && seed == R.SEED
    @test all(row -> !hasproperty(row, :week_weights), problem.panel)
    @test all(row -> length(row.scale) == 2 + net.rainfall, problem.panel)
    z = copy(first(initial))
    if !varying
        z[end] = log(270.0)
        # Distinct nonzero baseline changes must survive the extra local start.
        if !isnothing(features.change)
            z[problem.nweights-1:problem.nweights] = [0.07, -0.03]
        end
    else
        @test z[end] == log(270.0)
        common = climate_parameters(net)
        @test all(iszero, z[common+1:common+net.units+length(problem.panel)])
        if !isnothing(features.change)
            @test z[problem.nweights-1:problem.nweights] == [0.07, -0.03]
        end
    end
    # Increasing has the better raw likelihood, decreasing the better objective.
    score = net.direction == :increasing ? -22.0 : -21.0
    loglikelihood = net.direction == :increasing ? -18.0 : -19.0
    fit = (; problem.decode(z)..., score, z, iterations, gradient_maximum=1e-6)
    response = R.training_response(fit.weights, features)
    return (; fit, reference=(; response.centre), loglikelihood, runs=fill(fit, starts),
            diagnostics=Dict("converged" => qualified))
end

function example(root)
    Fixture.recovery_fixture(root)
    bundle_dir = joinpath(root, "example-constant")
    strengths = joinpath(root, "strengths.toml")
    write(strengths, STRENGTHS)
    output = joinpath(root, "original")
    O.run_original_fits(bundle_dir, strengths, output; fit_problem=constructed_fit)
    @test_throws ArgumentError O.run_original_fits(bundle_dir, strengths, output)
    @test_throws ArgumentError O.run_original_fits(bundle_dir, strengths, output; configuration="unknown")
    settings = TOML.parse(STRENGTHS)
    @test Set(readdir(output)) == keys(settings)
    scored = Dict()
    for name in sort!(collect(keys(settings)))
        fits = O.load_original_fits(bundle_dir, joinpath(output, name))
        (; run, original, rows) = fits
        @test run["synthetic"] && run["original_weeks"]
        @test run["settings"]["configuration"] == name
        @test run["settings"]["smoothing"] == settings[name]
        @test original["draw"] == 0
        @test run["status"] == original["status"] == "ok"
        @test original["selected_monotonic_direction"] == "decreasing"
        @test fits.monotonic.direction == :decreasing
        @test fits.monotonic.result.loglikelihood == -19
        @test all(row -> original["week_weights"][row.id] == ones(Int, length(row.weeks)), rows)
        @test length.(getproperty.(rows, :weeks)) == [260, 260, 259, 260]
        @test all(row -> last(row.days) == Date(2017, 12, 31), rows)
        @test keys(original["fits"]) == keys(settings[name])
        @test ismissing(fits.varying) == !haskey(settings[name], "varying")
        for model in keys(settings[name])
            selected = getproperty(fits, Symbol(model))
            problem = selected.problem
            row = first(problem.panel)
            net = model == "varying" ? row.features.surface.network : row.features.surface
            @test net.units == (endswith(name, "_8") ? 8 : 4)
            @test net.rainfall == startswith(name, "rainfall")
            @test row.features.smoothing == settings[name][model]
            @test problem.settings.l2_penalty == 0.1
            @test problem.settings.deviation_l2_penalty == (model == "varying" ? 0.5 : 0.0)
            @test all(r -> r.features.change ==
                (startswith(name, "japan") ? R.m10_change_day(r) : nothing), problem.panel)
            @test selected.result.waning ≈ -expm1(-1/270)
        end
        pair = O.figure_five_pair(fits)
        @test length(pair.unconstrained) == length(pair.monotonic) == 1039
        @test keys(pair.unconstrained) == keys(pair.monotonic)
        @test all(isfinite, values(pair.unconstrained))
        @test isfinite(pair.climate.surface(map(_ -> 0.0, pair.climate.scale)))
        if !ismissing(fits.varying)
            # A local model at its extra start reproduces the shared predictions.
            by_location = O.figure_five_weekly_masses(fits.varying.problem, fits.varying.result)
            @test all(k -> by_location[k] ≈ pair.unconstrained[k], keys(by_location))
        end
        endswith(name, "_8") || (scored[name] = pair)
    end

    bundle = R.read_m9_bundle(bundle_dir)
    locations = R.available_locations(bundle)
    coverage = map(locations) do site
        weeks = Dict(k => !ismissing(obs) for (k, obs) in R.geographic_observations(site))
        (; site.id, site.country_code, weeks)
    end
    weather = R.m10_inputs(locations; rainfall=true)
    common = (; rows=[row.climate for row in weather.panel], scale=weather.reference)
    summary = M13FigureFive.figure_five_summary(coverage, scored, Dict(), common)
    @test all(s -> sum(r -> r.paired_weeks, s.interpretation.scores) == 1039, summary.summaries)

    # Missing rain excludes a site only from the rainfall sensitivity.
    # Keep all four sites in the independent Figure 5 surveillance calendar.
    incomplete = joinpath(root, "missing-rain")
    cp(bundle_dir, incomplete)
    daily = joinpath(incomplete, "weather_daily.csv")
    coverage_path = joinpath(incomplete, "coverage.csv")
    write(daily, replace(read(daily, String),
        r"(?m)^(JP-01,2013-01-01,[^,]+,[^,]+,)[^\n]+" => s"\1"))
    write(coverage_path, replace(read(coverage_path, String),
        "JP-01,261,261,0,0,0," => "JP-01,261,261,0,0,1,"))
    manifest = TOML.parsefile(joinpath(incomplete, "manifest.toml"))
    for path in (daily, coverage_path)
        manifest["files"][basename(path)] = R.digest(path)
    end
    R.write_refit_record(joinpath(incomplete, "manifest.toml"), manifest)
    @test length(O.original_panel(R.read_m9_bundle(incomplete), false).rows) == 4
    subset = joinpath(root, "subset")
    O.run_original_fits(incomplete, strengths, subset; configuration="rainfall", fit_problem=constructed_fit)
    @test readdir(subset) == ["rainfall"]
    restricted = O.load_original_fits(incomplete, joinpath(subset, "rainfall"))
    @test restricted.run["excluded_locations"] == Dict("JP-01" => "incomplete_rainfall")
    pair = O.figure_five_pair(restricted)
    @test length(pair.unconstrained) == length(pair.monotonic) == 779
    scores = M13FigureFive.score_locations(M13FigureFive.planned_weeks(coverage),
                                           pair.unconstrained, pair.monotonic)
    gap = only(filter(s -> s.id == "JP-01", scores))
    @test gap.observed_weeks == 260 && gap.paired_weeks == 0 && !gap.complete_comparison

    # No borrowing across widths, models or configurations. Fail one
    # direction while retaining the other direction's start diagnostics.
    partial = joinpath(root, "partial")
    strengths = joinpath(root, "partial.toml")
    write(strengths, """
        [shared]
        varying = 1
        monotonic = 10
        [rainfall]
        free = 0
        monotonic = 1
        [japan_baseline_change]
        free = 100
        [shared_8]
        free = 1
        monotonic = 10
        """)
    function fail_direction(problem; kwargs...)
        network = first(problem.panel).features.surface
        network.rainfall && network.direction == :increasing && throw(DomainError(1))
        return constructed_fit(problem; qualified=network.units != 8 || network.direction != :free, kwargs...)
    end
    O.run_original_fits(bundle_dir, strengths, partial; fit_problem=fail_direction)
    restore(name) = O.load_original_fits(bundle_dir, joinpath(partial, name))
    shared = restore("shared")
    @test shared.original["fits"]["free"]["free"]["failure"] == "unresolved_smoothing"
    @test shared.original["fits"]["varying"]["free"]["failure"] == "shared_fit_unavailable"
    @test ismissing(shared.free) && ismissing(shared.varying)
    @test ismissing(O.figure_five_pair(shared).climate)
    @test length(O.figure_five_pair(shared).monotonic) == 1039
    rain = restore("rainfall")
    @test rain.original["status"] == "partial"
    @test rain.original["fits"]["monotonic"]["increasing"]["failure"] == "numerical_fit_error"
    @test rain.original["fits"]["monotonic"]["decreasing"]["status"] == "ok"
    @test ismissing(rain.monotonic) && ismissing(O.figure_five_pair(rain).monotonic)
    @test length(O.figure_five_pair(rain).unconstrained) == 1039
    step = restore("japan_baseline_change")
    @test !ismissing(step.free) && ismissing(step.varying) && ismissing(step.monotonic)
    @test step.original["fits"]["varying"]["free"]["failure"] == "unresolved_smoothing"
    wide = restore("shared_8")
    @test wide.original["fits"]["free"]["free"]["failure"] == "fit_checks_failed"
    @test ismissing(wide.free) && !ismissing(wide.monotonic)
    @test restore("rainfall_8").original["status"] == "unusable"

    strengths = joinpath(root, "bad.toml")
    write(strengths, "[shared]\nfree = 0.1\n")
    @test_throws ArgumentError O.run_original_fits(bundle_dir, strengths, joinpath(root, "bad"))
    # A changed bundle must not be used to compute masses for a saved fit.
    @test_throws ArgumentError O.load_original_fits(joinpath(root, "example-seasonal"),
                                                   joinpath(partial, "shared"))
end

@testset "Original regional fits on synthetic surveillance" begin
    if isempty(ARGS)
        mktempdir(example)
    else
        example(mkpath(only(ARGS)))
    end
end

end # module
