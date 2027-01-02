using Test

include("../scripts/m10_synthetic.jl")
include("../scripts/m13_figure_five.jl")
include("../scripts/m13_figure_five_fits.jl")
using .M13FigureFive

function figure_five_fixture(directory)
    jp = ("jp", Date(2013, 1, 7), Date(2013, 1, 13))
    unavailable = ("jp", Date(2013, 1, 14), Date(2013, 1, 20))
    us = ("us", Date(2013, 1, 6), Date(2013, 1, 12))
    coverage = [(; id="jp", country_code="JP", weeks=Dict(jp=>true, unavailable=>false)),
                (; id="us", country_code="US", weeks=Dict(us=>true))]
    temperature, humidity, rain = ((; centre=17.0, sd=8.0), (; centre=10.0, sd=4.0),
                                   (; centre=log(3.0), sd=0.5))
    scale = (temperature, humidity, rain)
    levels = repeat([-1.0, 0.0, 1.0]; inner=20)
    jp_weather = reshape([(x, x, 0.0) for x in levels], 1, :)
    # Both states occur at each temperature/humidity pair, but only the
    # state with three quarters of the population has rainfall near the mean.
    us_weather = [(x, x, rainfall) for rainfall in (0.0, 1.0), x in levels]
    weather = (; scale, rows=[
        (; id="jp", weather=jp_weather, shares=ones(1, 60), reference_days=1:60),
        (; id="us", weather=us_weather, shares=repeat([0.75, 0.25], 1, 60), reference_days=1:60),
    ])
    free = Dict(jp=>-10.0, us=>-20.0)
    fits = Dict(
        "shared" => (; unconstrained=free, monotonic=Dict(jp=>-40.0, us=>-40.0),
                     climate=(; surface=x -> 3 + 0.2x[1]^2, scale=scale[1:2])),
        "rainfall" => (; unconstrained=free, monotonic=Dict(jp=>-35.0, us=>-40.0),
                       climate=(; surface=x -> 4 + 0.1x[2]^2 + x[3], scale)),
        "japan_baseline_change" => (; unconstrained=free, monotonic=Dict(jp=>-20.0, us=>-40.0),
                                     climate=(; surface=x -> 2 + 0.1x[1], scale=scale[1:2])),
    )
    planned, _ = M13FigureFive.planned_detection_datasets(; local_responses=false)
    paths = Dict()
    for (configuration, scale, n) in (("shared", 0.25, 100), ("rainfall", 0.5, 100),
                                        ("japan_baseline_change", 0.25, 99))
        paths[configuration] = joinpath(directory, configuration * "-comparison.csv")
        open(paths[configuration], "w") do io
            println(io, M13FigureFive.COMPARISON_HEADER)
            for (i, (id, scenario)) in enumerate(planned[1:n])
                println(io, "$scenario,$id,ok,$(i * scale - 100),-100,")
            end
        end
    end
    return (; coverage, jp, unavailable, us, weather, fits, paths)
end

