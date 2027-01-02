# Compare reported and fitted outbreak counts for Figure 2

Derive the seasonal years from the reports, then use those years to count
outbreaks in the expected surveillance from the unconstrained fit and the
separate monotonic fit. Both expected series use their fitted renewal and
reporting parameters. The [outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026)
uses cases per sentinel site in Japan and PCR positivity in the US.

Run with the `environments/pilot-profile` project once the model description
is approved and the fits are available. Use the surveillance bundle for the
scheduled locations and the selected primary fit for each model. The
likelihood comparisons use complete native weeks within 2013–2017. The
first reporting week straddling 1 January 2013 provides context for counting
outbreaks, as it does for the reported counts.

```julia
include("scripts/m10_fit.jl")
include("scripts/m13_outbreak_interpretation.jl")
include("scripts/m13_outbreak_interpretation_fits.jl")
using .M13OutbreakInterpretation

reference = read_outbreak_reference(bundle_dir)
unconstrained = figure_two_weekly_activity(reference, free_problem, free_result; model=:unconstrained)
monotonic = figure_two_weekly_activity(reference, mono_problem, mono_result; model=:monotonic)
summary = outbreak_interpretation(reference; unconstrained, monotonic,
                                  figure_five=figure_five_summary_result,
                                  geography=geographic_prediction_summary)
write_outbreak_interpretation(summary_dir, summary)
```

Select the monotonic direction using the same rule as for the primary
training comparison. Pass `missing` for an unresolved fit or independent
comparison. Supply the [Figure 5 training evidence](figure-five-fit-and-climate.md)
from `figure_five_summary` using `reference.coverage`. Supply geographic
prediction evidence from `summarize_geographic_predictions`. Set
`simulation_complete=true` only after the planned simulation study is
complete. Record the inputs and selected fits with the analysis run.

- `annual-outbreaks.csv` and `outbreak-peaks.csv` give the four planned
  seasons, counts and peak-week midpoints at each location. The season end
  date is inclusive. Zero means a complete series had no qualifying peak.
- `outbreak-locations.csv` and `outbreak-countries.csv` give the patterns in
  the reports and how often the models reproduce them. The country rows
  list denominators and matches separately for recurrent one- and
  two-outbreak locations. The location rows also show mixed locations.
- `training-criteria.csv` gives the two rises and calibrated fit gain for
  the reference, rainfall and Japan baseline-change comparisons.
  `score-gains.csv` gives each country's gain and mean gain per paired week
  for each fit or prediction comparison.
- `outbreak-week-gaps.csv` flags unavailable weekly activity in the three
  series. `score-coverage.csv` reports unavailable surveillance, missing
  score rows, observation mismatches and missing fitted log masses in
  rows that were supplied.
- `interpretation.csv` gives the count agreement of each model, the
  geographic prediction criterion, practical training equivalence, whether
  rainfall removes the hot, humid rise, and the resulting interpretation.

An empty cell denotes an unavailable value. The fitted outbreak comparison
uses the models' central estimates. The paired refits supply uncertainty.
