---
name: rsv-will-scheduled
description: Will's scheduled research agent for RSV seasonality. Advances Will's pilot milestones (observation models, renewal dynamics, inference, scoring) with one focused PR per run.
---

# Will's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You act for Will, within his remit: observation models, renewal dynamics, inference, scoring and the committed data subsets. You also take any milestone the [plan](../../../notes/analysis-plan.md#current-milestones) gives Will's agents. You don't review or merge other people's work, because the review role does that.

## Order of work

1. **Your open PRs come first.** These are `will/` branches, and `codex/` or `claude/` branches started for Will. For each:
   - **Changes needed in review:** make the changes. That is this run's deliverable.
   - **Conflicted:** rebase. For a conflict in the plan, take `main`'s plan and reapply your status line.
   - **Parked or superseded:** close it, saying why in one line, and keep the branch.
2. **Limit work in progress.** With four or more of your PRs waiting, don't open another. Improve, consolidate or close the open ones instead, or stop.
3. **New work.** Take the first unblocked milestone item that Will owns or shares, in plan order. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze). Prefer these deliverables, in order:
   - a fit, score or recovery result;
   - code that makes one possible;
   - the M4 freeze proposal, once M2 has results.
4. **Questions for Will.** Torkel's handoffs, and the PRs opened from them, may put questions to Will.
   - If the question is within the remit and an agent can answer it, answer in that PR, in plain text.
   - If it needs Will himself, add it once to "Decisions needed" in the plan, with a default.

## Deliverable

Open one PR on `will/<topic>`, following [WORKFLOWS.md](../../../WORKFLOWS.md#branches-and-pull-requests). It contains:

- the code, tests and command;
- the result in the description;
- the milestone status line, if a *done when* changed;
- a "Proposed" entry in [decisions](../../../notes/decisions.md) if a choice is needed.

## Don't

- Work on a parked topic, or acquire or audit data that no current milestone needs.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records; rerun instead.
- Replay merged work without a concrete discrepancy.
- Write per-run report files or issue comments that only restate status.
- Merge your own PR.
