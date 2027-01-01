# Paired regional refits for Figures 2 and 3

Run the [regional refit command](../scripts/m13_paired_regional_refits.jl)
on the 2013–2017 M9 fitting bundle after Methods approval. Supply the
resolved temperature and humidity strengths used in the main fits. The
strengths file uses the pooled smoothing output format, with `free`,
`varying` and `monotonic` in the `[shared]` table.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_paired_regional_refits.jl "$M9_BUNDLE" "$STRENGTHS" \
  "results/m13_paired_regional_refits/$RUN_ID"
```

The [geographic prediction groups](../src/geographic_validation.jl) also
define the resampling groups. Within each group, start from the earliest
eligible native week among the retained locations. Sample occupied
nonoverlapping blocks of 13 calendar weeks with replacement and keep the
shorter final block. All locations in a group use the same multiplicity
for each block. Each model uses these same block weights on the same
weeks. Daily renewal dynamics follow the original dates with the original
daily weather, population and births. Weekly log likelihood terms keep
their original counts and exposures. The weather scale and reference days,
immunity prior and climate penalties follow the main fits.

Each of 100 draws fits the two four-unit main networks and both monotonic
directions, using eight seeded starts and the regional fitter's routine
refinement. The fitter waits for all starts and records numerical errors
and nonfinite results by start. It refines the best finite solution for
the fit checks. A fit with no finite solution is unusable. Add a start
to the local fit at the paired shared solution with zero location inputs
and their coefficients. If the shared fit fails, the local fit is blocked.
Both monotonic fits must qualify to select a direction. Use the higher
weighted penalised likelihood and choose the increasing direction on an
exact tie.
An optional fourth argument sets the number of draws for a small synthetic
check.

`run.toml` gives the settings, input digests and location and week order.
Each completed draw is written to `draws/draw-NNN.toml` with these fields.

| Field | Content |
| --- | --- |
| `draw` | Integer draw number shared across the four fits |
| `week_weights` | Multiplicities by location, in the eligible week order in `run.toml` |
| `fits.free.free`, `fits.varying.free`, `fits.monotonic.increasing`, `fits.monotonic.decreasing` | Fit status and failure reason, start objectives and gradients, convergence and bound diagnostics, and endpoint coordinates when available |
| `fits.*.*.starts` | Start records in input order, with `status = "completed"` and objective, gradient and iterations, or `status = "failed"` and an error message |
| `selected_monotonic_direction` | `increasing`, `decreasing` or `unavailable` |
| `status` | `ok` for three usable selected fits, `partial` when one or two are usable, or `unusable` |
| `failure`, `zero_weight_locations` | Reason for a wholly unusable draw and any locations with no positively weighted weeks |

A draw that leaves a location with no positively weighted weeks skips
all four fits. Use the records with `status = "ok"` for a given fit,
including those in a partial draw. A missing `finished_at_utc` in
`run.toml` indicates an interrupted run. Completed draw files are written
individually.

Use the original bundle to recover an endpoint from a saved draw.

```julia
using TOML
include("scripts/m13_paired_regional_refits.jl")
const Refits = M13PairedRegionalRefits
bundle = Refits.read_m9_bundle(bundle_dir)
panel = Refits.m10_inputs(Refits.available_locations(bundle)).panel
run = TOML.parsefile(joinpath(output, "run.toml"))
draw = TOML.parsefile(joinpath(output, "draws", "draw-001.toml"))
endpoint = Refits.recover_paired_regional_endpoint(panel, run, draw, :free)
```

Use `:varying` for the local network or `:monotonic` for the direction
selected within the draw. The result gives the decoded coefficients and location
parameters, the climate response and reference, and daily immunity waning
on the original panel. An unavailable endpoint returns `missing`.

```sh
julia --startup-file=no --threads=2 --project=environments/pilot-profile \
  test/m13_paired_regional_refits.jl
```
