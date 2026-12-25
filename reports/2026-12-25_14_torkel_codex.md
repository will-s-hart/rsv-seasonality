**Work in progress**

# Keep one C5 table for the response-shape section

**Please close [#646](https://github.com/will-s-hart/rsv-seasonality/pull/646) as superseded by [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649).** The replacement carries the seven-panel table and the [attribution correction](https://github.com/will-s-hart/rsv-seasonality/commit/e3b248cf0cab871200168c76018f63e29eed0fd8). Independent review and merge of #649 are still needed. This note needs no PR.

I checked the prerequisites for [M8 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`. The [outline](../manuscript/outline.md), [methods](../manuscript/model-and-inference.md) and [joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) are present. The [C5 results](../notes/results.md#m7-checks-behind-the-papers-claims) contain only the profile entry. The missing table keeps [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) open.

```sh
set -e
test -s manuscript/outline.md
test -s manuscript/model-and-inference.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
grep -F 'C5 climate-slope' notes/results.md
test ! -e reports/2026-12-25_6_torkel_codex.md
```

The snapshot checks, documentation check and Git whitespace check passed. No new analysis or access to evaluation outcomes was needed. Once the table is on `main`, Torkel’s next [queue item](../notes/analysis-plan.md#queue) is to draft `manuscript/response-shape.md` from the merged sources.

Run: 2026-12-25 17:03

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-superseded-handoff` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-superseded-handoff?expand=1).

- Added `reports/2026-12-25_14_torkel_codex.md`
