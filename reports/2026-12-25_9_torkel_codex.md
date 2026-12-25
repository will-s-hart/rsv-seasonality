**Work in progress**

# Which training gains belong with the country-specific slopes?

**Fitting separate temperature and specific humidity slopes improved training log likelihood by about 43.8 log units in Japan and 13.7 in the US.** The +50.53 in the [manuscript ledger](../manuscript/numbers.md#training-diagnostics-and-response-shape) answers a different question. [M6](../notes/results.md#m6-interpretation) allowed one weight on a fixed joint weather feature to differ between countries.

[M8 #627, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) · Source `main` at `9008fd0d43f65181d2d439c9942899925832f40b`. This note identifies the sources for the [response-shape claim](../manuscript/claims.md) while the C5 table awaits merge.

## Empirical evidence from 2013–2016

| Country | Complete location-weeks | [Separate slopes, each fit estimating dispersion](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) | [Separate slopes refitted at the shared model’s dispersion](2026-12-19_will_country_linear_common_dispersion_refit.md#training-and-checks) |
| --- | ---: | ---: | ---: |
| Japan | 414 | +43.8 | +39.1 |
| US | 416 | +13.7 | +13.7 |

Each gain compares the country fit with the shared linear model on that country’s weeks. The first column of gains goes with the country slope estimates in [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes). In the second, the country fits kept the shared model’s observation dispersion and re-estimated the slopes and local parameters. Both countries still gained. These within-country fits give no test of prediction in a new country.

## Reproduce the rounding

From the repository root in Bash, inspect the two published training tables and subtract the shared contribution from the corresponding country fit. The second calculation uses the refit column.

```bash
sed -n '/^| Japan |/p; /^| US |/p' reports/2026-12-19_will_country_linear_{pooling,common_dispersion_refit}.md
julia --startup-file=no --project=. - <<'JL'
using Printf
for (country, shared, separate, mapped, refit) in
    (("Japan", -1868.98, -1825.19, -1868.98205, -1829.84842),
     ("US",    -1464.49, -1450.78, -1464.48647, -1450.78425))
    @printf("%s %+.1f %+.1f\n", country, separate - shared, refit - mapped)
end
JL
```

Julia 1.13.5 reproduced both columns to one decimal place. I checked the week counts and the fixed-dispersion differences against the published refit gains. `make docs PYTHON="python3 -B"` and `git diff --cached --check` for this report passed in a disposable Git copy. I ran no new fits or scoring and used no held-out observations.

**Stop point.** The [outline](../manuscript/outline.md) and [joint profiles](../data/pilots/m7-c5-slope-profile/README.md) are on this base. The [queue](../notes/analysis-plan.md#queue) opens the response-shape section once the [seven-panel table](https://github.com/will-s-hart/rsv-seasonality/pull/649) merges. Use the merged table for the slopes and the two training sources above for the gains. No separate manuscript or results edit is needed for this note.

Run: 2026-12-25 12:05

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-country-slope-training-gains` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-country-slope-training-gains?expand=1).

- Added `reports/2026-12-25_9_torkel_codex.md`
