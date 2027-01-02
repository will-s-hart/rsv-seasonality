# Figures 2 and 3. Climate effects and outbreak timing

The worked example fits a shared four-unit neural network to simulated
surveillance on the study weather, demography and reporting calendars for
all 47 prefectures and 10 HHS regions. A four-unit network generates the
climate effect. Its weights approximate the moderate rise in transmission
in both cold, dry and hot, humid conditions over every 28th study day,
with equal weight per location and population weights within US regions.
The simulation uses constant reporting rates and samples the weekly
surveillance from the fitted model's observation distributions. The study
generator also adds local transmission variation, as in the diagnostics
below. Both examples use the same seed outside the simulation study.

The worked fit fixes immunity at its generating mean of 300 days. Its
starting values perturb the generating network, local parameters and
observation dispersions in the optimiser's coordinates. The optimiser
estimates these parameters jointly from the simulated reports, with a slope
penalty of one. The run record gives the starting objective, the fitted
likelihood and the gradient and bound diagnostics. This fit illustrates the
figures when the fitted model can represent the generating process. Recovery
from ordinary starts and detection performance require the simulation study.

## Reproduce

Use the 2013–2017 full bundle from [#690](https://github.com/will-s-hart/rsv-seasonality/pull/690)
as `M9_BUNDLE` and choose a scratch directory for `RUN_DIR`. The simulation
and fit directories contain `run.toml` records with the seed, settings,
input digests and fit coordinates. To reuse the simulated reports, set
`SIMULATION_DIR` to the saved directory that contains `simulation/`.
To regenerate the figures from a saved fit, start at the export command.

```sh
SIMULATION_DIR="$RUN_DIR/draw"
FIT_DIR="$RUN_DIR/fit"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl simulate-network "$M9_BUNDLE" "$SIMULATION_DIR"
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_figure_example.jl recover "$SIMULATION_DIR" "$FIT_DIR"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl export "$FIT_DIR" "$RUN_DIR/summary"
Rscript paper/plot-figures-two-three.R "$RUN_DIR/summary" "$RUN_DIR" \
  JP-40 hhs4 JP-04 2013 "Model-consistent simulation | Fixed immunity"
```

Choose the two locations for Figure 2 and the location and year for Figure 3
using the final four arguments before the label. The season year is the year
in which the season begins. See `annual.csv` for the counts and for the dates
that delimit each location's seasons.

The model-consistent simulation has one outbreak in the generating weekly
mean of each complete Ibaraki season. Figure 3 therefore uses the first
prefecture by location code with a complete season containing at least
two generating outbreaks, and the first such season there. This gives
Miyagi in the season beginning in 2013.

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

Fitted weekly activity closely followed the generating means in Fukuoka
and HHS Region 4. Across locations, the median root mean squared error
was 0.022 cases per sentinel site in Japan and 0.18 percentage points of
PCR positivity in the US.

The fitted rises towards cold, dry and hot, humid conditions were 20.5%
and 20.3%, compared with generating rises of 20.2% and 20.0%. These
comparisons move both inputs one standard deviation from their means.
At 5 °C, the fitted decline as specific humidity rose from 3 to 4 g/kg
was 1.33%. The generating decline was 1.50%.

## Figure 3. Susceptibility, transmission and outbreak timing

Panels A to C show the effective reproduction number, susceptible proportion
and weekly fitted surveillance in the same season. The effective reproduction
number multiplies the reproduction potential by the susceptible proportion.
The dotted horizontal line marks an effective reproduction number of one.
Points in C give the simulated reports. The grey dashed line shows their
generating mean. The scenario without climate sets the
climate multiplier to one. The cap applies at or above the supported joint
training mean in both inputs and caps state log multipliers before population
weighting. The fixed-susceptibility scenario averages the fitted proportions
over four annual cycles from the fitted opening. It balances incidence at
the same seasonal phase against the opening prehistory. Panel D gives the number of qualifying outbreaks and marks
peak-week midpoints. All scenarios use the years defined by the simulated
reports and apply the same [outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026).

The fit recovered both generating peak weeks in Miyagi, centred on
26 September and 20 February. Removing climate left a single, shallow
August peak. Removing the hot, humid rise also left one outbreak, with a
much higher January peak after more people remained susceptible through
autumn. Fixing susceptibility retained two qualifying outbreaks and
moved the later peak to late March.

The monotonic fit, location-specific effects, larger networks, fits of
similar likelihood and resampling intervals require further fits.

## Timing and convergence diagnostics

### Eight ordinary starts with estimated immunity

To measure the fitting time for the proposed Methods settings, regenerate
the study simulation with local variation in transmission and fit the
shared network from eight seeded starts. The fit estimates a single
duration of immunity and uses a slope penalty of one, a network
coefficient penalty of 0.1 and the regional fitter's default iteration
and refinement limits. The timing covers starting value construction,
optimisation and fit diagnostics. The run record gives the objective and
gradient at the end of each start and after refining the best start.

This attempt took 17 min 32 s with eight Julia threads and one BLAS thread.
The largest absolute objective derivative was 0.00291, above the
convergence tolerance of 0.0001. The elapsed time measures the cost of
one attempt. The fitted series underestimated large peaks in Fukuoka and
HHS Region 4. The fitted rise in reproduction potential towards hot, humid
weather was 6%, compared with a generating rise of 20%.

```sh
SIMULATION_DIR="$RUN_DIR/draw"
FIT_DIR="$RUN_DIR/fit"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl simulate "$M9_BUNDLE" "$SIMULATION_DIR"
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_figure_example.jl time "$SIMULATION_DIR" "$FIT_DIR"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl export "$FIT_DIR" "$RUN_DIR/summary"
Rscript paper/plot-figures-two-three.R "$RUN_DIR/summary" "$RUN_DIR" \
  JP-40 hhs4 JP-08 2014 "Simulated surveillance | Unconverged fit"
```

### Converged worked example with fixed immunity

The worked example above took 19 min on eight Julia threads and one BLAS thread.
The penalised objective fell from 99,135.93 to 48,129.01. The maximum
absolute objective derivative was 0.0000064 against a tolerance of 0.0001.
All fitted parameters stayed inside their bounds. The timing includes
start construction, optimisation and fit diagnostics.

### Earlier attempts with local transmission variation

The first attempt with extra local transmission variation took 18 min 21 s on eight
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

The next attempt on the same reports took its local starting values from
the generator. Its running time was 19 min 54 s. It improved the likelihood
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

A fourth fit to these reports fixed immunity and started the network at
its approximation to the generating effect. It started the local
parameters and weekly observation dispersions at their generating
values and accounted for opening infections when setting the opening
susceptible proportion. To reproduce this diagnostic, use `simulate` in
place of `simulate-network` in the commands above.

The fourth fit passed the numerical check in 17 min 41 s, with a maximum
absolute objective derivative of 0.000033 against a tolerance of 0.0001.
The opening susceptible proportion in HHS Region 10 reached its upper
bound. The penalised objective fell from 182,888.53 to 61,856.85, compared
with 61,741.27 for the earlier fixed-immunity attempt, which reached the
network's numerical limit.

The fourth fit still missed large outbreaks. In HHS Region 4, fitted PCR
positivity was 7.0% in the week of the largest generating peak in 2014,
when the generating mean was 26.9%. The fitted winter peak in Ibaraki
arrived five weeks after the generating peak. The fitted rises towards
cold, dry and hot, humid conditions were 1.0% and 0.6%, compared with a
generating rise of 20% in each direction. The retained Figure 2 uses the
same surveillance locations as the worked example, and Figure 3 shows
the selected Ibaraki season.

## Supply summaries from the main analysis
Prepare the [report-defined comparison of outbreak counts](figure-two-outbreak-counts.md)
from both primary fits for the Figure 2 companion tables.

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
