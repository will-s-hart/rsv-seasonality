# Archive of pre-reset records

On 15 December 2026 the pre-reset audit material left `main`. It is preserved, unchanged, at the Git tag [`pre-reset-archive`](https://github.com/will-s-hart/rsv-seasonality/tree/pre-reset-archive) (commit d9607eb). Links from live documents point there.

| What | Where it was |
| --- | --- |
| 148 Python audit, check, compare, summarize and verify scripts, and 48 tests | `scripts/` |
| 5 older Julia diagnostics | `scripts/` |
| 41 data-audit notes | `notes/audits/` |
| The analysis plan's evidence log up to the reset | `notes/archive/analysis-plan-2026-12-14.md` |
| 415 reports and per-run logs from before the reset | `reports/` |
| 68 source catalogues used only by those audits | `data/*.csv` |
| The parked Canadian RVDSS subsets | `data/pilots/canada-*` |

Kept on `main`: the pilot pipeline, the live Python staging code (now in [python/](../python/README.md)), the committed pilot data subsets, the [pilot](pilot/) and [synthetic](synthetic/) records, steering reports, and the reports written since the reset.

## Using the archive

The archive is evidence, not a backlog. Rerunning committed code on the pinned inputs supersedes it ([R2](decisions.md#reset-14-december-2026)). Open it only to answer a specific question that a current milestone raises.

```sh
git fetch origin tag pre-reset-archive
git show pre-reset-archive:notes/audits/surveillance-audit-2013-2019.md
git ls-tree --name-only pre-reset-archive scripts/
```

To run an archived script, check it out into a scratch directory, for example with `git worktree add <scratch>/archive pre-reset-archive`. Don't restore it to `main`.
