module TestM13OutbreakInterpretation

using Dates
using RSVSeasonality
using Test

include("../scripts/m13_outbreak_interpretation.jl")
include("../scripts/m13_figure_five.jl")
include("../scripts/m13_geographic_prediction.jl")
using .M13OutbreakInterpretation
using .M13FigureFive
using .M13GeographicPrediction
using .M13OutbreakInterpretation.M9FittingInputs: NativeWeek, weekly_observation
using .M13OutbreakInterpretation.M9FittingInputs.M9BundleFormat: native_week_starts

function mock_week(index, start_date, id)
    phase = mod1(index, 52)
    source_week_year = year(start_date + Day(3))
    denominator = startswith(id, "JP") ? 10 : 200
    outbreak = 14 <= phase <= 17 || (id == "JP-01" && 35 <= phase <= 38)
    count = id == "JP-03" && index == 9 ? missing : outbreak && id != "JP-04" ? 21 : 1
    id == "JP-04" && index == 9 && (denominator = missing)
    return NativeWeek(start_date, start_date + Day(6), (7index - 6):(7index), source_week_year,
                      missing, count, denominator, missing, "mock", missing)
end

function mock_inputs()
    folds = geographic_folds()
    locations = [(; id, fold.country_code) for fold in folds for id in fold.targets]
    weeks = Dict(id => [mock_week(i, start, id) for (i, start) in enumerate(native_week_starts(country))]
                 for (id, country) in locations)
    reference = outbreak_reference(locations, weeks)
    free = Dict()
    mono = Dict()
    for (id, _) in locations, (i, week) in enumerate(weeks[id])
        key = (id, week.start_date, week.end_date)
        free[key] = coalesce(week.count, 1) / coalesce(week.denominator, 10)
        mono[key] = id == "JP-01" && 35 <= mod1(i, 52) <= 38 ? 0.1 : free[key]
    end
    return (; folds, locations, weeks, reference, free, mono)
end

function mock_figure_five(reference, directory)
    # Gains and shape are mock inputs, but follow the Figure 5 producer's actual paths.
    scale = ((; centre=17.0, sd=8.0), (; centre=10.0, sd=4.0), (; centre=log(3), sd=0.5))
    levels = repeat([-1.0, 0.0, 1.0]; inner=20)
    weather = (; scale, rows=[(; site.id, weather=reshape([(x, x, 0.0) for x in levels], 1, :),
                              shares=ones(1, 60), reference_days=1:60) for site in reference.sites])
    free = Dict(key => -10.0 for row in reference.coverage for (key, observed) in row.weeks if observed)
    mono = Dict(key => -11.0 for key in keys(free))
    fits = Dict("shared" => (; unconstrained=free, monotonic=mono,
                           climate=(; surface=x -> x[1]^2, scale=scale[1:2])),
                "rainfall" => (; unconstrained=free, monotonic=mono,
                             climate=(; surface=x -> -x[1], scale)),
                "japan_baseline_change" => (; unconstrained=free, monotonic=mono,
                                           climate=(; surface=x -> x[1]^2, scale=scale[1:2])))
    paths = Dict()
    planned, _ = M13FigureFive.planned_detection_datasets(; local_responses=false)
    for (setting, n) in (("shared", 100), ("rainfall", 100), ("japan_baseline_change", 99))
        path = joinpath(directory, setting * "-comparison.csv")
        paths[setting] = path
        open(path, "w") do io
            println(io, M13FigureFive.COMPARISON_HEADER)
            for (i, (id, scenario)) in enumerate(planned[1:n])
                println(io, "$scenario,$id,ok,$(i - 100),-100,")
            end
        end
    end
    return figure_five_summary(reference.coverage, fits, paths, weather)
end

function mock_geography(folds, weeks)
    targets = GeographicTarget[]
    observations, predictions = Dict(), Dict()
    for fold in folds
        models = Dict()
        for id in fold.targets
            country = fold.country_code
            complete = weeks[id][2:end]
            dates = first(complete).start_date:Day(1):last(complete).end_date
            geography_weeks = [GeographicWeek(w.start_date, w.end_date, (7i - 6):(7i), w.denominator)
                               for (i, w) in enumerate(complete)]
            push!(targets, GeographicTarget(id, country, dates, (), missing, true, geography_weeks))
            keys = [(id, w.start_date, w.end_date) for w in complete]
            observations[id] = Dict(key => weekly_observation(country, w) for (key, w) in zip(keys, complete))
            models[id] = Dict(key => (; w.denominator, distribution=country == "JP" ? NB2(4, 10) :
                                    BetaBinomialPositivity(0.06, 30)) for (key, w) in zip(keys, complete)
                              if !ismissing(observations[id][key]))
        end
        predictions[fold.id] = (; unconstrained=models, monotonic=models)
    end
    return summarize_geographic_predictions(targets, observations, predictions)
end

