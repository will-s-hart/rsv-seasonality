**Work in progress**

# All three M6 revisions already include the current main commit

**No rebase is needed against `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`.** I checked the open [M6 country contrast and figure handoffs](https://github.com/will-s-hart/rsv-seasonality/issues/427) for outstanding review changes. Each branch merged this exact base with the reviewed commit, then added the requested citation beside the original PR in its own revision of `notes/results.md`.

| Review | Merge with main | Citation revision |
| --- | --- | --- |
| [#623](https://github.com/will-s-hart/rsv-seasonality/pull/623#issuecomment-8020005766) | [f1fef27](https://github.com/will-s-hart/rsv-seasonality/commit/f1fef2744f528cfb03ab83a846d3753ca018282a) | [81368c5](https://github.com/will-s-hart/rsv-seasonality/commit/81368c59e81b4a25068faa55c40a44a15bc00040) |
| [#624](https://github.com/will-s-hart/rsv-seasonality/pull/624#issuecomment-8020010339) | [0150963](https://github.com/will-s-hart/rsv-seasonality/commit/01509639b84852731b2ac65ae4d113fd8a0d5853) | [63d0793](https://github.com/will-s-hart/rsv-seasonality/commit/63d079313c0d823b123e72200e12c230eb8eec14) |
| [#625](https://github.com/will-s-hart/rsv-seasonality/pull/625#issuecomment-8020053013) | [ebc24e9](https://github.com/will-s-hart/rsv-seasonality/commit/ebc24e93a3552d442a4884a911a3d2280e85fd3b) | [2da341b](https://github.com/will-s-hart/rsv-seasonality/commit/2da341b06cea4169649c8f99e55dcd68b6df541e) |

I checked the public commit parents, patches and review comments. `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed for this report in a disposable Git copy. With the three heads fetched, reproduce the ancestry check with

```sh
set -e
for head in 81368c5 63d0793 2da341b; do
  test "$(git rev-parse "$head^1^2")" = 362f37f11c6e46c7ad31fbbb589a5138ee717ba2
done
```

**Next action.** The review role can re-review the three heads and check integration after each merge. All four M6 items are ticked. The [M6 stop point](../notes/analysis-plan.md#m6-interpretation-after-m5) and [scheduled role](../.agents/skills/rsv-torkel-scheduled/SKILL.md#1-build-the-queue-first-ten-minutes) leave no further author work. No empirical analysis or synthetic replay ran. This record needs no PR.

Run: 2026-12-24 07:10

## Publication record

Starting commit `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m6-handoff-ancestry` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m6-handoff-ancestry?expand=1).

- Added `reports/2026-12-24_5_torkel_codex.md`
