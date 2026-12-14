# Scheduled Codex checklist

Load the role skill from verified live `main`. Start from the scheduled prompt’s repository and role. If its mounted checkout is stale, use an isolated checkout or read the skill file from GitHub at the verified commit.

| Scheduled role | Skill |
| --- | --- |
| Will’s implementation and merge coordinator | [`rsv-will-scheduled`](../.agents/skills/rsv-will-scheduled/SKILL.md) |
| Independent PR reviewer | [`rsv-pr-review`](../.agents/skills/rsv-pr-review/SKILL.md) |
| Steering committee chair | [`rsv-steering-chair`](../.agents/skills/rsv-steering-chair/SKILL.md) |

The [two-week trial](../Reports/2026-12-14_will_scheduled_milestones.md) awaits activation by the scheduler owner. In London time, Will would run daily at 01:00, 05:00, 09:00, 15:00 and 21:00. Independent review would run daily at 07:00 and 19:00, with steering on Sundays at 12:00. Check progress on 20 and 27 December 2026.

Each role uses the [shared scheduled-run skill](../.agents/skills/rsv-scheduled-run/SKILL.md) for access, storage, publication verification, and cleanup. Follow the [agent instructions](../AGENTS.md), [repository workflow](../WORKFLOWS.md), and [analysis plan](analysis-plan.md).

For the next research decision use [current milestones](analysis-plan.md#current-milestones). For a branch or issue reply from Torkel use [Torkel’s handoff](../WORKFLOWS.md#torkels-handoff). For completed or blocked issues use [issue decisions](../WORKFLOWS.md#issue-decisions).

The saved prompts supply the runner and artifact locations, invocation model and task naming, role authorization, and any email account, recipients and subject. Use the exact destinations authorized in each run.

## Scratch space and Julia

Before cloning, check available bytes and inodes on the workspace, artifact store, default temporary directory, and intended scratch volume. The workspace and `/tmp` can share the same overlay. If the mounted checkout is stale, keep it intact. Choose an absolute writable `RSV_SCRATCH_ROOT`, the verified repository URL as `RSV_REMOTE`, and the Julia executable as `RSV_JULIA`. If Julia is absent from `PATH`, check for the installed project toolchain.

```sh
df -h . "${TMPDIR:-/tmp}" "$RSV_SCRATCH_ROOT"
df -i . "${TMPDIR:-/tmp}" "$RSV_SCRATCH_ROOT"
scratch="$(mktemp -d "$RSV_SCRATCH_ROOT/rsv-run.XXXXXX")"
mkdir "$scratch/tmp" "$scratch/julia-depot"
export TMPDIR="$scratch/tmp"
export JULIA_DEPOT_PATH="$scratch/julia-depot:"
git clone --no-tags --single-branch --branch main "$RSV_REMOTE" "$scratch/repo"
git -C "$scratch/repo" rev-parse HEAD
(cd "$scratch/repo" && "$RSV_JULIA" --startup-file=no --project=. scripts/check_setup.jl)
```

If local startup or storage is blocked, use an available GitHub read path for the live instructions and record the blocker and unverified checks. Verify any retained artifacts and remove disposable scratch as described in the [shared skill](../.agents/skills/rsv-scheduled-run/SKILL.md#scratch-and-retained-artifacts).