@testset "Figure 5 paired training fits and matched calibration" begin
    mktempdir() do directory
        (; coverage, jp, unavailable, us, weather, fits, paths) = figure_five_fixture(directory)
        result = figure_five_summary(coverage, fits, paths, weather)
        shared, rainfall, baseline = result.summaries
        @test shared.training.gain == 50
        @test shared.training.countries.JP.gain == 30
        @test shared.training.countries.US.gain == 20
        @test shared.training.countries.JP.coverage["jp"].planned_unavailable_weeks == 1
        @test shared.training.cutoff == 24
        @test shared.training.clears_cutoff === true
        @test rainfall.training.gain == 45
        @test rainfall.training.cutoff == 48
        @test rainfall.training.clears_cutoff === false
        @test baseline.training.gain == 30
        @test ismissing(baseline.training.cutoff)
        @test baseline.calibration.unusable == 1
        @test ismissing(baseline.training.clears_cutoff)

        @test shared.training.shape === true
        @test rainfall.training.shape === true
        @test baseline.training.hot_humid === true
        @test baseline.training.cold_dry === false
        @test result.reference == (; temperature_c=17.0, specific_humidity_g_kg=10.0, rainfall_mm=expm1(log(3.0)))
        @test shared.curve.multiplier[1] ≈ exp(0.2)
        @test rainfall.curve.multiplier[end] ≈ exp(0.1)
        @test baseline.curve.multiplier[1] ≈ exp(-0.1)
        @test all(s.curve.multiplier[21] == 1 for s in result.summaries)
        @test all(ismissing(s.curve.multiplier[11]) for s in result.summaries)

        out = joinpath(directory, "summaries")
        write_figure_five(out, result; include_japan_baseline=true)
        @test readlines(joinpath(out, "fit-gains.csv")) == [
            "setting,gain,cutoff", "Temperature and humidity,50.0,24.0",
            "With rainfall,45.0,48.0", "Japan baseline change,30.0,"]
        effects = readlines(joinpath(out, "climate-effects.csv"))
        @test first(effects) == "weather_index,temperature_c,specific_humidity_g_kg,without_rain,with_rain,japan_baseline_change"
        @test effects[12] == "11,13.0,8.0,,,"
        @test effects[22] == "21,17.0,10.0,1.0,1.0,1.0"
        write_figure_five(out, result)
        @test length(readlines(joinpath(out, "fit-gains.csv"))) == 3
        @test !occursin("japan_baseline_change", first(readlines(joinpath(out, "climate-effects.csv"))))

        only_reference = Dict("shared" => paths["shared"])
        no_rain_cutoff = figure_five_summary(coverage, fits, only_reference, weather).summaries[2]
        @test ismissing(no_rain_cutoff.training.cutoff)
        @test no_rain_cutoff.calibration.status == "not_supplied"
        @test_throws ArgumentError figure_five_summary(coverage, fits,
            merge(only_reference, Dict("rainfall" => paths["shared"])), weather)
        @test_throws ArgumentError figure_five_summary(coverage, fits,
            Dict("rainfall" => paths["shared"]), weather)
        @test_throws ArgumentError figure_five_summary(coverage, fits,
            Dict("rain" => paths["rainfall"]), weather)

        tie = (; fits["shared"]..., unconstrained=Dict(jp=>-10.0, us=>-26.0),
                monotonic=Dict(jp=>-20.0, us=>-40.0))
        score(fit) = first(figure_five_summary(coverage, Dict("shared"=>fit), only_reference, weather).summaries).training
        @test score(tie).gain == score(tie).cutoff == 24
        @test score(tie).clears_cutoff === false
        missing_week = score((; tie..., unconstrained=Dict(jp=>-10.0)))
        @test ismissing(missing_week.gain)
        @test missing_week.countries.US.paired_weeks == 0
        @test missing_week.cutoff == 24
        @test ismissing(score((; tie..., unconstrained=missing)).gain)

        # With no unconstrained endpoint, the adapter cannot read a
        # reference scale or build a curve. Continue to the other settings.
        absent = figure_five_training_pair(missing, missing, missing, missing)
        @test all(ismissing, absent)
        failed = (; diagnostics=Dict("converged"=>false))
        @test all(ismissing, figure_five_training_pair(missing, failed, missing, missing))
        mixed = Dict{String,NamedTuple}("shared" => absent)
        mixed["rainfall"] = fits["rainfall"]
        mixed["japan_baseline_change"] = fits["japan_baseline_change"]
        incomplete = figure_five_summary(coverage, mixed, paths, weather)
        gap, rain, change = incomplete.summaries
        @test ismissing(gap.training.gain) && ismissing(gap.training.shape)
        @test all(ismissing, gap.curve.multiplier)
        @test gap.training.countries.JP.paired_weeks == gap.training.countries.US.paired_weeks == 0
        @test rain.training.gain == rainfall.training.gain
        @test change.training.gain == baseline.training.gain
        write_figure_five(out, incomplete; include_japan_baseline=true)
        @test readlines(joinpath(out, "fit-gains.csv"))[2:end] == [
            "Temperature and humidity,,24.0", "With rainfall,45.0,48.0", "Japan baseline change,30.0,"]
        @test readlines(joinpath(out, "climate-effects.csv"))[22] == "21,17.0,10.0,,1.0,1.0"

        @test ismissing(score((; tie..., unconstrained=Dict(jp=>-10.0, us=>-Inf))).gain)
        apparent_observation = score((; tie..., unconstrained=Dict(jp=>-10.0, us=>-20.0, unavailable=>-1.0)))
        @test ismissing(apparent_observation.gain)
        @test apparent_observation.countries.JP.coverage["jp"].observation_mismatches == 1
        @test_throws ArgumentError score((; tie..., unconstrained=Dict(us=>NaN)))
        @test_throws ArgumentError score((; tie...,
            unconstrained=Dict(("us", Date(2018, 1, 7), Date(2018, 1, 13))=>-1.0)))
    end
