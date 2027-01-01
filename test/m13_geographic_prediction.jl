using Dates
using RSVSeasonality
using Test

include(joinpath(@__DIR__, "..", "scripts", "m13_geographic_prediction.jl"))
using .M13GeographicPrediction

@testset "Figure 5 geographic prediction gains from mock weekly distributions" begin
    folds = geographic_folds()
    targets = GeographicTarget[]
    observations = Dict()
    predictions = Dict()
    expected_gain = Dict()
    for fold in folds
        free = Dict()
        monotonic = Dict()
        for id in fold.targets
            japan = fold.country_code == "JP"
            start = Date(2013, 1, japan ? 7 : 6)
            finish = Date(2017, 12, japan ? 31 : 30)
            dates = start:Day(1):finish
            denominator = japan ? 3 : 200
            weeks = [GeographicWeek(dates[i], dates[i + 6], i:(i + 6), denominator)
                     for i in 1:7:length(dates)]
            push!(targets, GeographicTarget(id, fold.country_code, dates, (), missing, true, weeks))
            keys = [(id, week.start_date, week.end_date) for week in weeks]
            observed = japan ? JapanObservation(5, SentinelSites(denominator, ReportingComplete)) :
                               USObservation(PCR, 20, ReportedTests(PCR, denominator))
            observations[id] = Dict(key => (i <= 2 ? observed : missing) for (i, key) in enumerate(keys))
            free_distribution = japan ? NB2(5, 10) : BetaBinomialPositivity(0.1, 30)
            mono_distribution = japan ? NB2(10, 10) : BetaBinomialPositivity(0.2, 30)
            free[id] = Dict(key => (; denominator, distribution=free_distribution) for key in keys[1:2])
            monotonic[id] = Dict(key => (; denominator, distribution=mono_distribution) for key in keys[1:2])
            expected_gain[id] = 2 * (observation_loglikelihood(observed, free_distribution) -
                                     observation_loglikelihood(observed, mono_distribution))
        end
        predictions[fold.id] = (; unconstrained=free, monotonic)
    end
    compare(by_group=predictions) = summarize_geographic_predictions(targets, observations, by_group)
    complete = compare()
    @test length(complete.groups) == 14
    @test length(complete.scores) == 57
    @test all(score -> score.expected_weeks == 260 && score.observed_weeks == 2, complete.scores)
    @test [group.id for group in complete.groups] == [fold.id for fold in folds]
    @test complete.geographic_pass === true
    for (group, fold) in zip(complete.groups, folds)
        @test group.totals.complete
        @test group.totals.gain ≈ sum(expected_gain[id] for id in fold.targets)
    end
    @test complete.countries.JP.gain ≈ sum(expected_gain[id] for id in keys(expected_gain) if startswith(id, "JP-"))
    @test complete.countries.US.gain ≈ sum(expected_gain[id] for id in keys(expected_gain) if startswith(id, "hhs"))

    fold = :hokkaido
    id = "JP-01"
    first_key, second_key, unavailable_key = sort!(collect(keys(observations[id])))[1:3]
    free = predictions[fold].unconstrained[id]
    monotonic = predictions[fold].monotonic[id]
    replace_fold(pair) = merge(predictions, Dict(fold => pair))
    replace_weeks(free_weeks, mono_weeks) =
        replace_fold((; unconstrained=Dict(id => free_weeks), monotonic=Dict(id => mono_weeks)))
    partial = compare(replace_weeks(Dict(first_key => free[first_key]), monotonic))
    @test partial.scores[1].paired_weeks == 1
    @test partial.scores[1].missing_unconstrained == 1
    @test !partial.groups[1].totals.complete && !partial.countries.JP.complete
    @test partial.countries.US.complete
    @test ismissing(partial.geographic_pass)

    omitted_fold = compare(delete!(copy(predictions), fold))
    @test omitted_fold.scores[1].observed_weeks == 2
    @test omitted_fold.scores[1].missing_unconstrained == omitted_fold.scores[1].missing_monotonic == 2
    @test ismissing(omitted_fold.geographic_pass)
    missing_location = compare(merge(predictions, Dict(:tohoku => merge(predictions[:tohoku],
        (; monotonic=delete!(copy(predictions[:tohoku].monotonic), "JP-02"))))))
    @test !missing_location.groups[2].totals.complete
    @test ismissing(missing_location.geographic_pass)
    @test_throws ArgumentError summarize_geographic_predictions(targets[2:end], observations, predictions)
    @test_throws ArgumentError summarize_geographic_predictions(targets, delete!(copy(observations), id), predictions)

    # Equal row counts on different weeks supply no common predictions.
    unpaired = compare(replace_weeks(Dict(first_key => free[first_key]),
                                     Dict(second_key => monotonic[second_key])))
    @test unpaired.scores[1].paired_weeks == 0
    @test ismissing(unpaired.geographic_pass)
    shifted = (id, first_key[2] + Day(1), first_key[3] + Day(1))
    @test_throws ArgumentError compare(replace_weeks(Dict(shifted => free[first_key]), monotonic))
    shifted_observation = delete!(copy(observations[id]), first_key)
    shifted_observation[shifted] = observations[id][first_key]
    @test_throws ArgumentError summarize_geographic_predictions(targets,
        merge(observations, Dict(id => shifted_observation)), predictions)
    @test_throws ArgumentError summarize_geographic_predictions(targets,
        merge(observations, Dict(id => delete!(copy(observations[id]), unavailable_key))), predictions)
    @test_throws ArgumentError compare(merge(predictions, Dict(:kyushu_yamaguchi => predictions[:kyushu])))
    @test_throws ArgumentError compare(merge(predictions, Dict(:unknown => missing)))
    @test_throws ArgumentError compare(replace_fold((; unconstrained=Dict("JP-02" => free), monotonic)))

    impossible = merge(free, Dict(first_key => (; denominator=3, distribution=NB2(0, 10))))
    loss = compare(replace_weeks(impossible, monotonic))
    @test loss.countries.JP.complete && loss.countries.JP.gain == -Inf
    @test loss.geographic_pass === false

    # With the zero-mass week removed from every input, the comparison used to pass.
    hokkaido = targets[1]
    shortened = GeographicTarget(hokkaido.id, hokkaido.country_code, hokkaido.dates, hokkaido.members,
        hokkaido.demography, hokkaido.weather_available, hokkaido.weeks[2:end])
    @test_throws ArgumentError summarize_geographic_predictions(vcat(shortened, targets[2:end]),
        merge(observations, Dict(id => delete!(copy(observations[id]), first_key))),
        replace_weeks(delete!(copy(impossible), first_key), delete!(copy(monotonic), first_key)))

    # Matching the row count with a shifted native week must also fail.
    region_index = findfirst(t -> t.id == "hhs1", targets)
    region = targets[region_index]
    first_week = region.weeks[1]
    shifted_week = GeographicWeek(first_week.start_date + Day(1), first_week.end_date + Day(1),
        (first(first_week.days) + 1):(last(first_week.days) + 1), first_week.denominator)
    shifted_targets = copy(targets)
    shifted_targets[region_index] = GeographicTarget(region.id, region.country_code, region.dates,
        region.members, region.demography, region.weather_available, vcat(shifted_week, region.weeks[2:end]))
    shifted_reports = copy(observations[region.id])
    shifted_reports[(region.id, shifted_week.start_date, shifted_week.end_date)] =
        pop!(shifted_reports, (region.id, first_week.start_date, first_week.end_date))
    @test_throws ArgumentError summarize_geographic_predictions(shifted_targets,
        merge(observations, Dict(region.id => shifted_reports)), delete!(copy(predictions), :hhs_1_2))

    @test ismissing(compare(delete!(replace_weeks(impossible, monotonic), :hhs_1_2)).geographic_pass)
    win = compare(replace_weeks(free, impossible))
    @test win.countries.JP.complete && win.countries.JP.gain == Inf && win.geographic_pass === true
    undefined = compare(replace_weeks(impossible, impossible))
    @test undefined.scores[1].undefined_gain_weeks == 1
    @test !undefined.countries.JP.complete && ismissing(undefined.geographic_pass)
    impossible_elsewhere = merge(monotonic, Dict(second_key => (; denominator=3, distribution=NB2(0, 10))))
    split_impossible = compare(replace_weeks(impossible, impossible_elsewhere))
    @test split_impossible.scores[1].undefined_gain_weeks == 0
    @test ismissing(split_impossible.countries.JP.gain) && ismissing(split_impossible.geographic_pass)

    ties = compare(Dict(fold => (; fit.unconstrained, monotonic=fit.unconstrained)
                        for (fold, fit) in predictions))
    @test ties.countries.JP.gain == ties.countries.US.gain == 0
    @test ties.geographic_pass === true
    plan = [(; target.id, target.country_code, years=2013:2016,
             weeks=Dict(key => !ismissing(value) for (key, value) in observations[target.id]))
            for target in targets]
    for result in (complete, omitted_fold, loss, win, undefined, ties)
        @test interpret_climate_comparison([]; coverage=plan, geographic=result.scores).geographic_pass ===
              result.geographic_pass
    end

    mktempdir() do directory
        write_geographic_gains(directory, partial)
        gains = readlines(joinpath(directory, "geographic-gains.csv"))
        @test first(gains) == "country,group,total,gain"
        @test length(gains) == 17
        @test gains[2] == "JP,Japan,TRUE,"
        @test startswith(gains[3], "US,US,TRUE,")
        @test gains[4] == "JP,Hokkaido,FALSE,"
        @test last(gains) == "US,HHS 9 and 10,FALSE,$(partial.groups[14].totals.gain)"
        coverage = readlines(joinpath(directory, "geographic-coverage.csv"))
        @test first(coverage) == "country,group,location_id,expected_weeks,exposed_weeks,observed_weeks,paired_weeks,missing_unconstrained,missing_monotonic,undefined_gain_weeks,complete"
        @test coverage[2] == "JP,hokkaido,JP-01,260,260,2,1,1,0,0,false"
        @test length(coverage) == 58
        write_geographic_gains(directory, loss)
        @test readlines(joinpath(directory, "geographic-gains.csv"))[2] == "JP,Japan,TRUE,-Inf"
    end
    decisions = ["mock-pass" => complete.geographic_pass, "mock-loss" => loss.geographic_pass,
                 "mock-gap" => partial.geographic_pass]
    @test sprint(write_geographic_pass, decisions) ==
        "simulation_id,geographic_pass\nmock-pass,true\nmock-loss,false\nmock-gap,\n"
    @test_throws ArgumentError sprint(write_geographic_pass, ["mock" => true, "mock" => false])
    @test_throws ArgumentError sprint(write_geographic_pass, ["mock,invalid" => true])
    @test_throws ArgumentError sprint(write_geographic_pass, ["mock" => 1])

    println("Mock geographic gains: Japan ", round(complete.countries.JP.gain; digits=3),
            ", US ", round(complete.countries.US.gain; digits=3))
end
