module TestFigureTwo

using Dates, Test, TOML, RSVSeasonality
include("../scripts/m13_figure_two.jl")
const F = FigureTwo
const R = F.R

module Fixture
include("m12_panel_fixture.jl")
end

# Construct endpoints in the fitter's coordinates. No optimiser or study draws.
function mock_fit(panel, generator, model, delta=0.0; score=-100.0, status="ok")
    units = model == :larger ? 8 : 4
    w = zeros(4units)
    if model in (:increasing, :decreasing)
        w[[1, units+1, 3units+1]] = [0.67, 0.82, 0.36 + delta]
    else
        w[1:2] = [0.55, 0.50]
        w[units+1:units+2] = [0.85, 0.75]
        w[2units+1:2units+2] = [-1.1, 1.1]
        w[3units+1:3units+2] = [0.14 + delta, -0.11 + delta]
        model == :larger && (w[[5, units+5, 3units+5]] = [0.6, -0.3, 0.035])
        model == :varying && append!(w, [0.6, -0.3, 0, 0, 0.55, -0.4, -0.5, 0.3])
    end
    for (row, input) in zip(panel, generator.inputs)
        pars = generator.country[row.country_code]
        append!(w, R.encode_local([pars.log_baseline, pars.susceptible_fraction,
            log(pars.prehistory_fraction), log(input.rate)], R.training_local_lower_bounds(0.5)))
    end
    append!(w, [0, 0, log(300)])
    return Dict{String,Any}("coordinates" => w, "status" => status, "weighted_log_likelihood" => score)
end

function mock_inputs(root)
    generated = Fixture.recovery_fixture(root)
    bundle = joinpath(root, "example-constant")
    panel = R.m10_inputs(R.available_locations(R.read_m9_bundle(bundle))).panel
    strengths = joinpath(root, "strengths.toml")
    write(strengths, "[shared]\nfree = 1\nmonotonic = 10\nvarying = 1\n")
    settings = R.refit_settings(strengths; draws=6)
    run = R.paired_regional_run_record(bundle, "synthetic", panel, settings, strengths, now(UTC))
    refits = mkdir(joinpath(root, "refits"))
    directory = mkdir(joinpath(refits, "draws"))
    R.write_refit_record(joinpath(refits, "run.toml"), run)
    function record(n, delta)
        fit(m) = mock_fit(panel, generated, m, delta)
        fits = Dict("free" => Dict("free" => fit(:free)), "varying" => Dict("free" => fit(:varying)),
                    "monotonic" => Dict("increasing" => fit(:increasing), "decreasing" => fit(:decreasing)))
        n == 4 && (fits["varying"]["free"]["status"] = "unusable")
        n == 5 && (fits["monotonic"]["increasing"]["status"] = "unusable")
        direction = n == 5 ? "unavailable" : n == 2 ? "increasing" : "decreasing"
        return Dict("draw" => n, "fits" => fits, "selected_monotonic_direction" => direction,
                    "week_weights" => Dict(r.id => ones(Int, length(r.weeks)) for r in panel))
    end
    # Five recorded draws, one missing. Include two different partial failures.
    draws = [record(n, delta) for (n, delta) in enumerate((-0.04, 0.02, 0.0, 0.04, -0.02))]
    for d in draws
        R.write_refit_record(joinpath(directory, "draw-00$(d["draw"]).toml"), d)
    end
    function alternatives(m)
        [mock_fit(panel, generated, m, delta; score, status) for (delta, score, status) in
            ((0.06, -100.0, "ok"), (-0.06, -101.92, "ok"), (0.1, -101.93, "ok"), (0.15, -98.0, "unusable"))]
    end
    main = record(0, 0.0)
    original = F.original_record(run, main, mock_fit(panel, generated, :larger),
                                 alternatives(:free), alternatives(:varying))
    original["mock"] = true
    originals = joinpath(root, "originals.toml")
    R.write_refit_record(originals, original)
    return (; run, original, originals, refits, bundle, panel, draws)
end

