using Dates
using RSVSeasonality
using Test

function mock_outbreak_counts(id, country_code, observed, unconstrained, monotonic)
    return [(; id, country_code, year, observed, unconstrained, monotonic)
            for (year, observed, unconstrained, monotonic) in
            zip(2013:2016, observed, unconstrained, monotonic)]
end

@testset "Synthetic criteria for interpreting the climate comparison" begin
    counts = vcat(
        mock_outbreak_counts("JP-01", "JP", (2, 2, 3, 1), (2, 1, 1, 3), (1, 1, 2, 2)),
        mock_outbreak_counts("JP-02", "JP", (1, 1, 1, missing), (1, 1, 2, 1), (1, 1, 1, 0)),
        mock_outbreak_counts("hhs1", "US", (1, 1, 2, 1), (1, 1, 1, 0), (1, 0, 1, 1)),
    )
    locations = [(id, country, 2013:2016) for (id, country) in
                 (("JP-01", "JP"), ("JP-02", "JP"), ("hhs1", "US"))]
    start_date(country) = country == "JP" ? Date(2013, 1, 7) : Date(2013, 1, 6)
    native_key(id, start, index) = (id, start + Day(7 * (index - 1)), start + Day(7 * index - 1))
    coverage = map(locations) do (id, country_code, years)
        weeks = Dict(native_key(id, start_date(country_code), index) => true for index in 1:2)
        (; id, country_code, years, weeks)
    end
    second_japan_week = native_key("JP-02", start_date("JP"), 2)

    function scores(japan_gain, us_gain; omit_prediction=nothing, omit_target=nothing,
                    omit_observation=nothing, shift_target=nothing, impossible_shared_week=nothing)
        return map(locations) do (id, country, _)
            japan = country == "JP"
            start = start_date(country)
            dates = start:Day(1):(start + Day(20))
            weeks = GeographicWeek{Date}[]
            observations = Dict()
            free = Dict()
            mono = Dict()
            observed = japan ? JapanObservation(0, SentinelSites(1, ReportingComplete)) :
                               USObservation(PCR, 1, ReportedTests(PCR, 1))
            distribution(logmass) = japan ? NB2(expm1(-logmass), 1) : BetaBinomialPositivity(exp(logmass), 4)
            gain = japan ? japan_gain : us_gain
            for index in 1:2
                key = native_key(id, start, index)
                key == omit_target && continue
                if key == shift_target
                    index += 1
                    key = native_key(id, start, index)
                end
                days = (7 * (index - 1) + 1):(7 * index)
                push!(weeks, GeographicWeek(key[2], key[3], days, 1))
                if key == omit_observation
                    observations[key] = missing
                    continue
                end
                observations[key] = observed
                if key != omit_prediction
                    free[key] = (; denominator=1, distribution=distribution(-one(gain) + gain))
                end
                shared_logmass = key == impossible_shared_week ? -Inf : -one(gain)
                mono[key] = (; denominator=1, distribution=distribution(shared_logmass))
            end
            target = GeographicTarget(id, country, dates, (), missing, true, weeks)
            return score_geographic_predictions(target, observations, free, mono)
        end
    end

    training = (; cold_dry=true, hot_humid=true, cutoff=0.10, scores=scores(0.03, 0.03))
    geographic = scores(0.02, 0.0)
    function compare(annual=counts; plan=coverage, primary=training, rainfall=training, baseline=training,
                     held_out=geographic, simulation_complete=true)
        return interpret_climate_comparison(annual; coverage=plan, training=primary, rainfall,
            japan_baseline=baseline, geographic=held_out, simulation_complete)
    end

    supported = compare()
    @test supported.conclusion === :supported
    @test supported.fits_equivalent
    @test supported.primary.gain ≈ 0.18
    @test supported.held_out.US.gain == 0
    @test supported.free_agrees === true
    @test supported.mono_agrees === true
    @test supported.country_counts.US.unconstrained.two.observed_locations == 0
    @test supported.location_counts["JP-02"].observed.unavailable_years == 1

    no_hot_humid_rise = merge(training, (; hot_humid=false))
    tied_cutoff = merge(training, (; cutoff=supported.primary.gain))
    tied = compare(; primary=tied_cutoff)
    @test tied.primary.clears_cutoff === false
    @test tied.conclusion === :unnecessary
    negative_gain = merge(training, (; cutoff=-0.5, scores=scores(-0.01, -0.01)))
    @test compare(; primary=negative_gain).conclusion === :unnecessary
    @test compare(; primary=merge(training, (; cold_dry=false))).conclusion === :unnecessary
    @test compare(; primary=no_hot_humid_rise).conclusion === :unnecessary
    rainy = compare(; rainfall=merge(training, (; hot_humid=false)))
    @test rainy.rainfall_removes_hot_humid_rise === true
    @test rainy.conclusion === :unnecessary
    @test compare(; baseline=tied_cutoff).conclusion === :unnecessary
    @test compare(; baseline=merge(training, (; cold_dry=false))).conclusion === :unnecessary

    country_difference = merge(training, (; scores=scores(0.08, -0.04)))
    @test compare(; primary=country_difference, rainfall=tied_cutoff).conclusion === :unresolved
    @test compare(; held_out=scores(0.02, -0.01)).conclusion === :unresolved
    @test compare(; held_out=geographic[1:2]).conclusion === :unresolved
    missing_prediction = scores(0.02, 0.0; omit_prediction=second_japan_week)
    @test compare(; held_out=missing_prediction).conclusion === :unresolved

    for defective_scores in (
        scores(0.03, 0.03; omit_target=second_japan_week),
        scores(0.03, 0.03; omit_prediction=second_japan_week),
        scores(0.03, 0.03; omit_observation=second_japan_week),
        scores(0.03, 0.03; shift_target=second_japan_week),
    )
        defective = merge(training, (; scores=defective_scores))
        rainfall_result = compare(; rainfall=defective)
        @test rainfall_result.conclusion === :unresolved
        @test !rainfall_result.with_rainfall.countries.JP.complete
        @test ismissing(rainfall_result.with_rainfall.gain)
        @test compare(; primary=defective).conclusion === :unresolved
        @test compare(; baseline=defective).conclusion === :unresolved
        @test compare(; held_out=defective_scores).conclusion === :unresolved
    end
    missing_target = merge(training, (; scores=scores(0.03, 0.03; omit_target=second_japan_week)))
    @test missing_target.scores[2].complete_comparison
    coverage_report = compare(; rainfall=missing_target).with_rainfall.countries.JP.coverage["JP-02"]
    @test coverage_report.expected_weeks == 2
    @test coverage_report.omitted_weeks == 1
    shifted = scores(0.02, 0.0; shift_target=second_japan_week)
    @test compare(; held_out=shifted).held_out.JP.coverage["JP-02"].unexpected_weeks == 1
    marked_missing = merge(training, (; scores=scores(0.03, 0.03; omit_observation=second_japan_week)))
    @test compare(; rainfall=marked_missing).with_rainfall.countries.JP.coverage["JP-02"].observation_mismatches == 1

    # A known missing observation remains on the calendar for every comparison.
    available_plan = copy(coverage)
    available_plan[2] = merge(coverage[2], (; weeks=merge(coverage[2].weeks, Dict(second_japan_week => false))))
    known_missing = compare(; plan=available_plan, primary=marked_missing, rainfall=marked_missing,
        baseline=marked_missing, held_out=scores(0.02, 0.0; omit_observation=second_japan_week))
    @test known_missing.conclusion === :supported
    @test known_missing.held_out.JP.coverage["JP-02"].planned_unavailable_weeks == 1
    @test known_missing.held_out.JP.coverage["JP-02"].omitted_weeks == 0
    @test compare(; plan=available_plan, primary=marked_missing, rainfall=missing_target,
        baseline=marked_missing, held_out=scores(0.02, 0.0; omit_observation=second_japan_week)).
        conclusion === :unresolved

    # The annual plan still expects both locations and all their count years.
    omitted_count = compare(counts[2:end])
    @test omitted_count.conclusion === :unresolved
    @test ismissing(omitted_count.free_agrees) && ismissing(omitted_count.mono_agrees)
    @test omitted_count.location_counts["JP-01"].omitted_years == 1
    @test compare(counts[2:end]; primary=tied_cutoff).conclusion === :unresolved
    @test compare(counts[1:8]).location_counts["hhs1"].omitted_years == 4
    @test_throws ArgumentError compare(; plan=[merge(coverage[1], (; years=2013:2015)); coverage[2:end]])
    @test_throws ArgumentError compare(vcat(counts, [counts[1]]))
    @test_throws ArgumentError compare(vcat(counts, [merge(counts[1], (; year=2017))]))
    @test compare(; simulation_complete=false).conclusion === :unresolved
    @test compare(; baseline=missing).conclusion === :unresolved
    @test compare(; primary=tied_cutoff, baseline=missing).conclusion === :unnecessary
    @test compare(; primary=merge(training, (; cutoff=missing))).conclusion === :unresolved
    @test compare(; primary=merge(training, (; cold_dry=missing))).conclusion === :unresolved
    @test compare(; primary=merge(training, (; scores=missing))).conclusion === :unresolved

    missing_fitted_count = [row.id == "JP-02" && row.year == 2016 ? merge(row, (; unconstrained=missing)) : row
                            for row in counts]
    missed_second = [row.id == "JP-01" ? merge(row, (; monotonic=1)) : row for row in counts]
    no_observed_second = [row.id == "JP-01" ? merge(row, (; observed=1)) : row for row in counts]
    @test compare(missing_fitted_count).conclusion === :unresolved
    @test compare(missed_second; primary=tied_cutoff).conclusion === :unresolved
    @test compare(no_observed_second).conclusion === :unresolved
    @test compare(no_observed_second; primary=tied_cutoff).conclusion === :unresolved

    generic = merge(training, (; cutoff=big"0.05", scores=scores(big"0.03", big"0.03")))
    @test compare(; primary=generic).primary.gain isa BigFloat
    @test compare(; primary=generic).conclusion === :supported

    @testset "Local climate shapes on common weather" begin
        weather = (cold_dry=true, intermediate=true, hot_humid=false)
        plan = [merge(location, (; supported_weather=location.country_code == "JP" ? weather :
                                                (cold_dry=false, intermediate=true, hot_humid=true)))
                for location in coverage]
        effects = Dict(
            "JP-01" => (cold_dry=0.0, intermediate=0.125),
            "JP-02" => (cold_dry=2.0, intermediate=2.0, hot_humid=20.0),
            "hhs1" => (intermediate=0.0, hot_humid=30.0),
        )
        local_scores = scores(0.05, -0.02)
        assess(; locations=plan, fitted=effects, paired=local_scores, cutoff=0.10,
               minimum_difference=log1p(0.10)) =
            compare_local_climate_responses(locations; effects=fitted, scores=paired, cutoff, minimum_difference)

        result = assess()
        @test result.gain ≈ 0.16
        @test result.gain == result.local_loglik - result.shared_loglik
        @test result.countries.US.gain < 0
        @test result.largest_difference == 0.125
        @test result.contrasts[1].locations == ("JP-02", "JP-01")
        @test count(contrast -> contrast.comparable, result.contrasts) == 1
        @test result.detected === true
        @test assess(; minimum_difference=0.125).detected === true
        @test assess(; minimum_difference=0.126).detected === false
        @test assess(; cutoff=result.gain).detected === false
        @test ismissing(assess(; cutoff=missing).detected)
        @test assess(; paired=scores(0.0, 0.0), cutoff=-0.10).detected === false

        first_us_week = native_key("hhs1", start_date("US"), 1)
        paired = scores(0.05, -0.02; impossible_shared_week=first_us_week)
        us_score = last(paired)
        @test us_score.complete_comparison
        @test us_score.gain == Inf
        @test ismissing(detects_local_climate_difference(us_score.gain, result.cutoff, true))
        @test ismissing(assess(; paired).detected)
        for nonfinite in (Inf, -Inf, NaN)
            @test ismissing(detects_local_climate_difference(nonfinite, result.cutoff, false))
            @test ismissing(detects_local_climate_difference(result.gain, nonfinite, true))
        end

        shifts_only = copy(effects)
        shifts_only["JP-02"] = (cold_dry=2.0, intermediate=2.125)
        @test assess(; fitted=shifts_only).largest_difference == 0
        @test assess(; fitted=shifts_only).detected === false
        @test ismissing(assess(; fitted=shifts_only, paired=missing).detected)
        unknown_effects = Dict("JP-01" => effects["JP-01"])
        @test ismissing(assess(; fitted=unknown_effects, cutoff=1.0).detected)
        @test ismissing(assess(; fitted=missing).detected)
        @test ismissing(assess(; fitted=Dict("JP-01" => effects["JP-01"], "JP-02" => missing)).detected)
        no_overlap = [merge(location, (; supported_weather=merge(weather, (; intermediate=false))))
                      for location in plan]
        @test ismissing(assess(; locations=no_overlap).detected)
        @test ismissing(assess(; paired=local_scores[1:2]).detected)
        @test ismissing(assess(; paired=scores(0.05, -0.02; omit_prediction=second_japan_week)).gain)
        @test ismissing(assess(; paired=scores(0.05, -0.02; shift_target=second_japan_week)).gain)
        available_local = [merge(location, (; supported_weather=plan[i].supported_weather))
                           for (i, location) in enumerate(available_plan)]
        @test assess(; locations=available_local,
            paired=scores(0.05, -0.02; omit_observation=second_japan_week)).detected === true

        println("In the synthetic local comparison, a ", round(100 * expm1(result.largest_difference); digits=1),
                "% difference in climate multipliers and a gain of ", round(result.gain; digits=2),
                " log units clear the shape and fit thresholds. With a level shift the shape difference is zero.")
    end

    println("Across six paired weeks, the synthetic training gain is ",
            round(supported.primary.gain; digits=3), " log units. Both models reproduce the recurring ",
            "outbreak pattern. The comparison is ", supported.conclusion, " above the cutoff, ",
            tied.conclusion, " at the cutoff, and ",
            compare(; held_out=scores(0.02, -0.01)).conclusion,
            " when the monotonic model predicts the US locations better.")
