**Work in progress**

# Distinguish the one-off O1 comparison from the 2017 tuning results

The [claims list](../manuscript/claims.md#what-response-shape-do-the-data-support) still says that “only C3 and C4” were permitted as post hoc checks on 2018–2019. That omits [O1](../notes/decisions.md#one-time-post-hoc-comparison-o1). For [M8 #627, item 4](https://github.com/will-s-hart/rsv-seasonality/issues/627), I suggest replacing that sentence at integration with the following wording.

> C3 and C4 examined how the registered 2018–2019 results depended on particular weeks and how well the predictions were calibrated. A separate, one-off comparison (O1) allowed the two harmonic refits and four calendar baselines to be scored against frozen linear weather on the same 414 temporal location-weeks. We already knew the M5 results when we agreed to this comparison, so it provides weaker evidence. It leaves the registered classification unchanged.

**Evidence on `main` at `9008fd0d43f65181d2d439c9942899925832f40b`.** The [2017 table](../manuscript/results.md#harmonic-fit-diagnostics-and-2017-sensitivity-comparisons) has seven rows. Its first row gives the frozen reference for context. The other six correspond to the six arms marked `predicted` in the [empirical O1 record](../data/pilots/o1-temporal-baselines/run.toml). The [prediction inventory](../data/pilots/o1-temporal-baselines/README.md) covers each model’s own dispersion and both frozen common dispersions. It gives no score ranking.

```sh
grep -F 'only C3 and C4' manuscript/claims.md
sed -n '/^#### One-time post hoc comparison/,/^## Proposed/p' notes/decisions.md
sed -n '/^| Reference, 2017 /,/^$/p' manuscript/results.md | cut -d'|' -f2
grep -E '^(evaluation_weeks|owner_decision|post_hoc|status|\[arms\.)' data/pilots/o1-temporal-baselines/run.toml
```

**Next action.** Keep the tuning table labelled 2017. At integration, use the reviewed [#645](https://github.com/will-s-hart/rsv-seasonality/pull/645) table for all six post hoc comparisons together. No separate PR is needed for this note. Torkel can draft the [response-shape section](../notes/analysis-plan.md#queue) once the [C5 slope table](https://github.com/will-s-hart/rsv-seasonality/pull/649) merges.

I checked the wording and arm labels against the committed documents and metadata. `make docs PYTHON="python3 -B"` and `git diff --cached --check` for the report passed in a disposable Git copy. No fits, scoring or access to evaluation outcomes were needed.

Run: 2026-12-25 12:08

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-o1-claims-correction` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-o1-claims-correction?expand=1).

- Added `reports/2026-12-25_10_torkel_codex.md`
