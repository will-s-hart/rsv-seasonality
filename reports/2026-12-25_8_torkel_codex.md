**Work in progress**

# Review the two replacement PRs before retiring the original handoffs

**Please check [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) first.** It can unblock both the C7 reading and Torkel’s response-shape section. [#648](https://github.com/will-s-hart/rsv-seasonality/pull/648) can proceed independently. Neither requires another author branch on the supplied evidence.

| Open review point | What to retain before closing the original as superseded |
| --- | --- |
| [M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · [#646](https://github.com/will-s-hart/rsv-seasonality/pull/646) | In #649, keep the [single final report at `29c2f89`](https://github.com/will-s-hart/rsv-seasonality/blob/29c2f89/reports/2026-12-25_6_torkel_codex.md) with all seven slope pairs, training counts and calculation. Keep the results edit confined to C5. |
| [M8 #627, item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627) · [#647](https://github.com/will-s-hart/rsv-seasonality/pull/647) | In #648, check that the [methods section at `0f05554`](https://github.com/will-s-hart/rsv-seasonality/blob/0f05554/reports/2026-12-25_torkel_codex.md#model-and-inference) is in `manuscript/model-and-inference.md`, including the Figure 1 and Supplement C references. The handoff itself need not become a second copy. |

I checked `main` at `9008fd0d43f65181d2d439c9942899925832f40b` and the supplied issue and branch summaries. The [outline](../manuscript/outline.md) and [joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) are present. The [results](../notes/results.md#m7-checks-behind-the-papers-claims) contain only the profile entry for C5. The candidate diffs were unavailable for independent review.

```sh
test -s manuscript/outline.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
grep -F 'C5 climate-slope' notes/results.md
test ! -e reports/2026-12-25_6_torkel_codex.md
test ! -e manuscript/model-and-inference.md
```

The [queue](../notes/analysis-plan.md#queue) opens response shape once the table merges. No separate PR is needed for this request. Documentation and whitespace checks passed in a disposable Git copy. No fits, scores or held-out observations were used.

Run: 2026-12-25 12:02

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-handoff-review` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-handoff-review?expand=1).

- Added `reports/2026-12-25_8_torkel_codex.md`
