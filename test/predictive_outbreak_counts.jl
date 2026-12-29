using Dates
using Random: Xoshiro
using RSVSeasonality
using Test

@testset "Predictive annual outbreak counts" begin
    origin = Date(2015, 1, 1)
    day(date) = Dates.value(date - origin)
    years = [year => (day(Date(year, 1, 1)):day(Date(year, 12, 31))) for year in 2014:2016]
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=1//4)
    draws = 8
    for country in (:Japan, :US)
        is_japan = country == :Japan
        first_start = is_japan ? Date(2014, 9, 8) : Date(2014, 9, 7)
        starts = day.(first_start:Week(1):Date(2016, 5, 1))
        peaks = [max(0, 5 - abs(i - 25)) + max(0, 5 - abs(i - 49)) for i in eachindex(starts)]
        exposure = [isodd(i) ? 16 : 32 for i in eachindex(starts)]
        if is_japan
            observations = [JapanObservation(n * level, SentinelSites(n, ReportingUnknown))
                            for (n, level) in zip(exposure, peaks)]
            zero_model = NB2(0, 10)
            models = [NB2(n * (level + 1/16), 10) for (n, level) in zip(exposure, peaks)]
            sample_activity = (rng, n, model) -> sample_reports(rng, model) / n
            gaps = [JapanObservation(missing, SentinelSites(16, ReportingUnknown)),
                    JapanObservation(0, SentinelSites(missing, ReportingUnknown))]
        else
            observations = [USObservation(PCR, n ÷ 16 * level, ReportedTests(PCR, n))
                            for (n, level) in zip(exposure, peaks)]
            zero_model = BinomialPositivity(0)
            models = [BetaBinomialPositivity((level + 1/16) / 16, 30) for level in peaks]
            sample_activity = (rng, n, model) -> sample_positives(rng, n, model) / n
            gaps = [USObservation(PCR, 0, ReportedTests(PCR, 0)),
                    USObservation(PCR, missing, ReportedTests(PCR, missing))]
        end
        predict(obs, forecast; starts=starts) =
            predictive_outbreak_counts(Xoshiro(25), starts, obs, forecast, years; draws, rule...)

        flat = fill(zero_model, length(starts))
        rows = predict(observations, flat)
        @test getproperty.(rows, :year) == collect(2014:2016)
        @test getproperty.(rows, :draws_available) == [0, draws, 0]
        @test all(row -> row.draws == draws, rows)
        @test isequal(getproperty.(rows, :observed_count), [missing, 2, missing])
        @test isequal(getproperty.(rows, :ranked_probability_score), [missing, 2.0, missing])
        @test rows[2].predictive_counts == Dict(0 => draws)
        @test isempty(rows[1].predictive_counts) && isempty(rows[3].predictive_counts)

        rng = Xoshiro(25)
        counts = map(1:draws) do _
            activity = [sample_activity(rng, n, model) for (n, model) in zip(exposure, models)]
            return only(annual_outbreaks(starts, activity, years[2:2]; rule...)).count
        end
        forecast = predict(observations, models)[2]
        @test forecast.predictive_counts == Dict(k => count(==(k), counts) for k in unique(counts))

        # A gap in the surrounding weeks removes the year's count. A missing
        # model should leave the original surveillance count available.
        gap = 4
        keep = setdiff(eachindex(starts), [gap])
        missing_week = predict(observations[keep], models[keep]; starts=starts[keep])[2]
        @test ismissing(missing_week.observed_count)
        @test ismissing(missing_week.ranked_probability_score)
        @test missing_week.draws_available == 0 && isempty(missing_week.predictive_counts)
        missing_models = Union{Missing,eltype(models)}[models...]
        missing_models[gap] = missing
        missing_prediction = predict(observations, missing_models)[2]
        @test missing_prediction.observed_count == 2
        @test ismissing(missing_prediction.ranked_probability_score)
        @test missing_prediction.draws_available == 0 && isempty(missing_prediction.predictive_counts)
        for unavailable in [missing, gaps...]
            incomplete = Union{Missing,eltype(observations)}[observations...]
            incomplete[gap] = unavailable
            @test isequal(predict(incomplete, models)[2], missing_week)
        end

        @test_throws ArgumentError predict(observations, models[keep])
        @test_throws ArgumentError predictive_outbreak_counts(Xoshiro(25), starts, observations,
                                                               models, years; draws=1, rule...)
    end

    # At thresholds 0, 1 and 2, the numbers of draws on the wrong side are
    # 1, 3 and 1. Only threshold 1 contributes 3*2/(4*3) from distinct pairs.
    @test RSVSeasonality._fair_outbreak_count_score(2, Dict(0 => 1, 1 => 2, 3 => 1), 4) == 0.5
    @test RSVSeasonality._fair_outbreak_count_score(0, Dict(0 => 2), 2) == 0
end
