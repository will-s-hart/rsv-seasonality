using Dates
using RSVSeasonality
using Test

@testset "Synthetic criteria for interpreting the climate comparison" begin
    counts = [
        (id="JP-01", country_code="JP", year=2014, observed=2, unconstrained=2, monotonic=2),
        (id="JP-02", country_code="JP", year=2015, observed=2, unconstrained=2, monotonic=2),
        (id="JP-01", country_code="JP", year=2015, observed=1, unconstrained=1, monotonic=1),
        (id="JP-02", country_code="JP", year=2014, observed=missing, unconstrained=1, monotonic=1),
        (id="hhs1", country_code="US", year=2014, observed=1, unconstrained=1, monotonic=1),
    ]
    locations = [("JP-01", "JP", 2014:2015), ("JP-02", "JP", 2014:2015), ("hhs1", "US", 2014:2014)]
    start_date(country) = country == "JP" ? Date(2013, 1, 7) : Date(2013, 1, 6)
    native_key(id, start, index) = (id, start + Day(7 * (index - 1)), start + Day(7 * index - 1))
    coverage = map(locations) do (id, country_code, years)
        weeks = Dict(native_key(id, start_date(country_code), index) => true for index in 1:2)
        (; id, country_code, years, weeks)
    end
    second_japan_week = native_key("JP-02", start_date("JP"), 2)

    function scores(japan_gain, us_gain; omit_prediction=nothing, omit_target=nothing,
                    omit_observation=nothing, shift_target=nothing)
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
                mono[key] = (; denominator=1, distribution=distribution(-one(gain)))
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
    @test supported.country_counts.US.unconstrained.two.observed_years == 0
    @test supported.location_counts["JP-02"].unavailable_observed_years == 1

    tied_cutoff = merge(training, (; cutoff=supported.primary.gain))
    tied = compare(; primary=tied_cutoff)
    @test tied.primary.clears_cutoff === false
    @test tied.conclusion === :unnecessary
    negative_gain = merge(training, (; cutoff=-0.5, scores=scores(-0.01, -0.01)))
    @test compare(; primary=negative_gain).conclusion === :unnecessary
    @test compare(; primary=merge(training, (; cold_dry=false))).conclusion === :unnecessary
    @test compare(; primary=merge(training, (; hot_humid=false))).conclusion === :unnecessary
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
    omitted_count = compare(counts[[1, 2, 4, 5]])
    @test omitted_count.conclusion === :unresolved
    @test ismissing(omitted_count.free_agrees) && ismissing(omitted_count.mono_agrees)
    @test omitted_count.location_counts["JP-01"].omitted_years == 1
    @test compare(counts[[1, 2, 4, 5]]; primary=tied_cutoff).conclusion === :unresolved
    @test compare(counts[1:4]).location_counts["hhs1"].omitted_years == 1
    @test_throws ArgumentError compare(vcat(counts, [merge(counts[1], (; year=2016))]))
    @test compare(; simulation_complete=false).conclusion === :unresolved
    @test compare(; baseline=missing).conclusion === :unresolved
    @test compare(; primary=tied_cutoff, baseline=missing).conclusion === :unnecessary
    @test compare(; primary=merge(training, (; cutoff=missing))).conclusion === :unresolved
    @test compare(; primary=merge(training, (; cold_dry=missing))).conclusion === :unresolved
    @test compare(; primary=merge(training, (; scores=missing))).conclusion === :unresolved

    missing_fitted_count = [row.id == "JP-02" ? merge(row, (; unconstrained=missing)) : row
                            for row in counts]
    missed_second = [row.observed === 2 ? merge(row, (; monotonic=1)) : row for row in counts]
    no_observed_second = [row.observed === 2 ? merge(row, (; observed=missing)) : row for row in counts]
    @test compare(missing_fitted_count).conclusion === :unresolved
    @test compare(missed_second; primary=tied_cutoff).conclusion === :unresolved
    @test compare(no_observed_second).conclusion === :unresolved
    @test compare(no_observed_second; primary=tied_cutoff).conclusion === :unresolved

    # Five eligible years include one mismatch across two locations. Losing
    # every match at either location fails the separate location requirement.
    at_boundary = vcat(counts, [merge(counts[1], (; year, unconstrained=year == 2017 ? 1 : 2))
                                for year in (2013, 2016, 2017)])
    boundary_plan = copy(coverage)
    boundary_plan[1] = merge(coverage[1], (; years=2013:2017))
    @test compare(at_boundary; plan=boundary_plan).free_agrees === true
    location_missed = [row.id == "JP-02" && row.observed === 2 ?
                       merge(row, (; unconstrained=1)) :
                       row.id == "JP-01" && row.year == 2017 ?
                       merge(row, (; unconstrained=2)) : row for row in at_boundary]
    @test compare(location_missed; plan=boundary_plan).free_agrees === false

    generic = merge(training, (; cutoff=big"0.05", scores=scores(big"0.03", big"0.03")))
    @test compare(; primary=generic).primary.gain isa BigFloat
    @test compare(; primary=generic).conclusion === :supported

    println("Across 6 paired weeks, the synthetic training gain is ",
            round(supported.primary.gain; digits=3), ", cutoff ", training.cutoff,
            ", and exact match for every observed one- or two-outbreak year. ",
            "The rule returns ", supported.conclusion, ", ", tied.conclusion,
            " at the cutoff, and ", compare(; held_out=scores(0.02, -0.01)).conclusion,
            " when the monotonic model predicts the US locations better.")
end
