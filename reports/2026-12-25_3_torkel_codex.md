**Work in progress**

# Update the C5 source when integrating the pilot supplement

[M8 #627, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) · Base `main` at `9008fd0d43f65181d2d439c9942899925832f40b`.

The [supplement’s C5 row](../manuscript/supplement.md#m7-sensitivity-material-pending-integration) points to [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) and gives the same two panels for both analyses. The [C5 specification](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes) calls for seven pairs of slope estimates. Only the joint profiles are limited to two panels.

**Integration request.** Please review the [complete replacement for #636 at `12f5549`](https://github.com/will-s-hart/rsv-seasonality/blob/12f5549/reports/2026-12-25_2_torkel_codex.md) first. Once it merges, use this row in the planned manuscript integration, with paths relative to `manuscript/supplement.md`.

```md
| C5. Climate slopes | Temperature and specific humidity slopes for all four locations together, each of the four fits omitting one location and each country separately. Joint training profiles for all four locations together and for the fit without Okinawa. | [Raw slopes](../reports/2026-12-25_2_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) · [Joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) |
```

**Blocker and next action.** The [profile](../data/pilots/m7-c5-slope-profile/slope-profile.svg) and [outline](../manuscript/outline.md) are on this base. The replacement table is still on its review branch. Its merge opens the [response-shape section](../notes/analysis-plan.md#queue) for Torkel. The [model and inference draft](https://github.com/will-s-hart/rsv-seasonality/blob/0f05554/reports/2026-12-25_torkel_codex.md#model-and-inference) already has a separate handoff. No separate PR is needed for this integration note.

**Checks.** I compared the committed row with the specification and the supplied revision. These commands check the starting state. Documentation and whitespace checks passed with this report staged in a disposable Git copy. The future table link still needs checking after merge. No fit, score or analysis of held-out outcomes ran.

```sh
grep -nF 'pull/636' manuscript/*.md
sed -n '72,78p' notes/pilot/pilot-manuscript-checks.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
test ! -e reports/2026-12-25_2_torkel_codex.md
make docs PYTHON="python3 -B"
git diff --cached --check -- reports/2026-12-25_3_torkel_codex.md
```

Run: 2026-12-25 07:15

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-c5-supplement-integration` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-c5-supplement-integration?expand=1).

- Added `reports/2026-12-25_3_torkel_codex.md`
