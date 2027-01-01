using Test
include("../scripts/m12_figure_four.jl")

@testset "Figure 4 pairs and missing results" begin
    # The median of these three differences is -1, but subtracting the
    # marginal medians gives 1. A missing count leaves the climate pair.
    pairs = [((effect=1, count=0), (effect=2, count=0)),
             ((effect=3, count=missing), (effect=6, count=1)),
             ((effect=7, count=2), (effect=1, count=1)),
             ((effect=100, count=100), FigureFour.NO_FIT)]
    climate = FigureFour.paired_errors(pairs, :effect)
    @test (climate.n, climate.network, climate.formula, climate.mid) == (3, 3, 2, -1)
    @test climate.low ≈ -2.9
    @test climate.high ≈ 5.65
    counts = FigureFour.paired_errors(pairs, :count)
    @test (counts.n, counts.network, counts.formula, counts.mid) == (2, 1, 0.5, 0.5)
    single = FigureFour.paired_errors(pairs[1:1], :count)
    @test single.mid == 0 && ismissing(single.low) && ismissing(single.high)
    empty = FigureFour.paired_errors(pairs[4:4], :effect)
    @test empty.n == 0 && ismissing(empty.mid)

    mktempdir() do root
        mock = joinpath(root, "mock")
        rows = FigureFour.render("--mock", mock)
        @test length(rows) == 32
        row(s, m) = only(r for r in rows if r.scenario == s && r.model == m)
        peak = row(:warm_humid_peak, :linear_interaction)
        @test (peak.planned, peak.network_failed, peak.formula_failed) == (20, 0, 1)
        @test (peak.effect.n, peak.outbreaks.n) == (19, 18)
        calendar = row(:calendar, :quadratic_interaction)
        @test (calendar.network_failed, calendar.formula_failed, calendar.effect.n) == (1, 1, 18)
        @test occursin("MOCK DATA", read(joinpath(mock, "figure-four.svg"), String))
        @test length(readlines(joinpath(mock, "paired-errors.csv"))) == 65

        inputs = joinpath(mock, "inputs")
        file = joinpath(inputs, "errors.csv")
        header, data = Iterators.peel(readlines(file))
        # File order must not affect which datasets contribute.
        write(file, join([header; reverse(collect(data))], '\n') * "\n")
        replay = joinpath(root, "replay")
        FigureFour.render(inputs, replay)
        for name in ("figure-four.svg", "paired-errors.csv")
            @test read(joinpath(mock, name)) == read(joinpath(replay, name))
        end
        @test_throws ErrorException FigureFour.render(inputs, replay)

        plan = Dict("draw" => :flat)
        for bad in ("other,network,ok,0,0", "draw,linear,failed,0,",
                    "draw,network,ok,NaN,0", "draw,network,ok,0,-1",
                    "draw,network,ok,0,0\ndraw,network,ok,0,0")
            write(file, "$header\n$bad\n")
            @test_throws ErrorException FigureFour.read_errors(file, plan)
        end
        curves = joinpath(inputs, "multipliers.csv")
        @test_throws ErrorException FigureFour.read_curves(curves, "other")
        write(curves, join(FigureFour.CURVE_COLUMNS, ',') *
            "\ndraw,0,1,1,1,1,1,1\ndraw,1,1.2,1.1,,1,1,1\n")
        path = FigureFour.read_curves(curves, "draw")
        @test ismissing(path.curves[3][2])
        write(curves, replace(read(curves, String), "draw,0,1," => "draw,0,1.2,"))
        @test_throws ErrorException FigureFour.read_curves(curves, "draw")
        buffer = IOBuffer()
        FigureFour.draw_curve(buffer, 1:5, [1, 1, missing, 2, 2], "black", "none")
        @test occursin("M1 1 L2 1 M4 2 L5 2", String(take!(buffer)))
    end
end