function check_figure(root)
    (; run, original, originals, refits, bundle, panel, draws) = mock_inputs(root)
    out = joinpath(root, "figure")
    data = F.export_figure(bundle, originals, refits, "JP-01", "hhs1", out)
    @test data.usable == Dict("free" => 5, "varying" => 4, "monotonic" => 4)
    @test data.planned == 6
    @test unique(r.start for r in data.curves) == [1, 2]
    @test length(data.curves) == 2 * 2 * (260 + 259)
    @test length(data.weekly) == 4 * (260 + 259)
    us = filter(r -> r.location_id == "hhs1" && r.series == F.NAMES.free, data.weekly)
    path(band) = sprint(io -> F.time_path(io, us, Dates.value, identity, :activity, "black"; band))
    @test count("<polyline", path(nothing)) == 2
    @test count("<polygon", path((:lower, :upper))) == 2
    @test length(data.support) == 4 * 3 * 24
    @test all(r -> r.temperature_c != 15, data.humidity)
    @test all(r -> r.series != "Eight units" || (r.planned == 0 && ismissing(r.lower) &&
              ismissing(r.upper)), data.humidity)
    @test count(r -> r.series == "Shared network", data.humidity) == 6
    @test all(r -> isempty(r.location_id) || any(s -> s.supported && r.location_id == s.location &&
          r.temperature_c == s.temperature_c && r.lower_humidity_g_kg == s.lower_humidity_g_kg,
          data.support), data.humidity)
    @test all(r -> r.series == "Eight units" || r.lower < r.upper, data.humidity)
    @test all(r -> r.series != "Monotonic" || r.lower < 0 < r.upper, data.humidity)
    @test all(r -> r.series == "Eight units" || (r.lower <= r.upper &&
              r.climate_lower <= r.climate_upper), data.weekly)

    # Independent calculation at the exact humidity endpoints. Compare to the
    # exported numbers, including a local input and the changing direction.
    for (model, id, index) in ((:free, "", 1), (:varying, "hhs1", 3), (:monotonic, "", 1))
        row = only(filter(r -> r.series == F.NAMES[model] && r.location_id == id &&
                    r.temperature_c == 25 && r.lower_humidity_g_kg == 10, data.humidity))
        changes = Float64[]
        for draw in draws
            direction = model == :monotonic ? draw["selected_monotonic_direction"] : "free"
            direction == "unavailable" && continue
            saved = draw["fits"][string(model)][direction]
            saved["status"] == "ok" || continue
            w = saved["coordinates"]
            net = ClimateNetwork(4; direction=Symbol(direction))
            function raw(q)
                x = map((v,s) -> (v - s.centre) / s.sd, (25,q), first(panel).scale)
                model == :varying && return location_surface(LocationNetwork(net), w[1:20], w[20+index])(x)
                return net(w[1:16], x)
            end
            push!(changes, 100 * (exp(raw(11)) / exp(raw(10)) - 1))
        end
        @test row.lower ≈ minimum(changes)
        @test row.upper ≈ maximum(changes)
        @test row.usable == length(changes)
    end
    @test F.interval(collect(1:100), 100) == (lower=3, upper=98, usable=100, planned=100)
    @test ismissing(F.interval([NaN, 2.0], 6).lower)
    @test ismissing(F.interval(Float64[], 6).upper)
    @test_throws ErrorException F.figure_data(panel, R.available_locations(R.read_m9_bundle(bundle)),
        run, original, [draws[1], draws[1]], data.ids)

    csv = readlines(joinpath(out, "humidity-contrasts.csv"))
    @test length(csv) == length(data.humidity) + 1
    first_row = first(data.humidity)
    @test parse.(Float64, split(csv[2], ',')[6:7]) == [first_row.lower, first_row.upper]
    # Regression for #756. Changing just one pair of bounds must move the
    # whisker, even when the point estimate and the axis range stay fixed.
    render(rows) = sprint(io -> F.humidity_panels(io, rows, data.ids))
    changed = copy(data.humidity)
    changed[1] = merge(first_row, (; lower=-10.0, upper=10.0))
    changed[2] = merge(changed[2], (; lower=-20.0, upper=20.0))
    prior = render(changed)
    changed[1] = merge(first_row, (; lower=-8.0, upper=8.0))
    @test render(changed) != prior
    # A missing original estimate removes the dot, not the refit interval.
    changed[1] = merge(changed[1], (; change_percent=missing))
    without_point = render(changed)
    @test count("<path", without_point) == count("<path", prior)
    @test count("<circle", without_point) + 1 == count("<circle", prior)
    changed[1] = merge(first_row, (; lower=missing, upper=missing))
    @test count("<path", prior) == count("<path", render(changed)) + 3
    @test occursin("No qualifying increment", prior)
    @test occursin("Mock estimates", read(joinpath(out, "figure-two.svg"), String))
    @test TOML.parsefile(joinpath(out, "run.toml"))["mock"]
end

@testset "Figure 2 contrasts within regional refits" begin
    if abspath(PROGRAM_FILE) == (@__FILE__) && !isempty(ARGS)
        check_figure(mkdir(only(ARGS)))
    else
        mktempdir(check_figure)
    end
end

end
