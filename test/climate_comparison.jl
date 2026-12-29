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
    locations = unique([(row.id, row.country_code) for row in counts])

    function scores(japan_gain, us_gain; omit_prediction="")
        return map(locations) do (id, country)
            japan = country == "JP"
            start = japan ? Date(2013, 1, 7) : Date(2013, 1, 6)
            dates = start:Day(1):(start + Day(6))
            week = GeographicWeek(first(dates), last(dates), 1:7, 1)
            target = GeographicTarget(id, country, dates, (), missing, true, [week])
            key = (id, week.start_date, week.end_date)
            observed = japan ? JapanObservation(0, SentinelSites(1, ReportingComplete)) :
                               USObservation(PCR, 1, ReportedTests(PCR, 1))
            distribution(logmass) = japan ? NB2(expm1(-logmass), 1) : BetaBinomialPositivity(exp(logmass), 4)
            gain = japan ? japan_gain : us_gain
            free = Dict(key => (; denominator=1, distribution=distribution(-one(gain) + gain)))
            mono = Dict(key => (; denominator=1, distribution=distribution(-one(gain))))
            return score_geographic_predictions(target, Dict(key => observed),
                                                id == omit_prediction ? missing : free, mono)
        end
    end

    training = (; cold_dry=true, hot_humid=true, cutoff=0.05, scores=scores(0.03, 0.03))
    geographic = scores(0.02, 0.0)
    function compare(annual=counts; primary=training, rainfall=training, baseline=training,
                     held_out=geographic, simulation_complete=true)
        return interpret_climate_comparison(annual; training=primary, rainfall,
            japan_baseline=baseline, geographic=held_out, simulation_complete)
    end

    supported = compare()
    @test supported.conclusion === :supported
    @test supported.fits_equivalent
    @test supported.primary.gain ≈ 0.09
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
    @test compare(; held_out=scores(0.02, 0.0; omit_prediction="JP-02")).conclusion === :unresolved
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
    @test compare(at_boundary).free_agrees === true
    location_missed = [row.id == "JP-02" && row.observed === 2 ?
                       merge(row, (; unconstrained=1)) :
                       row.id == "JP-01" && row.year == 2017 ?
                       merge(row, (; unconstrained=2)) : row for row in at_boundary]
    @test compare(location_missed).free_agrees === false

    generic = merge(training, (; cutoff=big"0.05", scores=scores(big"0.03", big"0.03")))
    @test compare(; primary=generic).primary.gain isa BigFloat
    @test compare(; primary=generic).conclusion === :supported

    println("Across 3 paired weeks, the synthetic training gain is ",
            round(supported.primary.gain; digits=3), ", cutoff ", training.cutoff,
            ", and exact match for every observed one- or two-outbreak year. ",
            "The rule returns ", supported.conclusion, ", ", tied.conclusion,
            " at the cutoff, and ", compare(; held_out=scores(0.02, -0.01)).conclusion,
            " when the monotonic model predicts the US locations better.")
end
