---
name: rsv-scheduled-run
description: Common protocol for every scheduled RSV seasonality run (setup, scope check, proportionate verification, publishing, clean-up). Load it together with the role skill.
---

# Scheduled run: common protocol

## 1. Start

1. **Work from live `main`.** If the checkout you were given is behind `origin/main`, clone afresh into scratch (section 3) and leave the old checkout alone. Note the commit you start from.
2. **Required reading.** Read [AGENTS.md](../../../AGENTS.md), the [plan](../../../notes/analysis-plan.md), the [decisions](../../../notes/decisions.md) and your role skill, and nothing else to begin with. Read more only for the task you pick.
3. **Budget.** At most 1–2 hours, for one deliverable. Stop early if nothing useful can be done. An empty run is fine; a busy-work PR is not.

## 2. Scope check, before any work

Write down four things; they go into your PR description or handoff report:

- the milestone;
- the deliverable;
- the *done when* it advances;
- the point at which you will stop.

If you can't name a milestone, don't do the work. These are out of bounds:

- parked topics;
- 2018–2019 outcomes before the freeze;
- new data acquisition, unless the milestone needs it.

Before acting, check whether an open PR, a Torkel branch or a settled decision already covers the work.

## 3. Scratch, data and Julia

Put the checkout, temporary files, depots and outputs under one scratch root that this run owns. Check its free space first; it may share a volume with the checkout and `/tmp`.

```sh
df -h . "${TMPDIR:-/tmp}" "$RSV_SCRATCH_ROOT"
scratch="$(mktemp -d "$RSV_SCRATCH_ROOT/rsv-run.XXXXXX")"
mkdir "$scratch/tmp" "$scratch/julia-depot"
export TMPDIR="$scratch/tmp" JULIA_DEPOT_PATH="$scratch/julia-depot:"
git clone --no-tags --single-branch --branch main "$RSV_REMOTE" "$scratch/repo"
(cd "$scratch/repo" && "$RSV_JULIA" --startup-file=no --project=. scripts/check_setup.jl)
```

If Julia isn't on `PATH`, look for an installed toolchain.

**Pilot data.** Reuse the staged pilot bundle and the weather delivery from your runtime's persistent storage, if it has them. Don't rebuild or download pinned inputs again. The [data README](../../../data/README.md#receiving-check-for-the-four-location-pilot) has the single check command, if a digest check is needed at all.

**Retained outputs.** Keep an output only if a named later step needs it. Record it in the runtime's private index, if there is one, with its purpose, SHA-256 and owner. Delete everything else at the end.

## 4. Verify in proportion

| Change | Check |
| --- | --- |
| Code | `scripts/check_setup.jl` and `test/runtests.jl`. Add the Python fixtures (`python -B -m unittest discover -s scripts -p 'test_*.py'`) if Python changed. New numerical code needs tests; new differentiable code needs a gradient check against finite differences. |
| Results | The PR gives the command that produced them. Rerun once if in doubt. |
| Docs | Check the changed links and facts. |

Don't:

- rehash inputs that existing tools already verify;
- write receipts or verifiers for other verification;
- replay merged work without a concrete discrepancy;
- read back a GitHub write more than once.

## 5. Publish and hand off

- Follow [WORKFLOWS.md](../../../WORKFLOWS.md). Check once that your branch or PR shows the commit you pushed.
- **Access problems.** If you can't reach something you need (data, compute, credentials, network or a permission), say so in general terms. Give the resource, the operation, why it matters and the milestone it blocks. Ask for any run or person with that access to do it. Don't describe machines or runner environments in public outputs. Continue with work that doesn't need the access.
- **Run result.** Return it to the scheduler; it is not committed. Keep it to 3–8 lines:
  - what changed, with links;
  - the milestone advanced, or the blocker;
  - the checks run;
  - the next action and its owner;
  - anything retained, and confirmation of clean-up.
- Keep private paths, credentials, restricted data and transcripts out of anything public.

## 6. Clean up

Stop your workers. Delete this run's scratch, except for retained outputs. Leave other runs' files alone. If free space is low, say so in the run result.
