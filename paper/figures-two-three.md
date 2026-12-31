# Figures 2 and 3. Climate effects and outbreak timing

The commands below fit a shared four-unit neural network to simulated surveillance
on the study weather, demography and reporting calendars for all 47 prefectures
and 10 HHS regions. It uses the proposed moderate effect with transmission
higher in both cold, dry and hot, humid conditions than at intermediate
conditions. It includes week-to-week reporting variation and local transmission
variation as in the study generator. The fitted model attributes changes in
reproduction potential to its shared weather response. The draw uses its own
seed outside the simulation study. All attempts use a slope penalty of one.
The figures illustrate the output from an unconverged fit. The worked example
still needs a converged fit with plausible surveillance and climate effects.

The final diagnostic fixes immunity at its generating duration of 300 days. The estimated-immunity attempt used the generating baseline
reproduction number, opening susceptible proportion, prehistory infection
rate and reporting scale as its starting values. It used the generic seeded
start for network weights, observation dispersions and immunity duration.
The fixed-immunity fit starts from that attempt's fitted network weights, the
generating local parameters and the generic observation dispersions. The
optimiser estimates the network, local parameters and observation dispersions
jointly. The generating values provide starting points for these diagnostics.
The run records give the starting coordinates and objective, the fitted
unpenalised likelihood, gradient and bound diagnostics. The reported times
include start preparation, compilation and diagnostics.

## Reproduce

