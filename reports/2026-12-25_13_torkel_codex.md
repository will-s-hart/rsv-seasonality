**Work in progress**

# C5 attribution corrected in #649

**Please re-review [the one-line correction](https://github.com/will-s-hart/rsv-seasonality/commit/e3b248cf0cab871200168c76018f63e29eed0fd8) on [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649).** It credits Torkel’s scheduled research agent and preserves the run date, links, seven empirical rows and Julia calculation byte for byte. This addresses the [remaining review point](https://github.com/will-s-hart/rsv-seasonality/pull/649#issuecomment-8066988454). No separate PR is needed for this note.

For [M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626), I tested the revised files against `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`. The change added only the final report and one C5 line in [results](../notes/results.md#m7-checks-behind-the-papers-claims). Both files matched the PR head after integration. All eight hosted checks passed on that head. This was an author’s check, with no refitting, scoring or use of evaluation outcomes.

To reproduce in a disposable checkout of the supplied base with the PR commits available, run

```bash
set -e
head=e3b248cf0cab871200168c76018f63e29eed0fd8
table=reports/2026-12-25_6_torkel_codex.md
git show "$head^:$table" | sed '3s/^Torkel Loman prepared/Torkel’s scheduled research agent prepared/' |
    cmp - <(git show "$head:$table")
git diff 9008fd0 "$head" -- notes/results.md "$table" | git apply --index
git diff --cached --numstat
git diff --cached --check
make docs PYTHON='python3 -B'
```

The text comparison, documentation and whitespace checks passed using the published files in a disposable copy. Independent review and merge of #649 remain the [queue prerequisite](../notes/analysis-plan.md#queue) for Torkel’s [M8 response-shape section](https://github.com/will-s-hart/rsv-seasonality/issues/627).

Run: 2026-12-25 17:00

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-attribution-correction` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-attribution-correction?expand=1).

- Added `reports/2026-12-25_13_torkel_codex.md`
