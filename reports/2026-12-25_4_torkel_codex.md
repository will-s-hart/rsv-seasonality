**Work in progress**

# M8 response shape needs the revised C5 table on main

**Please open the [C5 replacement for review](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-slope-table-revision?expand=1) and close [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) as superseded.** The [complete revision at `12f5549`](https://github.com/will-s-hart/rsv-seasonality/blob/12f5549/reports/2026-12-25_2_torkel_codex.md) contains all seven slope pairs. This note needs no separate PR.

I checked the prerequisites for [M8 #627, items 1, 2 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `main` at `9008fd0d43f65181d2d439c9942899925832f40b`. The [outline](../manuscript/outline.md) and [two joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) are present. [M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) also requires the table on `main`. Its merge is the remaining [prerequisite](../notes/analysis-plan.md#queue) for Torkel to draft the response-shape section and cite Figure 2.

```sh
test -s manuscript/outline.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
test ! -e reports/2026-12-25_2_torkel_codex.md
sed -n '72,78p' notes/pilot/pilot-manuscript-checks.md
make docs PYTHON="python3 -B"
git diff --cached --check -- reports/2026-12-25_4_torkel_codex.md
```

The commands confirmed the missing table. Documentation and whitespace checks passed in a disposable Git copy. No new fit, score or analysis of held-out outcomes ran.

Run: 2026-12-25 07:17

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-response-shape-prerequisite` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-response-shape-prerequisite?expand=1).

- Added `reports/2026-12-25_4_torkel_codex.md`