end

@testset "Four-season outbreak agreement by reported group and country" begin
    second_outbreaks = (3, 2, 2, 1)
    first_outbreaks = (1, 2, 1, 1)
    no_second = (1, 1, 2, 1)
    free_second = (1, 1, 2, 3)
    mono_second = (1, 3, 1, 2)
    free_first = (1, 1, 1, 0)
    mono_first = (0, 1, 1, 1)
    extra_outbreaks = (0, 1, 1, 3)

    counts = vcat(
        mock_outbreak_counts("JP-two-1", "JP", second_outbreaks, free_second, mono_second),
        mock_outbreak_counts("JP-two-2", "JP", second_outbreaks, free_second, no_second),
        mock_outbreak_counts("US-two-1", "US", (0, 3, 2, 3), no_second, mono_second),
        [mock_outbreak_counts("$country-one-$i", country, first_outbreaks,
                              i == 5 ? extra_outbreaks : free_first, i == 4 ? extra_outbreaks : mono_first)
         for country in ("JP", "US") for i in 1:5]...,
        mock_outbreak_counts("JP-mixed", "JP", (2, 3, 1, 1), (missing, 1, 1, 1), (1, missing, 2, 2)),
        mock_outbreak_counts("US-mixed", "US", (0, 1, 0, missing), (1, 1, 1, 1), (3, 3, 3, 3)),
    )
    coverage = [(; id, country_code, years=2013:2016, weeks=Dict())
                for (id, country_code) in unique((row.id, row.country_code) for row in counts)]
    agreement(rows=counts; plan=coverage) = interpret_climate_comparison(rows; coverage=plan)
    boundary = agreement()
    for model in (:unconstrained, :monotonic)
        jp = getproperty(boundary.country_counts.JP, model)
        us = getproperty(boundary.country_counts.US, model)
        @test jp.one.observed_locations == us.one.observed_locations == 5
        @test jp.one.matched_locations == us.one.matched_locations == 4
        @test jp.two.observed_locations == 2
        @test us.two.observed_locations == 1
        @test jp.two.matched_locations + us.two.matched_locations == 2
        @test jp.two.unavailable_locations == us.two.unavailable_locations == 0
    end
    @test boundary.free_agrees === true
    @test boundary.mono_agrees === true
    @test boundary.country_counts.JP.mixed_locations == boundary.country_counts.US.mixed_locations == 1
    @test boundary.country_counts.JP.planned_years == 32
    @test boundary.country_counts.US.unavailable_observed_years == 1
    @test boundary.location_counts["JP-mixed"].reported_class === :mixed
    @test boundary.location_counts["US-mixed"].reported_class === :mixed
    @test ismissing(boundary.location_counts["JP-mixed"].unconstrained.agrees)
    @test ismissing(boundary.location_counts["JP-mixed"].monotonic.agrees)
    @test boundary.location_counts["JP-mixed"].unconstrained.unavailable_years == 1
    @test boundary.location_counts["JP-two-1"].reported_class === :two
    @test boundary.location_counts["JP-two-1"].observed.two_years == 3
    @test boundary.location_counts["JP-two-1"].unconstrained.two_years == 2
    @test boundary.location_counts["JP-two-1"].rows == counts[1:4]
    @test boundary.location_counts["US-one-5"].reported_class === :one
    @test boundary.location_counts["US-one-5"].unconstrained.agrees === false

    fewer_twos = [row.id == "JP-two-1" && row.year == 2016 ? merge(row, (; unconstrained=0)) : row
                  for row in counts]
    fewer_twos_result = agreement(fewer_twos)
    @test fewer_twos_result.free_agrees === false
    @test fewer_twos_result.mono_agrees === true

    # Pooled one-outbreak agreement still reaches 80%, but Japan fails its own threshold.
    fewer_jp_ones = [row.id == "JP-one-1" && row.year == 2013 ? merge(row, (; unconstrained=2)) :
                     row.id == "US-one-5" && row.year == 2016 ? merge(row, (; unconstrained=1)) : row
                     for row in counts]
    fewer_jp_ones_result = agreement(fewer_jp_ones)
    @test fewer_jp_ones_result.country_counts.JP.unconstrained.one.matched_locations == 3
    @test fewer_jp_ones_result.country_counts.US.unconstrained.one.matched_locations == 5
    @test fewer_jp_ones_result.free_agrees === false
    @test fewer_jp_ones_result.mono_agrees === true

    fewer_us_ones = [row.id == "US-one-1" && row.year == 2014 ? merge(row, (; monotonic=3)) :
                     row.id == "JP-one-4" && row.year == 2016 ? merge(row, (; monotonic=1)) : row
                     for row in counts]
    fewer_us_ones_result = agreement(fewer_us_ones)
    @test fewer_us_ones_result.country_counts.JP.monotonic.one.matched_locations == 5
    @test fewer_us_ones_result.country_counts.US.monotonic.one.matched_locations == 3
    @test fewer_us_ones_result.free_agrees === true
    @test fewer_us_ones_result.mono_agrees === false

    missing_fits = [row.id == "JP-one-1" && row.year == 2016 ? merge(row, (; unconstrained=missing)) :
                    row.id == "US-two-1" && row.year == 2013 ? merge(row, (; monotonic=missing)) : row
                    for row in counts]
    missing_results = agreement(missing_fits)
    @test ismissing(missing_results.free_agrees)
    @test ismissing(missing_results.mono_agrees)
    @test missing_results.country_counts.JP.unconstrained.one.unavailable_locations == 1
    @test missing_results.country_counts.US.monotonic.two.unavailable_locations == 1

    nowhere_recurrent_two = [occursin("-two-", row.id) && row.year in (2014, 2015) ?
                            merge(row, (; observed=0)) : row for row in counts]
    @test ismissing(agreement(nowhere_recurrent_two).free_agrees)
    @test ismissing(agreement(nowhere_recurrent_two).mono_agrees)
    us_twos_only = [row.country_code == "JP" && occursin("-two-", row.id) && row.year in (2014, 2015) ?
                   merge(row, (; observed=0)) : row for row in counts]
    @test agreement(us_twos_only).free_agrees === false
    @test agreement(us_twos_only).mono_agrees === true

    no_us_ones = [row.country_code == "US" && occursin("-one-", row.id) && row.year in (2014, 2015) ?
                  merge(row, (; observed=0)) : row for row in counts]
    no_us_one_result = agreement(no_us_ones)
    @test no_us_one_result.country_counts.US.unconstrained.one.observed_locations == 0
    @test no_us_one_result.free_agrees === true
    @test no_us_one_result.mono_agrees === true

    omitted = agreement(filter(row -> row.id != "JP-two-2", counts))
    @test omitted.country_counts.JP.omitted_years == 4
    @test ismissing(omitted.location_counts["JP-two-2"].reported_class)
    @test ismissing(omitted.free_agrees) && ismissing(omitted.mono_agrees)
    mixed_row_omitted = agreement(filter(row -> (row.id, row.year) != ("JP-mixed", 2013), counts))
    @test mixed_row_omitted.country_counts.JP.omitted_years == 1
    @test ismissing(mixed_row_omitted.free_agrees) && ismissing(mixed_row_omitted.mono_agrees)

    println("In the synthetic boundary example, both models reproduce two of three recurring ",
            "multiple-outbreak locations and four of five recurring single-outbreak locations ",
            "in each country. Agreement is unavailable when fitted counts are missing at scored ",
            "locations or no location has recurring multiple outbreaks.")
end
