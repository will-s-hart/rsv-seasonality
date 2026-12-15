module PilotRecoveryObservations

using Dates: Date, Day, dayofweek
using Random: Xoshiro
using RSVSeasonality: NB2, BetaBinomialPositivity, JapanObservation, SentinelSites,
                     USObservation, ReportedTests, PCR, sample_reports, sample_positives

export draw_pilot_recovery_observations

const TRAINING_START = Date(2013, 1, 1)
const TUNING_START = Date(2017, 1, 1)
const TUNING_END = Date(2017, 12, 31)
const REPORTING_SHIFT_START = Date(2016, 7, 1)
const REPORTING_SHIFT_MULTIPLIER = 1.5

function native_week(location_id, week_start::Date, exposure)
    if location_id in ("JP-01", "JP-47")
        exposure isa SentinelSites && !ismissing(exposure.network_sites) ||
            throw(ArgumentError("a Japan recovery week needs a known sentinel network size"))
        expected_weekday = 1
    elseif location_id in ("hhs1", "hhs5")
        exposure isa ReportedTests && exposure.method == PCR &&
            !ismissing(exposure.tests) && exposure.tests > 0 ||
            throw(ArgumentError("a US recovery week needs a positive PCR test count"))
        expected_weekday = 7
    else
        throw(ArgumentError("unknown pilot location $location_id"))
    end
    dayofweek(week_start) == expected_weekday ||
        throw(ArgumentError("$location_id week starting $week_start does not use its native calendar"))
    week_end = week_start + Day(6)
    if TRAINING_START <= week_start && week_end < TUNING_START
        return week_end, "train"
    elseif TUNING_START <= week_start && week_end <= TUNING_END
        return week_end, "tune"
    end
    throw(ArgumentError("$location_id week starting $week_start is outside a complete training or tuning week"))
end

function recovery_model(week, exposure::SentinelSites, japan_shape, pcr_concentration, shift)
    model = NB2(week.expected, japan_shape)
    if shift && week.week_start >= REPORTING_SHIFT_START
        return NB2(REPORTING_SHIFT_MULTIPLIER * model.mu, model.phi)
    end
    return model
end

recovery_model(week, exposure::ReportedTests, japan_shape, pcr_concentration, shift) =
    BetaBinomialPositivity(week.expected, pcr_concentration)

draw_observation(rng, exposure::SentinelSites, model::NB2) =
    JapanObservation(sample_reports(rng, model), exposure)

draw_observation(rng, exposure::ReportedTests, model::BetaBinomialPositivity) =
    USObservation(PCR, sample_positives(rng, exposure.tests, model), exposure)

"""
    draw_pilot_recovery_observations(seed, weeks; japan_shape, pcr_concentration,
                                    replicates=10, japan_reporting_shift=false)

Draw weekly observations from one fixed pilot trajectory. Each input row has
`location_id`, `week_start::Date`, `exposure` and `expected`. For Japan, give a
`SentinelSites` exposure and an expected count that already includes its site
offset. For the US, give `ReportedTests` for PCR and a conditional positivity
probability. Supply only eligible native weeks wholly within training or tuning.
The input contains the observation design and fitted expectations, without
observed case or positive counts.

Return a vector of replicates in input week order. Each output row has the
original location and native week bounds, `strict_period` (`"train"` or `"tune"`)
and an `observation` usable in the existing likelihoods. PCR source outlier flags
are omitted because the baseline uses every tested complete week.

Call once per scenario with an explicit, separate seed for reproducibility in
any execution order. The same observation laws apply to fitted null and neural
trajectories. With `japan_reporting_shift=true`, multiply Japan means by 1.5
for weeks starting on or after 1 July 2016 while keeping NB2 shape, PCR laws,
denominators and the supplied trajectory fixed. This matches the ascertainment
shift used in `synthetic_reporting_generation.jl`.
"""
function draw_pilot_recovery_observations(seed::Integer, weeks; japan_shape, pcr_concentration,
                                          replicates::Integer=10, japan_reporting_shift::Bool=false)
    seed >= 0 && !(seed isa Bool) || throw(ArgumentError("seed must be a nonnegative integer"))
    replicates > 0 && !(replicates isa Bool) ||
        throw(ArgumentError("replicates must be a positive integer"))
    isempty(weeks) && throw(ArgumentError("supply at least one pilot recovery week"))

    seen = Set{Tuple{String,Date}}()
    design = map(weeks) do week
        (; location_id, week_start, exposure) = week
        week_end, strict_period = native_week(location_id, week_start, exposure)
        key = (location_id, week_start)
        key in seen && throw(ArgumentError("duplicate recovery week for $location_id on $week_start"))
        push!(seen, key)
        model = recovery_model(week, exposure, japan_shape, pcr_concentration, japan_reporting_shift)
        return (; location_id, week_start, week_end, strict_period, exposure, model)
    end

    rng = Xoshiro(seed)
    return map(1:replicates) do _
        map(design) do week
            (; location_id, week_start, week_end, strict_period, exposure, model) = week
            observation = draw_observation(rng, exposure, model)
            return (; location_id, week_start, week_end, strict_period, observation)
        end
    end
end

end
