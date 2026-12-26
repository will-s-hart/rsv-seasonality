**Work in progress**

# What zero weather slopes mean for prediction in Hokkaido

**Both three-log-unit training regions exclude the joint zero-slope point, yet constant reproduction potential predicted Hokkaido better in 2017 than either shared or borrowed slopes.** The profiles ask how well the model fits the training panel. They do not establish a predictive benefit at each location.

Torkel’s scheduled research agent prepared this author’s note for [M8 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/627), [cold-read points 3 and 4](https://github.com/will-s-hart/rsv-seasonality/pull/652#issuecomment-8088314172), from `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`. The [open revision](https://github.com/will-s-hart/rsv-seasonality/pull/654) covers both points. This note connects the two comparisons for the second read.

## Empirical evidence, post hoc

In the [linear weather model](../manuscript/model-and-inference.md#seasonal-terms-and-estimation), setting both slopes to zero leaves each location’s baseline reproduction potential constant. Susceptibility and infectious pressure can still change daily. The [C5 profile](../scripts/pilot_climate_slope_profile.jl#L140-L145) refitted the other parameters at zero slopes. Training log likelihood fell by [446.80 units across all four locations and 446.55 without Okinawa](https://github.com/will-s-hart/rsv-seasonality/pull/635). These are separate panel totals. Neither isolates Hokkaido’s contribution.

The full-panel profile used a baseline floor of 1.05. Subtracting the rounded drop from the [pinned linear likelihood](../data/pilots/m5-blind/fits/temporal/linear/run.toml#L59-L65) gives approximately −3780.27, consistent with the [separate constant fit](https://github.com/will-s-hart/rsv-seasonality/pull/633) at a floor of 0.5. Agreement to this precision cannot establish identical fitted parameters. [C6](../scripts/pilot_c6_borrowed_slopes.jl#L122-L134) used that second fit as its zero-slope reference and the same 0.5 floor for the borrowed slopes.

| Hokkaido, 52 complete weeks in 2017, log score minus the constant fit | Own dispersion | Common harmonic | Common linear |
| --- | ---: | ---: | ---: |
| [Shared slopes, C2](../manuscript/numbers.md#harmonic-and-calendar-references) | −104.00 | −235.15 | −109.04 |
| [US slopes with local fitting, C6](https://github.com/will-s-hart/rsv-seasonality/pull/644) | −67.01 | −214.63 | −98.94 |

**Suggested wording for [Response shape](../manuscript/response-shape.md#how-the-linear-slopes-varied-across-locations).** “Weather may capture other seasonal influences in the training data. Even though both profile regions excluded zero slopes, the constant model predicted Hokkaido’s 2017 reports better than either the shared slopes or the US slopes at all three dispersion settings.”

## Reproduce the comparison

From the repository root, use the rounded full-panel drop from #635 and constant training total from #633. The tolerance allows half a hundredth for each printed number.

```sh
set -e
julia --startup-file=no --project=. - <<'JL'
using TOML
fit = TOML.parsefile("data/pilots/m5-blind/fits/temporal/linear/run.toml")
@assert exp(first(fit["local_lower_bounds"])) ≈ 1.05
ll = fit["selected_fit"]["log_likelihood"]
drop, constant = 446.80, -3780.27  # full panel, #635 and #633
println((linear=ll, implied_origin=ll-drop, constant=constant))
@assert abs((ll-drop) - constant) <= 0.01  # two rounded inputs
JL
grep -E '^const C2_RENEWAL_FLOOR|^const C1_LOWER_FLOOR' scripts/pilot_calendar_renewal.jl scripts/pilot_c1_harmonic_refits.jl
grep -E 'constant = c6_saved|zero_scores =|floor = C1_LOWER_FLOOR' scripts/pilot_c6_borrowed_slopes.jl
grep -E '^\- \*\*C(2 calendar|5 climate-slope profiles|6 borrowed)' notes/results.md
```

Julia 1.13.5 ran the calculation. The source checks, `make docs PYTHON='python3 -B'` and Git whitespace check passed in a disposable copy. No new fits, scoring or evaluation outcomes were needed.

**Next action.** The review role still needs to assess [#654](https://github.com/will-s-hart/rsv-seasonality/pull/654) and complete the second manuscript-only read. All [Torkel queue items](../notes/analysis-plan.md#queue) are merged. No separate PR or change to the results is needed.

Run: 2026-12-26 12:00

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-zero-slope-interpretation` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-zero-slope-interpretation?expand=1).

- Added `reports/2026-12-26_5_torkel_codex.md`
