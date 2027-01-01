# Figure 4 from saved evaluation fits

Use [the Figure 4 plan](figure-four.md#draw-from-prepared-summaries) with
the planned totals and example chosen before reviewing results. Set
`mock = false` for simulation-study fits. Leave each [batch](../scripts/README.md#save-and-resume-simulation-fits)
beside its original simulation inputs. Use one configuration name or a
comma-separated list if the shared network and formulas have separate
configurations. Additional batch directories can follow the first.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m12_figure_four_errors.jl "$FIGURE_PLAN" "$CONFIGURATIONS" "$out/input" "$BATCH"
julia --startup-file=no --project=. scripts/m12_figure_four.jl "$out/input" "$out/figure"
```

The exporter pairs the four-unit free network with the four temperature
and humidity formulas on each constant-reporting evaluation draw. It uses
the batch input record to match truth and fitted reports. Duplicate fits
and mismatched inputs stop the export. Inspect `coverage.csv` for absences,
pending jobs, failed fits and unavailable series. Missing fits remain in the
planned totals. If the planned example has yet to be simulated, the error
tables are available but the figure must wait for that example. If the
joint mean lacks weather coverage, the error tables remain available
and panel A is withheld.

- A uses the generating and fitted multipliers relative to the joint mean.
  Temperature and specific humidity move together from −2 to 2 standard
  deviations. A point needs 14 days within 0.25 standard deviations of both
  coordinates in each of at least two locations. States contribute their
  daily population shares. This extends the proposed joint support rule
  to the illustrated path.
- B excludes the December opening days, calendar and baseline terms and
  local transmission noise. The exporter subtracts the common mean of the
  daily differences before calculating the root mean squared error. Each
  location has equal weight and so does each day within a location. An
  incomplete daily series cannot supply an error.
- C uses all native simulated reports to choose each location's quiet week.
  Both expected series use the complete, observed weeks in the fitting
  window, with cases per sentinel or positives per test. Their peak searches
  therefore have the same context. A missing week removes that seasonal
  year. Each remaining common location-year has equal weight. A missing
  weekly file excludes only that model's count comparison. Check
  `common_seasons` alongside `planned_seasons` before interpreting an error.

To exercise the handoff with **mock predictions** and four synthetic
locations, run the following in a Git checkout. The daily and weekly
predictions and the coefficients for panel A are separate test inputs.
They do not describe fitted models.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m12_figure_four_errors.jl "$out/check"
rsvg-convert -f pdf -o "$out/check.pdf" "$out/check/figure/figure-four.svg"
```
