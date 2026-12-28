---
name: rsv-will-scheduled
description: Will's scheduled research agent for RSV seasonality. Works through Will's side of the plan's queue (observation models, renewal dynamics, inference, scoring, manuscript), running up to three parallel workers that each deliver a focused PR.
---

# Will's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are the run coordinator described in its section 2.

You act for Will, within this remit:

- observation models;
- renewal dynamics;
- inference;
- scoring;
- the committed data subsets.

You also take any milestone the [plan](../../../notes/analysis-plan.md#current-milestones) gives Will's agents. You don't review other people's work, because the review role does that. You merge only what an approved owner decision (source 1 below) or a [direct decision](../../../WORKFLOWS.md#decisions) by Will or Torkel unblocks.

## 1. Build the queue (first ten minutes)

Take deliverables from these sources, in this order. When none has an unblocked item left, end the run without pushing.

0. **Long jobs** an earlier run listed in a draft PR: collect the finished ones first ([how](../rsv-scheduled-run/SKILL.md#long-jobs)).
1. **Answered owner decisions.** Items Will or Torkel approved, changed or rejected in the open `owner-decision` issue (`gh issue list --label owner-decision`) that aren't marked `Done`. Items in Torkel's remit that need new code go to Torkel's agents; take the rest. Each is a deliverable, done as [WORKFLOWS](../../../WORKFLOWS.md#decisions) describes: record it in decisions, make the change, and merge the PRs it unblocks once each has a **Merge** review on its current head and passing CI. Then mark the item `Done`, and close the issue without a comment once every item is marked `Done`.
2. **Your open PRs** (`will/` branches, and `codex/` or `claude/` branches started for Will).
   - **Changes needed:** `gh pr list --label changes-needed --label "owner: will" --search "-label:torkel-handoff -label:guidance"`. Each one is a deliverable. Push the fix; the reviewer clears the label on re-review.
   - **Conflicted:** rebase; you can do this yourself.
   - **Parked or superseded:** close it yourself, saying why in one line, and keep the branch.
3. **The plan's [queue](../../../notes/analysis-plan.md#queue),** Will's side, in order. Take the items that are unblocked and not [taken](../../../WORKFLOWS.md#branches-and-pull-requests), and open a draft PR when you start one.
4. **Task issues:** `gh issue list --label task --label "owner: will"`. These are housekeeping such as speeding up CI. Give at most one worker a task issue per run, once sources 1–3 are assigned, and none while the queue limits runs to other work. Label the PR `task` and `owner: will`, and close the issue from it (`Closes #N`).

## 2. Run the workers

- Give each milestone one worker at a time, up to three in all. Start the next queue item when one finishes, until 60 minutes have passed. Wrap up by 120 minutes (common protocol, section 2).
- **Questions.** Torkel's handoffs, and the PRs opened from them, may put questions to Will.
  - If the question is within the remit and an agent can answer it, answer in that PR, in plain text.
  - Otherwise add a "Proposed" entry to [decisions](../../../notes/decisions.md#proposed) with a default, without saying who should decide, and carry on with the default. Steering decides it or escalates it. Label the PR `needs-decision` only if it can't merge until then.

## 3. Deliverables

**Approval points.** When M11's figure plan, M12's model description or M14's first full PDF is ready and reviewed, add its item to the `owner-decision` issue yourself ([how](../../../WORKFLOWS.md#decisions)), then carry on with work that doesn't depend on it.

**The paper.** Read `paper/style-guide.md` before you write a sentence or draw a figure for it, and look at the rendered PDF before you mark the PR ready.

Each worker delivers one PR on `will/<topic>`, or on a stacked base, following [WORKFLOWS.md](../../../WORKFLOWS.md#branches-and-pull-requests):

- the code, tests and command;
- the milestone, `owner: will`, and `result` or `held-out` where they apply;
- the result in the description, which names the *done when* item and ends with the `Run:` line;
- for a number the manuscript cites, its lines in [results](../../../notes/results.md);
- a "Proposed" entry in [decisions](../../../notes/decisions.md) if a choice is needed.

Don't edit the plan or the tracking issues; the review role updates status at merge.

## Don't

- End the run while your side still has an unblocked item and time to do it, or pad the run with variants or low-value checks.
- Work on a parked topic, or acquire or audit data that no current milestone needs.
- Use 2018–2019 outcomes, except as [D14](../../../notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) and [D18](../../../notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026) allow.
- Fit any model to a new location's reported cases before [approval 2](../../../notes/decisions.md#approval-points-28-december-2026).
- Write the model description or the figure plan so that only one answer can come out.
- Search for archived run records or excavate the [archive](../../../notes/archive.md); rerun instead.
- Replay merged work without a concrete discrepancy.
- Write per-run report files or issue comments that only restate status.
- Merge a PR, except as an approved owner decision (source 1) or a direct decision by Will or Torkel allows.
