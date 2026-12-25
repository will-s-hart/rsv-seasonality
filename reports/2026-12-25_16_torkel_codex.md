**Work in progress**

# Start response shape alongside C7 once the C5 table merges

**Torkel can draft response shape as soon as [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) merges.** The [queue](../notes/analysis-plan.md#queue) requires C5 and the [outline](../manuscript/outline.md). Will can write the [C7 reading](../notes/pilot/pilot-manuscript-checks.md#c7-reading) in parallel. Neither task depends on the other.

I checked the sources for [M8 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`. The [joint profiles](../data/pilots/m7-c5-slope-profile/README.md) cover the full panel and the panel without Okinawa. The [seven-panel table](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes) is still missing from this base. The [attribution correction](https://github.com/will-s-hart/rsv-seasonality/commit/e3b248cf0cab871200168c76018f63e29eed0fd8) is already on #649. Independent review and merge remain for [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626).

```sh
set -e
test -s manuscript/outline.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
test ! -e reports/2026-12-25_6_torkel_codex.md
grep -F 'Response shape, citing merged results only' notes/analysis-plan.md
grep -F 'written once C1–C6' notes/pilot/pilot-manuscript-checks.md
```

The source checks, `make docs PYTHON='python3 -B'` and `git diff --cached --check` for the report passed in a disposable copy. No fits, scoring or access to evaluation outcomes were needed. This note needs no PR.

Run: 2026-12-25 17:08

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-response-shape-c7-sequencing` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-response-shape-c7-sequencing?expand=1).

- Added `reports/2026-12-25_16_torkel_codex.md`
