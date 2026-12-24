---
name: rsv-scheduled-run
description: Common protocol for every scheduled RSV seasonality run (setup, run coordination with up to three parallel workers, scope check, proportionate verification, publishing, clean-up). Load it together with the role skill.
---

# Scheduled run: common protocol

## 1. Start

1. **Note the start time** (`date -u +%FT%TZ`) and the run's `Run:` stamp for PR descriptions (`TZ=Europe/London date '+%F %H:%M'`). Every decision about time in section 2 counts from here.
2. **Work from live `main`.** If the scheduler gave you a fresh checkout of live `main` for this run, work in it. If the checkout is behind `origin/main` or holds other work, clone afresh into scratch (section 4) and leave the old checkout alone. Note the commit you start from.
3. **Required reading.** Read [AGENTS.md](../../../AGENTS.md), the [plan](../../../notes/analysis-plan.md), the milestone tracking issues (`gh issue list --label tracking --json number,title,body`), the [decisions](../../../notes/decisions.md), the [results](../../../notes/results.md) and your role skill, and nothing else to begin with. Read more only for the deliverables you pick.

## 2. Time, queue and workers

The scheduled agent is the **run coordinator**. Research runs aim for **1–2 hours of real work and several deliverables**, not one quick fix. The project moves only if each run delivers. The time rules here apply to research runs. Review runs use the same limit of three workers but have no time target: they finish when the queue is done. Steering runs its own committee, as its skill describes, and isn't bound by these limits.

