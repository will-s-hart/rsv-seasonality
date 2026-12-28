module M12SurveillanceSimulation

using Dates: Date, Day, dayofweek, value
using RSVSeasonality

export simulate_surveillance

_native_weekday(::Type{SentinelSites}) = 1  # Monday to Sunday
_native_weekday(::Type{ReportedTests}) = 7  # Sunday to Saturday

function _draw_week(rng, signal, sites::SentinelSites, dispersion)
    n = sites.network_sites
    if ismissing(n)
        return (; expected_count=missing, model=missing, observation=JapanObservation(missing, sites))
    end
    model = NB2(n * signal, dispersion)
    observation = JapanObservation(sample_reports(rng, model), sites)
    return (; expected_count=model.mu, model, observation)
end

function _draw_week(rng, signal, tests::ReportedTests, dispersion)
    n = tests.tests
    if ismissing(n) || iszero(n)
        return (; expected_count=n, model=missing, observation=USObservation(PCR, n, tests))
    end
    model = BetaBinomialPositivity(conditional_test_positivity(signal, n), dispersion)
    observation = USObservation(PCR, sample_positives(rng, n, model), tests)
    return (; expected_count=n * model.p, model, observation)
end

"""
    simulate_surveillance(rng, trajectory, first_day, week_starts, exposure;
                          delay, reporting_rate, dispersion)
    simulate_surveillance(rng, model, log_reproduction, demography, initial,
                          first_day, week_starts, exposure;
                          waning, importation=0, delay, reporting_rate, dispersion)

Generate one location's weekly surveillance counts with a caller-owned random
number generator. Supply an existing renewal trajectory to reuse the same
infections across reporting scenarios, or generate it from the daily log
reproduction potential (including the baseline, climate and any other
transmission effects), demography, opening state and daily waning probability.

`first_day` dates model day 1. Supply distinct native week start dates and one
exposure per week in the same order. The full seven days of each week must
lie within the trajectory. `delay` is the infection-to-observation delay.
`reporting_rate` is a finite nonnegative scalar or one value per model day.
It multiplies delayed infections on the observation day, before summing the
result over each week.

- Japan takes a vector of `SentinelSites` and Monday starts. Multiply the
  weekly reporting signal by the number of sites and draw from NB2 with
  shape `dispersion`. An unavailable site count gives a missing mean and
  response. A known network size is positive. The reporting-status field
  is retained, and the supplied rate accounts for any change in reporting.
- US takes a vector of PCR `ReportedTests` and Sunday starts. With weekly
  signal `A` and reported tests `n > 0`, draw PCR positives among `n` tests
  from the beta-binomial with probability `A / (A + n)` and concentration
  `dispersion`. Absent test counts give missing positives and mean. A
  zero-test week has zero positives and expected positives. Both cases
  have missing probability and use no random draw.

Return the dated trajectory and weekly rows in the supplied order. Each
row contains the week dates, delayed infections before reporting, the
reporting signal before the exposure link, the expected count and the
observation model and draw. The observation retains the supplied
denominator. Japan draws inherit the NB2 sampler's Poisson mean limit.
"""
function simulate_surveillance(rng, trajectory::RenewalTrajectory, first_day::Date,
                               week_starts::AbstractVector{Date},
                               exposure::Union{AbstractVector{SentinelSites},
                                               AbstractVector{ReportedTests}};
                               delay::DiscreteDelay, reporting_rate, dispersion::Real)
    length(week_starts) == length(exposure) ||
        throw(ArgumentError("supply one exposure per observation week"))
    allunique(week_starts) || throw(ArgumentError("observation week starts must be distinct"))
    start_weekday = _native_weekday(eltype(exposure))
    all(start -> dayofweek(start) == start_weekday, week_starts) ||
        throw(ArgumentError("observation weeks must start on the stream's native weekday"))
    if exposure isa AbstractVector{ReportedTests}
        all(tests -> tests.method == PCR, exposure) ||
            throw(ArgumentError("the US stream requires PCR test counts"))
    end
    RSVSeasonality._positive_dispersion(dispersion)

    weeks = map(week_starts) do start
        day = value(start - first_day) + 1
        return day:(day + 6)
    end
    delayed = delayed_infections(trajectory, delay)
    weekly_delayed = weekly_totals(delayed, weeks)
    signal = weekly_totals(delayed, weeks; ascertainment=reporting_rate)

    weekly = map(week_starts, exposure, weekly_delayed, signal) do start, denominator, total, mean_signal
        return (; week_start=start, week_end=start + Day(6), delayed_infections=total,
                reporting_signal=mean_signal, _draw_week(rng, mean_signal, denominator, dispersion)...)
    end
    return (; first_day, trajectory, weekly)
end

function simulate_surveillance(rng, model::RenewalModel, log_reproduction,
                               demography::Demography, initial::InitialState,
                               first_day::Date, week_starts, exposure;
                               waning::Real, importation=0, delay::DiscreteDelay,
                               reporting_rate, dispersion::Real)
    trajectory = simulate_renewal(model, log_reproduction, demography, initial; waning, importation)
    return simulate_surveillance(rng, trajectory, first_day, week_starts, exposure;
                                 delay, reporting_rate, dispersion)
end

end