Use the 2013–2017 full bundle from [#690](https://github.com/will-s-hart/rsv-seasonality/pull/690)
as `M9_BUNDLE` and choose a fresh scratch directory for `RUN_DIR`.
The first command generates the simulated reports and fits the model with
estimated immunity duration. The second command refits the same reports with
immunity fixed. To regenerate the figures from the saved fit, start at the
export command with `FIT_DIR` pointing to that fit. The simulation and fit
directories contain `run.toml` records with the seed, settings, input digests
and fit coordinates.

```sh
DIAGNOSTIC_DIR="$RUN_DIR/fit-estimated-immunity"
FIT_DIR="$RUN_DIR/fit-fixed-immunity"
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_figure_example.jl fit "$M9_BUNDLE" "$DIAGNOSTIC_DIR"
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_figure_example.jl refit "$DIAGNOSTIC_DIR" "$FIT_DIR"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl export "$FIT_DIR" "$RUN_DIR/summary"
Rscript paper/plot-figures-two-three.R "$RUN_DIR/summary" "$RUN_DIR" \
  JP-40 hhs4 JP-08 2014 "Simulated surveillance | Fixed immunity, fit did not converge"
```

Choose the two locations for Figure 2 and the location and year for Figure 3
using the final four arguments before the label. The season year is the year
in which the season begins. See `annual.csv` for the counts and for the dates
that delimit each location's seasons.

## Figure 2. Estimated climate effect and fitted surveillance

Panels A and B compare estimated and generating transmission multipliers.
The multiplier gives the proportional change in reproduction potential before
susceptible depletion. One corresponds to the geometric mean over the training
weather for the corresponding curve. Cells span 2 °C by 1 g/kg. Each mapped
cell averages the log effects of all member-days in that cell, weighting each
location equally and weighting states within HHS regions by daily population.
Blank cells contain no training weather. The maps share a colour scale which
saturates outside 0.74 to 1.35. Panel C gives the percentage change in
reproduction potential per 1 g/kg increase in specific humidity at exactly
5, 15 and 25 °C. Each point is placed halfway between its two humidity
endpoints. An increment is shown when both endpoints have at least seven
equivalent days in each of at least three shared calendar years in a
location. The support tables identify those locations and give the numbers
of prefectures and HHS regions contributing weather to each increment. Panels D and E show simulated weekly reports, their
generating mean and the fitted expectation. The two series use cases per
sentinel site and PCR test positivity, respectively. Week positions are the
midpoints of the native reporting weeks.

In the fixed-immunity fit, estimated positivity in HHS Region 4 was 7.4%
during the week of the largest generating peak of 2014, when the generating
mean was 26.9%. At 5 °C, the fitted effect of increasing specific humidity
from 3 to 4 g/kg was a 14.6% decrease in reproduction potential. The generating
effect was a 1.6% decrease.

## Figure 3. Susceptibility, transmission and outbreak timing

Panels A to C show the effective reproduction number, susceptible proportion
and weekly fitted surveillance in the same season. The effective reproduction
number multiplies the reproduction potential by the susceptible proportion.
The dotted horizontal line marks an effective reproduction number of one.
Points in C give the simulated reports. The scenario without climate sets the
climate multiplier to one. The cap applies at or above the supported joint
training mean in both inputs and caps state log multipliers before population
weighting. The fixed-susceptibility scenario averages the fitted proportions
over four annual cycles from the fitted opening. It balances incidence at
the same seasonal phase against the opening prehistory. Panel D gives the number of qualifying outbreaks and marks
peak-week midpoints. All scenarios use the years defined by the simulated
reports and apply the same [outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026).

In the fixed-immunity fit, Ibaraki had two fitted outbreaks in the season
beginning in 2014. The fitted winter peak was four weeks later than the peak
in the simulated reports. Removing climate yielded zero qualifying outbreaks.
Removing the hot, humid rise and fixing susceptibility each retained two.

The monotonic fit, location-specific effects, larger networks, fits of
similar likelihood and resampling intervals require further fits.

## Timing and convergence diagnostics

The first attempt on the same simulated reports took 18 min 21 s on eight
Julia threads. Its maximum absolute objective derivative was 0.00187 against
a tolerance of 0.0001. Twelve baseline reproduction numbers had active
upper bounds. In HHS Region 9 the baseline reproduction number also reached
its upper bound, but the likelihood derivative pointed towards the interior. The attempt missed several large peaks in HHS Region 4
and estimated a sharp drop in transmission in the coldest, driest weather,
where the generating effect rose. In Ibaraki, the fitted winter outbreak
peaked five weeks after the simulated reports in the 2014 season. Removing
the hot, humid rise changed that fit's outbreak count from two to one. The
private artifact index retains the endpoint, figures and run record for the
fitting-budget discussion. To rerun the original start, use the fit command
as it was at [the original review commit](https://github.com/will-s-hart/rsv-seasonality/commit/1a60d7690a63e8f6cdb5e49edab3e35a3479c2f0).

The next attempt on the same reports used the generating local parameters
as its start. Its running time was 19 min 54 s. It improved the likelihood
and captured more peaks in HHS Region 4, but still underestimated several
of them. Its maximum absolute objective derivative was 0.00864. Two
transformed parameters reached upper bounds despite likelihood derivatives
pointing towards the interior. The fitted duration of immunity was 963 days.
At 5 °C, raising specific humidity from 3 to 4 g/kg lowered fitted reproduction
potential by 23%. The generating decrease was 1.6%.

The attempt with immunity fixed at 300 days took 11 min 39 s. Its
maximum absolute objective derivative reached 28.08. One network bias
reached the fitter's numerical limit of 10 in absolute value. The
likelihood increased towards the upper bound on the initial susceptible
proportion in HHS Region 10.

## Supply summaries from the main analysis

The renderer reads the same CSVs regardless of where the summaries were made.
Keep unavailable values blank. Report uncertainty only where it was estimated.
All supplied comparisons use the same response units, weather cells and
report-defined seasons within each location.

| File | Required columns and interpretation |
| --- | --- |
| `locations.csv` | `location_id,location_name`. Location names are used in the panel titles. |
| `climate.csv` | `series,temperature_c,humidity_g_kg,multiplier,lower,upper`. Cell coordinates are the lower edges. Supply one row per occupied cell and series. The first comparison after `Shared network` appears in panel B. |
| `humidity-contrasts.csv` | `series,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,change_percent,lower,upper,prefectures,hhs_regions`. Include only supported one-unit increments at 5, 15 and 25 °C. The change is the percentage change from the lower to the higher endpoint. Bounds are in the same units. |
| `humidity-location-support.csv` | `location_id,country_code,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,paired_years,supported`. The companion table records recurring weather coverage by location. |
| `weekly.csv` | `location_id,country_code,scenario,date,activity,lower,upper`. Use native week midpoints, cases per sentinel site or positivity as a proportion. Use `reported` for observations and `generating` for the known simulated mean. |
| `daily.csv` | `location_id,scenario,date,effective_r,susceptible,r_lower,r_upper,s_lower,s_upper`. Susceptibility is a proportion. The scenario names are `fitted`, `no_climate`, `monotonic`, `capped` and `fixed_susceptibility`. |
| `annual.csv` | `location_id,country_code,scenario,year,start_date,end_date,count,lower,upper`. The season end date is inclusive. A count of zero means a complete season had no qualifying peak. |
| `peaks.csv` | `location_id,country_code,scenario,year,peak_number,date,height,lower_date,upper_date`. The date is the week midpoint. The height is the centred three-week mean in the native surveillance units. |

Where a scenario or fit is unavailable, omit its trajectory. The numeric tables
can still record which counts and dates are unavailable. Use `JP` and `US` as
country codes.
