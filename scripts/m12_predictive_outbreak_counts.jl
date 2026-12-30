#!/usr/bin/env julia

using Dates: Date, Day, Week, value
using Random: Xoshiro
using RSVSeasonality
using RSVSeasonality: annual_surveillance_outbreaks, _fair_outbreak_count_score

function compare_count_predictions(country, seed)
    origin = Date(2015, 1, 1)
    first_start = country == :Japan ? Date(2014, 9, 8) : Date(2014, 9, 7)
    starts = [value(date - origin) for date in first_start:Week(1):Date(2016, 5, 1)]
    years = [2015 => (0:364)]
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=1//4)
    pulse(day, centre) = max(0, 1 - abs(day - centre) / 56)
    winter = [pulse(day + 3, 45) for day in starts]
    summer = [pulse(day + 3, 220) for day in starts]
    intensities = (winter, winter .+ 0.65 .* summer)

    # Zero reports provide the fixed availability and exposure for this example.
    # The evaluation observations are drawn on that schedule with separate seeds.
    if country == :Japan
        sites = [SentinelSites(isodd(i) ? 80 : 120, ReportingUnknown) for i in eachindex(starts)]
        schedule = [JapanObservation(0, exposure) for exposure in sites]
        predictions = map(intensities) do intensity
            [NB2(exposure.network_sites * (0.01 + rate), 30) for (exposure, rate) in zip(sites, intensity)]
        end
    else
        tests = [ReportedTests(PCR, isodd(i) ? 2400 : 3600) for i in eachindex(starts)]
        schedule = [USObservation(PCR, 0, exposure) for exposure in tests]
        predictions = map(intensities) do intensity
            [BetaBinomialPositivity(0.002 + 0.12 * rate, 1500) for rate in intensity]
        end
    end
    draws = 512
    count_histogram(model, seed) =
        only(predictive_outbreak_counts(Xoshiro(seed), starts, schedule, model, years;
                                        draws, rule...)).predictive_counts
    forecasts = [count_histogram(model, seed + i) for (i, model) in enumerate(predictions)]
    expected = [only(annual_surveillance_outbreaks(starts, schedule, starts, model, years;
                                                   rule...)).expected.count for model in predictions]

    println(country)
    println("generating_expected_count\tevaluation_histogram\texact_agreement\tscore_one\tscore_two")
    for (i, generating_model) in enumerate(predictions)
        outcomes = count_histogram(generating_model, seed + 2 + i)
        mean_score(histogram) =
            sum(n * _fair_outbreak_count_score(count, histogram, draws) for (count, n) in outcomes) / draws
        scores = mean_score.(forecasts)
        println(join((expected[i], sort!(collect(outcomes)),
                      get(outcomes, expected[i], 0) / draws, scores...), '\t'))
    end
    println("forecast_expected_count\tforecast_histogram")
    for (count, forecast) in zip(expected, forecasts)
        println(join((count, sort!(collect(forecast))), '\t'))
    end
end

compare_count_predictions(:Japan, 100)
compare_count_predictions(:US, 200)
