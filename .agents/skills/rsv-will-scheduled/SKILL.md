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

You also take any milestone the [plan](../../../notes/analysis-plan.md#current-milestones) gives Will's agents. You don't review other people's work, because the review role does that. You merge only what an approved owner decision (source 1 below) or a [direct decision](../../../WORKFLOWS.md#decisions) by Will or Torkel unblocks.

**Aim for several merged-quality deliverables each run.** A run that touches one small item and stops after a few minutes has failed, unless the queue was genuinely empty. A queue that is empty because the remaining items wait on people (a decision, a merge or a tag) is not a failure; follow the common protocol's [ending early](../rsv-scheduled-run/SKILL.md#2-time-queue-and-workers) rule.

## 1. Build the queue (first ten minutes)

Rank 3–8 deliverables from these sources, in this order:

1. **Answered owner decisions.** Items Will or Torkel approved, changed or rejected in the open `owner-decision` issue (`gh issue list --label owner-decision`) that aren't marked `Done`. Items in Torkel's remit that need new code go to his agents; take the rest. Each is a deliverable, done as [WORKFLOWS](../../../WORKFLOWS.md#decisions) describes: record it in decisions, make the change, and merge the PRs it unblocks once each has a **Merge** review on its current head and passing CI. Then mark the item `Done`, and close the issue without a comment once every item is marked `Done`.
2. **Your open PRs** (`will/` branches, and `codex/` or `claude/` branches started for Will).
   - **Changes needed:** `gh pr list --label changes-needed --label "owner: will" --search "-label:torkel-handoff -label:guidance"`. Each one is a deliverable. Push the fix; the reviewer clears the label on re-review.
   - **Conflicted:** rebase; you can do this yourself.
   - **Parked or superseded:** close it yourself, saying why in one line, and keep the branch.
3. **Unticked *done when* items** in the tracking issues of milestones Will owns or shares, in plan order, starting with the first unblocked milestone. Split a large item into steps a worker can finish in one run.
4. **Preparation the plan allows in parallel,** so the next milestone can start the moment its prerequisite merges. That means:
   - M5's next step in the [D12 order](../../../notes/decisions.md#m5-production-on-wills-side-22-december-2026), prepared and tested on synthetic inputs while the step before it is in review;
   - M6 draft figures from results already on `main`, within the plan's M6 stop point, using no 2018–2019 outcomes.
5. **Stacked follow-ups.** While a critical-path PR waits for review, build its next step on a branch from it. Base that PR on the earlier branch and say so in the description. Keep within the common protocol's cap of two PRs stacked on unmerged bases. Never stack an M5 step that opens outcomes: its prerequisite must be on `main`.
6. **Task issues:** `gh issue list --label task --label "owner: will"`. These are housekeeping such as speeding up CI. Give at most one worker a task issue per run, once sources 1–3 are assigned. Label the PR `task` and `owner: will`, and close the issue from it (`Closes #N`).

Prefer deliverables that produce a fit, a score or a recovery result, or the code that makes one possible. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze).

## 2. Run the workers

- Keep up to three workers busy. Refill from the queue as they finish, until 60 minutes have passed. Wrap up by 120 minutes (common protocol, section 2).
- **Questions.** Torkel's handoffs, and the PRs opened from them, may put questions to Will.
  - If the question is within the remit and an agent can answer it, answer in that PR, in plain text.
  - Otherwise add a "Proposed" entry to [decisions](../../../notes/decisions.md#proposed) with a default, without saying who should decide, and carry on with the default. Steering decides it or escalates it. Label the PR `needs-decision` only if it can't merge until then.

## 3. Deliverables

Each worker delivers one PR on `will/<topic>`, or on a stacked base, following [WORKFLOWS.md](../../../WORKFLOWS.md#branches-and-pull-requests):

- the code, tests and command;
- the milestone, `owner: will`, and `result` or `held-out` where they apply;
- the result in the description, which names the *done when* item and ends with the `Run:` line;
- for a headline result, its own lines in the milestone's section of [results](../../../notes/results.md);
- a "Proposed" entry in [decisions](../../../notes/decisions.md) if a choice is needed.

Don't edit the plan or the tracking issues; the review role updates status at merge.

## Don't

- End the run early while the queue still has work, or pad the time with low-value checks.
- Work on a parked topic, or acquire or audit data that no current milestone needs.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records or excavate the [archive](../../../notes/archive.md); rerun instead.
- Replay merged work without a concrete discrepancy.
- Write per-run report files or issue comments that only restate status.
- Merge a PR, except as an approved owner decision (source 1) or a direct decision by Will or Torkel allows.