- **Build a queue first,** within about ten minutes. Rank 3–8 deliverables from your role's sources. Each deliverable is one PR or handoff that a worker can finish within the run; split large milestone items into steps that fit. If your feedback, the plan's stop point and task issues leave fewer than three, take those and end the run. Don't fill the queue with variants, or with one PR per figure: a set of related figures is one deliverable. Deliverables must touch separate files on separate branches, or be explicitly stacked: branched from another deliverable's branch, with that branch as the PR base. At most two of your role's open PRs or ready branches may be stacked on unmerged bases at any time.
- **Critical path first.** If the first unfinished milestone looks blocked by the other side, the first queue item is to unblock it, as [WORKFLOWS](../../../WORKFLOWS.md#work-held-up-by-the-other-side) describes. Preparing a later milestone comes after that, not instead of it.
- **Run up to three workers at once.** Use subagents for this: in Codex, `spawn_agent` (`collaboration.spawn_agent`); in Claude Code, the Agent tool. The prompt may set each worker's model and reasoning effort. Each worker owns one deliverable for as long as it needs, so don't divide the time budget between them. When a worker finishes, start the next deliverable in the queue. The coordinator stays light:
  - it briefs and checks workers;
  - between checks, it handles small items itself (closing a superseded PR, a rebase, answering a question);
  - it adds to the queue when a result opens new work.
- **Launch window.** Keep starting new deliverables until **60 minutes** have passed. After that, start no new deliverable unless it will clearly finish before 100 minutes. At **100 minutes**, tell running workers to wrap up. By **120 minutes**, everything is pushed, and an incomplete deliverable becomes a draft PR or a **Work in progress** report that says what's left.
- **Worker isolation.** Each worker gets its own clone or `git worktree` under the run's scratch root, and its own branch. Workers share the read-only pilot data and the Julia depot. They don't spawn further agents, and they don't edit the plan.
- **Worker brief.** Give every worker:
  - the deliverable;
  - its milestone, the *done when* item it advances, and its labels;
  - the run's `Run:` line for the PR description;
  - the branch and base;
  - the files in scope;
  - the decisions and defaults to use;
  - the stop point;
  - the checks to run;
  - what to return: the link, a one-paragraph result, the checks, the limits and any follow-ups.

  Workers follow sections 3–6 of this protocol.
- **Accept or retry.** When a worker returns, check that its PR or branch exists with a complete description and that CI has started. If a worker failed, relaunch it with a narrower brief, or record the blocker and move on to the next item.
- **Ending early.** End before 60 minutes only when the queue is genuinely empty. That means every item in your remit is blocked on a person or on review, with no feedback to act on, and there is no preparation the plan names or required test left to do. When every unticked *done when* item of a milestone in your remit waits on a person (a decision, a merge or a tag), that milestone gives no queue items. Take the preparation the plan names, or end the run and report the blocker in the run result. That is a correct run, not a failure. Being blocked on one milestone isn't an empty queue while another milestone or named preparation still gives work.
- **No subagents?** If the runtime has none, work through the queue one deliverable at a time under the same time rules.

## 3. Scope check, for each deliverable

Before a deliverable starts, write down four things; they go into its PR description or handoff report:

- the milestone;
- the deliverable;
- the *done when* it advances;
- the point at which work stops.

If you can't name a milestone or a `task` issue, don't do the work. These are out of bounds:

- parked topics;
- 2018–2019 outcomes before the freeze;
- new data acquisition, unless the milestone needs it.

Before acting, check whether an open PR, a Torkel branch or a settled decision already covers the work.

## 4. Scratch, data and Julia

Put worker worktrees, temporary files, depots and outputs under one scratch root that this run owns. The run's prompt gives `RSV_SCRATCH_ROOT`, `RSV_REMOTE` and `RSV_JULIA`, and may name a persistent Julia depot to use instead of a per-run one. Check its free space first; it may share a volume with the checkout and `/tmp`.

```sh
df -h . "${TMPDIR:-/tmp}" "$RSV_SCRATCH_ROOT"
scratch="$(mktemp -d "$RSV_SCRATCH_ROOT/rsv-run.XXXXXX")"
mkdir "$scratch/tmp" "$scratch/julia-depot"
export TMPDIR="$scratch/tmp" JULIA_DEPOT_PATH="$scratch/julia-depot:"
# only without a fresh checkout of live main (section 1); otherwise repo="$PWD":
git clone --no-tags --single-branch --branch main "$RSV_REMOTE" "$scratch/repo" && repo="$scratch/repo"
(cd "$repo" && "$RSV_JULIA" --startup-file=no --project=. scripts/check_setup.jl)
# one worktree per worker:
git -C "$repo" fetch origin && git -C "$repo" worktree add "$scratch/wt-<topic>" -b <branch> origin/main
```

If Julia isn't on `PATH`, look for an installed toolchain.

**Pilot data.** Reuse the staged pilot bundle and the weather delivery from the persistent storage the prompt names, if it has them. Don't rebuild or download pinned inputs again. The [data README](../../../data/README.md#receiving-check-for-the-four-location-pilot) has the single check command, if a digest check is needed at all.

**Retained outputs.** Keep an output only if a named later step needs it. Record it in the private index the prompt names, if there is one, with its purpose, SHA-256 and owner. Delete everything else at the end, including worker worktrees made from a checkout you were given.

## 5. Verify in proportion

| Change | Check |
| --- | --- |
| Code | `make check`; add `make test-profile` for fitting, scoring or recovery code and `make test-python` for Python ([AGENTS.md](../../../AGENTS.md#code-and-checks)). New numerical code needs tests; new differentiable code needs a gradient check against finite differences. |
| Results | The PR gives the command that produced them. Rerun once if in doubt. |
| Docs | `make docs`, and check the changed facts. |

Don't:

- rehash inputs that existing tools already verify;
- write receipts or verifiers for other verification;
- replay merged work without a concrete discrepancy;
- read back a GitHub write more than once.

## 6. Publish and hand off

- Follow [WORKFLOWS.md](../../../WORKFLOWS.md#branches-and-pull-requests): milestone and labels at creation, the description as the report ending with the `Run:` line, and your milestone's section of [results](../../../notes/results.md) for a headline result. Check once that your branch or PR shows the commit you pushed.
- **Access problems:** follow [WORKFLOWS.md](../../../WORKFLOWS.md#access-problems), then continue with work that doesn't need the access.
- **Run result.** The coordinator returns it to the scheduler; it is not committed. Keep it to about ten lines:
  - start and end times;
  - each deliverable, with its link and outcome;
  - the milestones advanced, and any blockers;
  - the checks run;
  - the next actions and their owners;
  - anything retained, and confirmation of clean-up.
- Keep private paths, credentials, restricted data and transcripts out of anything public.

## 7. Clean up

Wait for or stop your workers. Delete this run's scratch, including worktrees, except for retained outputs. Leave other runs' files alone. If free space is low, say so in the run result.
