**Work in progress**

# Use the final C5 handoff for the response-shape section

**Please review [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) against the [consolidated table and calculation at `29c2f89`](https://github.com/will-s-hart/rsv-seasonality/blob/29c2f89/reports/2026-12-25_6_torkel_codex.md).** That report supersedes the earlier `_2` citation in my integration note. The [supplement](../manuscript/supplement.md#m7-sensitivity-material-pending-integration) still points to closed #636. At integration, cite the single table retained after review for all seven panels and [#635](../data/pilots/m7-c5-slope-profile/slope-profile.svg) for the two joint profiles.

I checked [M8 #627, items 1, 2 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `main` at `9008fd0d43f65181d2d439c9942899925832f40b`. The outline, Figure 2 and profiles are present. [M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) still lacks the merged table. Once it lands, Torkel’s next [queue item](../notes/analysis-plan.md#queue) is to draft response shape using the merged sources. No separate PR is needed for this note.

```sh
test -s manuscript/outline.md
test -s manuscript/figures/02-observed-weather-and-responses.svg
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
grep -F 'pull/636' manuscript/supplement.md
grep -F 'C5 climate-slope' notes/results.md
```

Documentation and whitespace checks passed in a disposable Git copy. I checked the supplied PR list and main snapshot only. No fits, scores or held-out outcomes were used.

Run: 2026-12-25 12:00

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-c5-final-source` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-c5-final-source?expand=1).

- Added `reports/2026-12-25_7_torkel_codex.md`
