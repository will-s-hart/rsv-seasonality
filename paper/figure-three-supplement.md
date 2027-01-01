# Outbreak counts and timing after changing climate or susceptibility

We compare the fitted neural climate effect with four changes. The model
has no climate effect, a monotonic climate effect, the rise in hot and humid
conditions removed, or a fixed susceptible proportion. In Japan we count
outbreaks in the expected weekly cases per sentinel site. In the US we use
expected weekly PCR test positivity. In each location all five series use
the seasons defined by that location's reports. We apply the same outbreak
rule to every series. [Outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026)

Each comparison uses the fitted and altered series from the same resampling
draw. The count table gives the fraction of draws with both counts known
for each observed change in count. It also gives the fraction of all
planned draws in which that change was documented. For the change from
two outbreaks to one, the table gives bounds that assign unresolved draws
to that change only when their available counts allow it.

The timing table gives intervals for the midpoints of the first and second
outbreak weeks, in calendar order, and for the second peak's height divided
by the first. Heights are from the centred three-week mean. Each 95% interval
uses the empirical quantiles of the resampling draws in which that quantity
is defined. A draw can contribute a height ratio when a peak date is
missing. The table shows how many draws had failed fits, unavailable
scenarios or counts, absent peaks, or peaks whose dates or relative heights
could not be determined. Zero outbreaks is a known count.

## Export the tables

Load [the exporter](../scripts/m13_figure_three_supplement.jl) in a Julia
session started with `julia --startup-file=no --project=.`. Use one call per
fitted neural model. The input can be made directly from the existing
scenario trajectories. Here `locations` supplies each location's identifier,
country code, surveillance weeks, the calendar date of model day 1 and
the report-defined `years` returned by `outbreak_years`. Each entry of
`paired_trajectories` holds the five trajectories for each location in that
draw, keyed by location identifier. Keep entries in plan order and use
`missing` for a failed neural refit. Use the refit diagnostics to supply
`monotonic_fit_failed` in the same draw order. If both fits failed in one
draw, the tables record the neural fit failure.

```julia
using RSVSeasonality: second_outbreak_surveillance, seasonal_outbreaks
include("scripts/m13_figure_three_supplement.jl")

seasons = Dict((loc.id, year) => (; days, day_one=loc.day_one)
               for loc in locations for (year, days) in loc.years)
annual_refits = map(paired_trajectories) do trajectories
    ismissing(trajectories) && return missing
    annual = Dict()
    for loc in locations
        haskey(trajectories, loc.id) || continue
        for row in second_outbreak_surveillance(trajectories[loc.id], loc.weeks, loc.years;
                                                loc.country_code, counter=seasonal_outbreaks)
            annual[(loc.id, row.year)] = row
        end
    end
    return annual
end

FigureThreeSupplement.write_figure_three_supplement(
    output_directory, annual_refits, seasons; planned_draws, monotonic_fit_failed,
)
```

Use the prescribed draw count from the resampling plan for `planned_draws`.
Annual rows can also be supplied as dictionaries in the same format. An
omitted location and season has an unavailable count. A missing scenario
value represents an unavailable trajectory, such as a hot and humid cap
without weather near the required reference or fixed susceptibility without
a baseline that balances incidence. A scenario that produced a trajectory
but lacks a complete year has an annual row with a missing count.

`count_transitions.csv` lists the observed count pairs and always includes
the comparison from two outbreaks to one. `peak_intervals.csv` has one row
per location, season, scenario and quantity. Its interval endpoints use ISO
dates for peak timing and a dimensionless number for relative height. Blank
values indicate an unavailable estimate. Record the export command and the
identities of the upstream runs with the final analysis.
