using Dates: Date
using Random: Xoshiro
using RSVSeasonality
using Test

include(joinpath(@__DIR__, "..", "scripts", "pilot_recovery_observations.jl"))
using .PilotRecoveryObservations: draw_pilot_recovery_observations

@testset "Pilot recovery observation replicates" begin
    seed = 14
    japan_shape = 9.0
    pcr_concentration = 120.0
    laws = (; japan_shape, pcr_concentration)
    weeks = [
        (location_id="JP-01", week_start=Date(2016, 6, 27),
         exposure=SentinelSites(123, ReportingUnknown), expected=42.0),
        (location_id="JP-01", week_start=Date(2016, 7, 4),
         exposure=SentinelSites(128, ReportingUnknown), expected=52.0),
        (location_id="hhs1", week_start=Date(2017, 1, 1),
         exposure=ReportedTests(PCR, 700), expected=0.10),
        (location_id="hhs5", week_start=Date(2017, 12, 24),
         exposure=ReportedTests(PCR, 324), expected=0.15),
        (location_id="JP-47", week_start=Date(2017, 12, 25),
         exposure=SentinelSites(35, ReportingUnknown), expected=73.0),
    ]

    baseline = draw_pilot_recovery_observations(seed, weeks; laws...)
    shifted = draw_pilot_recovery_observations(seed + 1, weeks; laws..., japan_reporting_shift=true)
    earlier = draw_pilot_recovery_observations(seed + 1, weeks; laws...)
    @test length(baseline) == length(shifted) == 10
    @test baseline == draw_pilot_recovery_observations(seed, weeks; laws...)
    @test baseline != earlier

    bounds = [(Date(2016, 7, 3), "train"), (Date(2016, 7, 10), "train"),
              (Date(2017, 1, 7), "tune"), (Date(2017, 12, 30), "tune"),
              (Date(2017, 12, 31), "tune")]
    for replicate in vcat(baseline, shifted)
        @test [(row.location_id, row.week_start) for row in replicate] ==
              [(week.location_id, week.week_start) for week in weeks]
        @test [(row.week_end, row.strict_period) for row in replicate] == bounds
        @test all(row.observation.sites === week.exposure
                  for (row, week) in zip(replicate, weeks) if week.exposure isa SentinelSites)
        @test all(row.observation.denominator === week.exposure &&
                  0 <= row.observation.positives <= week.exposure.tests &&
                  ismissing(row.observation.source_outlier)
                  for (row, week) in zip(replicate, weeks) if week.exposure isa ReportedTests)
    end

    # Compare the sequence to direct package draws with fixed expected values.
    for (replicate, rng, multiplier) in ((first(baseline), Xoshiro(seed), 1.0),
                                         (first(shifted), Xoshiro(seed + 1), 1.5))
        counts = (sample_reports(rng, NB2(42.0, japan_shape)),
                  sample_reports(rng, NB2(52.0 * multiplier, japan_shape)),
                  sample_positives(rng, 700, BetaBinomialPositivity(0.10, pcr_concentration)),
                  sample_positives(rng, 324, BetaBinomialPositivity(0.15, pcr_concentration)),
                  sample_reports(rng, NB2(73.0 * multiplier, japan_shape)))
        @test Tuple(row.observation isa JapanObservation ? row.observation.cases :
                    row.observation.positives for row in replicate) == counts
    end

    japan, us = weeks[1], weeks[3]
    invalid = (
        (; japan..., week_start=Date(2012, 12, 31)),
        (; japan..., week_start=Date(2016, 12, 26)),
        (; japan..., week_start=Date(2018, 1, 1)),
        (; us..., week_start=Date(2017, 12, 31)),
        (; us..., week_start=Date(2017, 1, 2)),
        (; japan..., location_id="JP-99"),
        (; japan..., exposure=SentinelSites(missing, ReportingUnknown)),
        (; us..., exposure=ReportedTests(PCR, missing)),
        (; us..., exposure=ReportedTests(PCR, 0)),
        (; us..., exposure=ReportedTests(Antigen, 700)),
        (; us..., exposure=japan.exposure),
        (; japan..., expected=-1.0),
        (; us..., expected=1.01),
    )
    for week in invalid
        @test_throws ArgumentError draw_pilot_recovery_observations(seed, [week]; laws...)
    end
    @test_throws ArgumentError draw_pilot_recovery_observations(seed, [japan, japan]; laws...)
    @test_throws ArgumentError draw_pilot_recovery_observations(seed, []; laws...)
    @test_throws ArgumentError draw_pilot_recovery_observations(seed, weeks; laws..., replicates=0)
end

@testset "US PCR odds shift on complete native weeks" begin
    japan = (location_id="JP-01", week_start=Date(2016, 7, 4),
             exposure=SentinelSites(30, ReportingUnknown), expected=20.0)
    us = (location_id="hhs1", week_start=Date(2016, 6, 26),
          exposure=ReportedTests(PCR, 400), expected=0.3)
    after = (; us..., week_start=Date(2016, 7, 3))
    zero_p = (; after..., location_id="hhs5", expected=0.0)
    one_p = (; zero_p..., week_start=Date(2016, 7, 10), expected=1.0)
    shape, concentration = 9.0, 120.0
    seed = 202612173
    rng = Xoshiro(seed)
    shifted = only(draw_pilot_recovery_observations(seed, [japan, us, after, zero_p, one_p];
        japan_shape=shape, pcr_concentration=concentration, replicates=1, us_pcr_odds_shift=true))
    shifted_p = 0.3 / (0.3 + 1.5 * 0.7)
    @test shifted[1].observation.cases == sample_reports(rng, NB2(20.0, shape))
    @test shifted[2].observation.positives == sample_positives(rng, 400, BetaBinomialPositivity(0.3, concentration))
    @test shifted[3].observation.positives == sample_positives(rng, 400, BetaBinomialPositivity(shifted_p, concentration))
    @test shifted[4].observation.positives == 0
    @test shifted[5].observation.positives == 400
end