@testset "Report-defined outbreaks and combined interpretation" begin
    (; folds, locations, weeks, reference, free, mono) = mock_inputs()
    @test length(reference.coverage) == 57
    @test all(r -> length(r.weeks) == 260 && r.years == collect(2013:2016), reference.coverage)

    mktempdir() do directory
        figure_five = mock_figure_five(reference, directory)
        geography = mock_geography(folds, weeks)
        result = outbreak_interpretation(reference; unconstrained=free, monotonic=mono,
                                         figure_five, geography)
        (; decision, annual) = result
        @test length(annual) == 228
        @test length(decision.location_counts) == 57
        jp_1 = filter(r -> r.id == "JP-01", annual)
        @test all(r -> (r.observed, r.unconstrained, r.monotonic) == (2, 2, 1), jp_1)
        @test first(jp_1).start_date == Date(2012, 12, 31)
        @test first(jp_1).end_date == Date(2013, 12, 29)
        @test filter(r -> r.id == "JP-01" && r.year == 2013 && r.series === :monotonic,
                     result.peaks)[1].date == Date(2013, 4, 11)
        @test decision.free_agrees === true
        @test decision.mono_agrees === false
        @test decision.country_counts.JP.unconstrained.two.matched_locations == 1
        @test decision.country_counts.US.monotonic.one.matched_locations == 10
        @test decision.location_counts["JP-04"].reported_class === :mixed
        @test decision.location_counts["JP-04"].rows[2].observed == 0
        @test ismissing(decision.location_counts["JP-03"].rows[1].observed)
        @test decision.location_counts["JP-03"].rows[1].unconstrained == 1
        @test ismissing(decision.location_counts["JP-04"].rows[1].unconstrained)
        @test decision.primary.gain == 14_818
        @test decision.primary.clears_cutoff === true
        @test decision.with_rainfall.hot_humid === false
        @test decision.rainfall_removes_hot_humid_rise === true
        @test ismissing(decision.with_baseline_change.clears_cutoff)
        @test decision.geographic_pass === true
        @test decision.conclusion === :unresolved

        output = write_outbreak_interpretation(joinpath(directory, "figure-two"), result)
        @test length(readlines(joinpath(output, "annual-outbreaks.csv"))) == 229
        @test "JP-01,JP,2013,2012-12-31,2013-12-29,2,2,1" in readlines(joinpath(output, "annual-outbreaks.csv"))
        @test "JP-04,JP,2013-02-25,2013-03-03,false,true,true,true" in
            readlines(joinpath(output, "outbreak-week-gaps.csv"))
        @test "JP,unconstrained,two,1,1,0,1,188,0,2" in readlines(joinpath(output, "outbreak-countries.csv"))
        @test "JP-03,JP,one,1,0,0,true,true" in readlines(joinpath(output, "outbreak-locations.csv"))
        @test startswith(last(readlines(joinpath(output, "training-criteria.csv"))),
                         "japan_baseline_change,true,true,true,14818.0,,,")
        @test "geographic,US,10,10,2600,2600,true,0.0,0.0" in readlines(joinpath(output, "score-gains.csv"))
        @test "conclusion,unresolved" in readlines(joinpath(output, "interpretation.csv"))

        # Removing a model week leaves the annual row, season and denominator in place.
        w = weeks["JP-01"][16]
        key = ("JP-01", w.start_date, w.end_date)
        incomplete_free = delete!(copy(free), key)
        as_gap = outbreak_interpretation(reference; unconstrained=incomplete_free, monotonic=mono)
        @test ismissing(as_gap.decision.free_agrees)
        @test as_gap.annual[1].start_date == first(jp_1).start_date
        @test isequal(as_gap.annual[1], (; first(jp_1)..., unconstrained=missing))
        @test as_gap.decision.country_counts.JP.unconstrained.two.unavailable_locations == 1
        @test ismissing(as_gap.decision.geographic_pass)
        gap_output = write_outbreak_interpretation(joinpath(directory, "gaps"), as_gap)
        @test "shared,JP,JP-01,260,260,0,260,0,0,0,0,0,false" in
            readlines(joinpath(gap_output, "score-coverage.csv"))

        # Paired evidence from a shorter calendar cannot make geography pass.
        short_score = first(geography.scores)
        short_score = (; short_score..., rows=short_score.rows[2:end])
        short_geography = (; geography..., scores=vcat(short_score, geography.scores[2:end]))
        short = outbreak_interpretation(reference; geography=short_geography).decision
        @test ismissing(short.geographic_pass)
        @test short.held_out.JP.coverage[short_score.id].omitted_weeks == 1
        @test_throws ArgumentError outbreak_interpretation(reference;
            unconstrained=Dict(("JP-01", w.start_date, w.end_date - Day(1)) => 0.2))
        @test_throws ArgumentError outbreak_interpretation(reference;
            unconstrained=Dict(("JP-01", Date(2018, 1, 1), Date(2018, 1, 7)) => 0.2))
        @test_throws ArgumentError outbreak_interpretation(reference;
            monotonic=Dict(first(site.keys) => 1.1 for site in reference.sites if site.country_code == "US"))
    end

    shortened = merge(weeks, Dict("JP-01" => weeks["JP-01"][2:end]))
    @test_throws ArgumentError outbreak_reference(locations, shortened)
    us = last(weeks["hhs1"])
    shifted = merge(weeks, Dict("hhs1" => vcat(weeks["hhs1"][1:end-1],
        NativeWeek(us.start_date + Day(1), us.end_date + Day(1), us.days, us.source_week_year,
                   us.source_week_code, us.count, us.denominator, us.source_outlier, us.coverage, us.split))))
    @test_throws ArgumentError outbreak_reference(locations, shifted)
end

end
