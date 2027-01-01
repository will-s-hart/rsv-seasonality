# Prepare Figure 5 fit gains and climate curves

These steps prepare two of the [Figure 5 renderer inputs](figure-five.md).
Run the following in Julia with the `environments/pilot-profile` project
after selecting the full-period fits under the Methods. Use the full
list of scheduled locations for the common surveillance calendar.
The regional fit adapter evaluates weekly observation log probabilities
with each fit's reporting scale and dispersion, including the
normalising constants.

```julia
include("scripts/m10_fit.jl")
include("scripts/m13_figure_five.jl")
include("scripts/m13_figure_five_fits.jl")
using .M13FigureFive

coverage = map(locations) do site
    observations = M9FittingInputs.geographic_observations(site)
    (; site.id, site.country_code, weeks=Dict(key => !ismissing(obs)
                                              for (key, obs) in observations))
end

function training_pair(free_problem, free_result, monotonic_problem, monotonic_result)
    free_surface = m10_surface(free_problem, free_result)
    climate = free_result.diagnostics["converged"] ?
        (; surface=x -> free_surface(nothing, x), scale=free_result.reference.scale) : missing
    return (; unconstrained=figure_five_weekly_masses(free_problem, free_result),
            monotonic=figure_five_weekly_masses(monotonic_problem, monotonic_result), climate)
end
```

Build `fits` from the corresponding training pairs and `calibrations`
from the `<configuration>-comparison.csv` files from the monotonic
calibration batches. Key both dictionaries by `"shared"`, `"rainfall"` or
`"japan_baseline_change"`. Select the monotonic direction by the penalised
criterion after qualifying both fits. Set `monotonic=missing` if that
selection is unresolved. If a calibration file is unavailable, omit
its entry. Every cutoff requires usable gains from all 100 planned
calibration datasets for its configuration.

```julia
inputs = m10_inputs(locations; rainfall=true)
weather = (; rows=[row.climate for row in inputs.panel], scale=inputs.reference)
summary = figure_five_summary(coverage, fits, calibrations, weather)
write_figure_five(summary_dir, summary)
```

Use `rainfall=false` to supply two-dimensional weather when the rainfall
panel is unavailable. The rainfall curve will then be blank. The
curve compares the estimated transmission multipliers at evenly spaced
temperature and humidity pairs from one training standard deviation below
their means to one above. The rainfall curve holds rainfall at the
back-transformed mean of log(1 + daily mm). Each curve uses the fitted
multiplier at the same middle weather pair as its reference.
A point and its reference each need at least 14 equivalent days of
joint weather within 0.25 fitted standard deviations per variable in at
least two locations. Days in US regions count by state population share.
`summary.path` and `summary.reference` supply the weather for the caption.

The summary retains paired and unavailable weeks by location, gains by
country, the calibration status and the two rises from the Methods for
each configuration. Pass the three `interpretation` records in
`summary.summaries` to `interpret_climate_comparison` with the outbreak and
geographic evidence. Set `include_japan_baseline=true` when the
baseline-change sensitivity belongs in the main figure.

After supplying the other Figure 5 summaries, render the figure with base R.

```sh
Rscript paper/plot-figure-five.R "$RUN_DIR/figure-five.pdf" "$SUMMARY_DIR"
```

The focused synthetic tests run from the repository root.

```sh
julia --startup-file=no --project=environments/pilot-profile test/m13_figure_five.jl
```