end

@testset "Figure 5 joint weather coverage and fitted scales" begin
    mktempdir() do directory
        (; coverage, weather, fits) = figure_five_fixture(directory)
        jp, us = weather.rows
        sparse = (; weather..., rows=[jp, (; us..., shares=reverse(us.shares; dims=1))])
        shared, rainfall, _ = figure_five_summary(coverage, fits, Dict(), sparse).summaries
        @test shared.training.shape === true
        @test ismissing(rainfall.training.shape)
        @test all(ismissing, rainfall.curve.multiplier)
        @test rainfall.curve.shape.coverage[2].days == [20, 5]

        scale = (weather.scale[1], (; centre=12.0, sd=4.0))
        refit = (; fits["shared"]..., climate=(; surface=x -> 7 + 0.4x[2], scale))
        shifted = first(figure_five_summary(coverage, Dict("shared"=>refit), Dict(), weather).summaries)
        @test shifted.curve.multiplier[end] ≈ exp(0.4)
        @test shifted.curve.multiplier[21] == 1
        @test ismissing(shifted.training.shape)  # Its own mean T/q pair lies outside joint support.
    end
end

@testset "Figure 5 regional fit adapter" begin
    rows = monotonic_example(; locations=2, prefectures=1, through=Date(2013, 2, 10))
    problem = m10_problem(rows, ClimateNetwork(2); immunity_days=300)
    coordinates = only(m10_starts(problem; starts=1))
    fit = problem.decode(coordinates)
    waning = problem.settings.waning
    diagnostics = Dict("converged" => true)
    result = (; fit, waning, diagnostics)
    scores = figure_five_weekly_masses(problem, result)
    @test length(scores) == sum(row -> length(row.weeks), rows)
    @test sum(values(scores)) ≈ sum(training_scores(problem.panel, fit, problem.offset, waning))
    for row in rows, week in row.weeks
        @test haskey(scores, (row.id, row.days[first(week)], row.days[last(week)]))
    end
    @test ismissing(figure_five_weekly_masses(problem, (; result..., diagnostics=Dict("converged"=>false))))
    @test ismissing(figure_five_weekly_masses(problem, missing))
    mono_problem = m10_problem(rows, ClimateNetwork(2; direction=:decreasing); immunity_days=300)
    mono = (; fit=mono_problem.decode(only(m10_starts(mono_problem; starts=1))), waning, diagnostics)
    mono_only = figure_five_training_pair(missing, missing, mono_problem, mono)
    @test ismissing(mono_only.unconstrained) && ismissing(mono_only.climate)
    @test keys(mono_only.monotonic) == keys(scores)
    free = (; result..., reference=(; first(rows).scale))
    free_only = figure_five_training_pair(problem, free, missing, missing)
    @test ismissing(free_only.monotonic) && free_only.unconstrained == scores
    @test free_only.climate.scale == free.reference.scale
    @test free_only.climate.surface((0.0, 0.0)) == m10_surface(problem, free)(nothing, (0.0, 0.0))
end
