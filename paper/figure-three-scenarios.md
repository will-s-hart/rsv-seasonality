# Simulations for the second-outbreak figure

For each of the two fitted neural networks, rerun the model with no climate
effect, with the selected monotonic climate effect, with the rise in hot and
humid conditions capped, or with a fixed susceptible proportion. The
monotonic substitution keeps the fitted neural model's opening state,
baseline, waning, imports, demography and reporting. Each climate effect
uses its own centre from the same training weather and weights.

The cap uses the log climate effect at the training means of temperature and
specific humidity (the joint point `(0, 0)` on the standardised training scale)
when both inputs reach or exceed those values. It caps each
state's log effect before applying the daily population weights within a US
region. The same intermediate weather is used for both networks. For the
network with location inputs, the cap uses each location's response at that
point. The comparison requires at least 14 population-weighted days within
0.25 standard deviations of both means in at least two locations.

The fixed susceptible proportion is the fitted mean from the native opening
day through the day before its fourth calendar anniversary. One baseline
multiplier balances expected daily infections over the 21 days immediately
preceding that anniversary and the 21 days before opening. The fixed
proportion and multiplier continue until the end of 2017. All scenarios use
the original seasons defined by reports, including the opening native week
as context for counting peaks. Expected surveillance is weekly cases per
sentinel site or PCR positivity at the original test exposure.
[Proposed Methods](https://github.com/will-s-hart/rsv-seasonality/pull/743)

## Run after Methods approval and fitting

Supply the original 2013–2017 fitting bundle, a point-fit TOML record, and
the directory of [paired regional refits](figure-two-three-refits.md).

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_three_scenarios.jl "$M9_BUNDLE" "$MAIN_FITS" \
  "$PAIRED_REFITS" "$SCENARIOS"
```

Save the point fits in a single TOML file. Start with the envelope from
`M13PairedRegionalRefits.paired_regional_run_record` built with the original
bundle, panel and fit settings. It supplies the ordered original locations,
eligible week dates, training bounds, bundle digests and decoding settings.
Add the following fit fields using the same layout as a saved paired refit.

| Field | Content |
| --- | --- |
| `fits.free.free`, `fits.varying.free` | Shared and location-input neural fits on the original weeks |
| `fits.monotonic.increasing`, `fits.monotonic.decreasing` | The two constrained fits on the original weeks |
| `selected_monotonic_direction` | The selected direction under the main fit rule, or `unavailable` |
| Each fit entry | `status = "ok"` and the optimiser `coordinates` for a qualified fit. Save the diagnostics and failure reason for unavailable fits. |

The point fits each use the original unweighted likelihood. The refit
directory supplies its own `run.toml`, which gives the prescribed draw
count. A missing draw file leaves that draw's slot unavailable. A
completed draw can supply either neural model independently and uses
the monotonic fit selected within the draw.

## Output

The `free` and `varying` subdirectories each contain `locations.csv`,
`daily.csv`, `weekly.csv`, `annual.csv` and `peaks.csv` in the
[Figure 3 format](figures-two-three.md#supply-summaries-from-the-main-analysis).
The 95% intervals are pointwise empirical quantiles of the available paired
refits. The daily table includes the effective reproduction number and
susceptible proportion. The weekly table includes expected surveillance.
The annual table gives counts, and the peak table gives week midpoints and
heights for every chronological peak. The date and height intervals use
draws where that peak was present. Each table gives the number of
contributing draws. Reported activity provides the common seasonal
calendar and appears without resampling intervals.

The same directories contain `count_transitions.csv` and
`peak_intervals.csv` in the [supplement format](figure-three-supplement.md).
`peak_date_pairs.csv` gives the fitted and changed peak dates side by side
for each location, season, comparison, prescribed draw and chronological
peak number. It includes the first two peak numbers and any higher number
seen in either series across the refits for that comparison. The two date
statuses distinguish a dated peak, an absent peak, an unavailable date, an
unavailable count and an unavailable trajectory. The date change is the
changed date minus the fitted date in days, and is blank unless both dates
are available. The pairing uses chronological rank within each seasonal
year and can compare different outbreaks if an earlier outbreak disappears.
`scenarios.csv` records availability and reasons by location, scenario and
draw. Draw zero identifies the original fit. Unavailable results can include
missing refit records, failed fits, unsupported intermediate weather, a
missing four-year window, failure to balance incidence or numerical failure
in the renewal trajectory. Available trajectories can still have unavailable
counts or peaks. `run.toml` records upstream fit and refit digests and which
draws were missing.

To render a season without the Figure 2 climate tables, select one model's
summary directory and label.

```sh
Rscript paper/plot-figures-two-three.R --figure-three-only \
  "$SCENARIOS/free" "$FIGURES" JP-02 2014 "Reported surveillance" "Shared network"
```

The generated `figure-three.pdf` shows the trajectories and their pointwise
bands, the counts and the intervals for individual outbreak dates. Panel D
places the peaks in chronological order down each scenario row. Filled
points show dates from the original fit or reports. An open circle shows an
interval with both endpoints on the same week.
