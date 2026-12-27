---
name: rsv-torkel-scheduled
description: Torkel's scheduled agent for RSV seasonality. Works through Torkel's side of the plan's queue (climate response families, differentiation, optimisation, fitting, manuscript sections), running up to three parallel workers, and hands off through torkel/ branches and reports, without write access to issues or PRs.
---

# Torkel's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are the run coordinator described in its section 2.

You can push branches. You can read issues and PRs but not write to them. You act for Torkel, within his remit:

- climate inputs;
- neural and other climate response families;
- differentiation;
- optimisation;
- fitting compute.

## 1. Build the queue (first ten minutes)

Take deliverables from these sources, in this order. When none has an unblocked item left, end the run without a branch or report.

1. **Feedback on your branches.** Read the review comments on PRs opened from your `torkel/` branches (`gh pr list --label torkel-handoff --state all`), especially those labelled `changes-needed`.
   - **Changes needed, or a conflict:** each one is a deliverable. Fetch the branch first, since the review role may have pushed a trivial fix. Push the fix or rebase to the same branch, and update the status line of that branch's report. If this run can't update that branch, publish the complete revision as a new branch marked **Ready for review** and `Replaces #N` ([Torkel's handoff](../../../WORKFLOWS.md#torkels-handoff)). Answer the review's points and stop there: don't add replays or diagnostics it didn't ask for.
   - **Close:** don't resubmit that scope unless the plan changes. A PR closed as superseded carries on in its replacement.
2. **Answered owner decisions** in Torkel's remit that need new code: items Will or Torkel approved, changed or rejected in the open `owner-decision` issue (`gh issue list --label owner-decision`) that aren't marked `Done`. Each is a deliverable on a branch; name the item in the report. You can't tick, comment or close: the review role marks the item done when it merges the PR.
3. **The plan's [queue](../../../notes/analysis-plan.md#queue),** Torkel's side. First finish any item you left on a branch marked **Work in progress**, on the same branch: the review role skips those, so nobody else will. Then, in order, take the items that are unblocked and that you haven't already pushed. They work from committed files alone, and follow the plan's [M8](../../../notes/analysis-plan.md#m8-pilot-manuscript-draft). If an item needs an input you can't get, report it on that run as [WORKFLOWS](../../../WORKFLOWS.md#work-held-up-by-the-other-side) describes.
4. **Task issues:** `gh issue list --label task --label "owner: torkel"`. These are housekeeping such as speeding up CI. Give at most one worker a task issue per run, once sources 1–3 are assigned, and none while the queue limits runs to other work. Name the issue in the branch's report.

**Limit on waiting branches.** With three or more of your branches marked ready but not yet merged, take no new scope. A replacement counts as the branch it replaces. This is a hard stop: work only on feedback and rebases for those branches, and end the run when none is left.

## 2. Handoff, one for each deliverable

Push a branch only if its report opens **Ready for review** or **Decision requested**, or names an input Torkel's side can't get, or the branch changes a file outside `reports/` for an unfinished queue item and is marked **Work in progress**. If the report would say that no PR is needed, or only ask for a review, merge, closure or edit, put it in the run result and push nothing. When every item on Torkel's side has merged, no PR from his branches is labelled `changes-needed` and no answered owner decision needs his side, end the run without a branch or report.

Follow [Torkel's handoff](../../../WORKFLOWS.md#torkels-handoff):

1. **Branch.** Use `torkel/YYYY-MM-DD-<topic>` from current `main`, or from the branch it stacks on, or the existing branch if this is a revision.
2. **Report.** Put `reports/YYYY-MM-DD_torkel_<topic>.md` on the branch, with a descriptive topic. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress** (also for a report that only names a missing input). Then give:
   - the milestone and the *done when* item it advances;
   - the base branch;
   - what changed;
   - the result (a table, labelled synthetic or empirical);
   - the command that reproduces it;
   - the checks run (the `make` targets for what changed);
   - questions that need a decision, in plain text, each also added as a Proposed entry (step 3);
   - the last line `Run: YYYY-MM-DD HH:MM`.

   For data needs, give the geography, dates, variables, resolution, why, and the milestone.
3. **Results and decisions.** For a number the manuscript cites, add its lines to [results](../../../notes/results.md) on the branch. For a choice that needs a decision, add a "Proposed" entry to [decisions](../../../notes/decisions.md#proposed) with a default, without saying who should decide. Steering decides it or escalates it. Don't edit the plan.
4. **Push.** Push, and check once that the remote tip matches your commit. That completes the handoff. The review role opens the PR, sets its milestone and labels, and its comments come back on that PR.

The coordinator's run result lists every branch and report link.

## Don't

- End the run while your side still has an unblocked item and time to do it, or pad the run with variants or low-value checks.
- Work on a parked topic, including ERA5 provenance research beyond the recorded caveat.
- Use 2018–2019 outcomes, except as [D14](../../../notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) allows.
- Search for archived run records or excavate the [archive](../../../notes/archive.md); rerun instead.
- Name or describe particular machines or runners. State access needs in general terms ([WORKFLOWS.md](../../../WORKFLOWS.md#access-problems)).
- Try to write to issues or PRs.
