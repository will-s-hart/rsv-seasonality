module M12SurveillanceSimulation

using Dates: Date, Day, dayofweek, value
using RSVSeasonality

export simulate_surveillance

_native_weekday(::Type{SentinelSites}) = 1  # Monday to Sunday
_native_weekday(::Type{ReportedTests}) = 7  # Sunday to Saturday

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
lie within the trajectory. Use `SentinelSites` with Monday starts for Japan
and PCR `ReportedTests` with Sunday starts for the US. See
`RSVSeasonality.simulate_weekly_surveillance` for the reporting link,
likelihood parameters and handling of exposure.

Return `first_day`, `trajectory` and the weekly rows from the index-based
simulator, with `week_start` and `week_end` added in the supplied order.
"""
function simulate_surveillance(rng, trajectory::RenewalTrajectory, first_day::Date,
                               week_starts::AbstractVector{Date},
                               exposure::Union{AbstractVector{SentinelSites},
                                               AbstractVector{ReportedTests}};
                               delay::DiscreteDelay, reporting_rate, dispersion::Real)
    start_weekday = _native_weekday(eltype(exposure))
    all(start -> dayofweek(start) == start_weekday, week_starts) ||
        throw(ArgumentError("observation weeks must start on the stream's native weekday"))

    weeks = map(week_starts) do start
        day = value(start - first_day) + 1
        return day:(day + 6)
    end
    rows = RSVSeasonality.simulate_weekly_surveillance(rng, trajectory, weeks, exposure;
                                                      delay, reporting_rate, dispersion)
    weekly = map(week_starts, rows) do start, row
        return (; week_start=start, week_end=start + Day(6), row...)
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
