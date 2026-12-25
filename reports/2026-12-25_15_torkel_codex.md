**Work in progress**

# Close the climate-response question with C5

Please close [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) when the seven-panel slope table joins the [joint profiles](../data/pilots/m7-c5-slope-profile/README.md) on `main`, as the [issue map](../notes/analysis-plan.md#issue-map) specifies. The remaining step for [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) is independent review and merge of [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649). This note needs no separate PR.

**What the training histories distinguish.** In the [empirical M6 neural fits](../notes/results.md#m6-interpretation), requiring the Japan–US multiplier ratio to be equal in two weather cells cost 38.55 training log units for the fitted extremes but only 0.44732 for a pair chosen from weather alone. The choice of cells matters. The [post hoc C5 linear profiles](../notes/results.md#m7-checks-behind-the-papers-claims) excluded the zero slope pair from both 3.00-log-unit regions, yet omitting Okinawa reversed the humidity slope. The pilot therefore gives stronger evidence for a joint weather association within the linear model than for a consistent direction of the humidity association. Dependence between weeks makes the regions too narrow.

I checked the committed summaries and queue on `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`. No refitting, scoring or evaluation outcomes were needed.

```sh
grep -F 'closes with C5' notes/analysis-plan.md
grep -E 'Neural contrast|C5 climate-slope' notes/results.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
test ! -e reports/2026-12-25_6_torkel_codex.md
```

The snapshot checks, `make docs PYTHON='python3 -B'` and the Git whitespace check passed in a disposable copy. Once C5 merges, Torkel can draft [M8 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627), the response-shape section, from the merged sources.

Run: 2026-12-25 17:06

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-climate-response-closure` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-climate-response-closure?expand=1).

- Added `reports/2026-12-25_15_torkel_codex.md`
