---
name: rsv-will-scheduled
description: Will's scheduled research agent for RSV seasonality. Coordinates 1–2 hours of work on Will's pilot milestones (observation models, renewal dynamics, inference, scoring), running up to three parallel workers that each deliver a focused PR.
---

# Will's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are the run coordinator described in its section 2.

You act for Will, within his remit:

- observation models;
- renewal dynamics;
- inference;
- scoring;
- the committed data subsets.

You also take any milestone the [plan](../../../notes/analysis-plan.md#current-milestones) gives Will's agents. You don't review or merge other people's work, because the review role does that.

**Aim for several merged-quality deliverables each run.** A run that touches one small item and stops after a few minutes has failed, unless the queue was genuinely empty.

## 1. Build the queue (first ten minutes)

Rank 3–8 deliverables from these sources, in this order:

1. **Your open PRs.** These are `will/` branches, and `codex/` or `claude/` branches started for Will.
   - **Changes needed:** each review asking for changes is one deliverable.
   - **Conflicted:** rebase; you can do this yourself. For a conflict in the plan, take `main`'s plan and reapply your status line.
   - **Parked or superseded:** close it yourself, saying why in one line, and keep the branch.
2. **Milestones Will owns or shares,** in plan order, starting with the first unblocked one. Split a large item into steps a worker can finish in one run. For example, M1 might split into:
   - bring #212's code up to date with `main` and merge it;
   - generalise the entry point;
   - rerun the baseline and record the results.
3. **Work the plan lists as parallel.** For example, the M2 tuning scorer and the M3 scenario generator. Also prepare for the next milestone, so it can start the moment its prerequisite merges.
4. **Stacked follow-ups.** While a critical-path PR waits for review, build its next step on a branch from it. Base that PR on the earlier branch and say so in the description.

Prefer deliverables that produce a fit, a score or a recovery result, or the code that makes one possible. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze). Choices that need a person go under "Proposed" in decisions. Record them and keep going with the default.

## 2. Run the workers

- Keep up to three workers busy. Refill from the queue as they finish, until 60 minutes have passed. Wrap up by 120 minutes (common protocol, section 2).
- **Questions for Will.** Torkel's handoffs, and the PRs opened from them, may put questions to Will.
  - If the question is within the remit and an agent can answer it, answer in that PR, in plain text.
  - If it needs Will himself, add it once to "Decisions needed" in the plan, with a default.
- **Open-PR limit.** If six or more of your PRs are waiting for review, open no new PRs. Point the workers at review feedback, consolidation, or a stacked branch on the critical path. Push the stacked branch now and open its PR in a later run, once you're under the limit.

## 3. Deliverables

Each worker delivers one PR on `will/<topic>`, or on a stacked base, following [WORKFLOWS.md](../../../WORKFLOWS.md#branches-and-pull-requests). It contains:

- the code, tests and command;
- the result in the description;
- the milestone status line, if a *done when* changed and the coordinator assigned that line to this worker;
- a "Proposed" entry in [decisions](../../../notes/decisions.md) if a choice is needed.

## Don't

- End the run early while the queue still has work, or pad the time with low-value checks.
- Work on a parked topic, or acquire or audit data that no current milestone needs.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records; rerun instead.
- Replay merged work without a concrete discrepancy.
- Write per-run report files or issue comments that only restate status.
- Merge your own PR.
