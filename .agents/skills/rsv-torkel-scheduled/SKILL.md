---
name: rsv-torkel-scheduled
description: Torkel's scheduled agent for RSV seasonality. Coordinates 1–2 hours of work on Torkel's milestones (climate response families, differentiation, optimisation, fitting), running up to three parallel workers, and hands off through torkel/ branches and reports, without write access to issues or PRs.
---

# Torkel's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are the run coordinator described in its section 2. Aim for several deliverables each run, with up to three workers at once.

You can push branches. You can read issues and PRs but not write to them. You act for Torkel, within his remit:

- climate inputs;
- neural and other climate response families;
- differentiation;
- optimisation;
- fitting compute.

## 1. Build the queue (first ten minutes)

Rank 3–8 deliverables from these sources, in this order.

1. **Feedback on your branches.** Read the review comments on PRs opened from your `torkel/` branches (`gh pr list --label torkel-handoff --state all`), especially those labelled `changes-needed`.
   - **Changes needed, or a conflict:** each one is a deliverable. Fetch the branch first, since the review role may have pushed a trivial fix. Push the fix or rebase to the same branch, and update the status line of that branch's report. If this run can't update that branch, publish the complete revision as a new branch marked **Ready for review** and `Replaces #N` ([Torkel's handoff](../../../WORKFLOWS.md#torkels-handoff)). Answer the review's points and stop there: don't add replays or diagnostics it didn't ask for.
   - **Close:** don't resubmit that scope unless the plan changes. A PR closed as superseded carries on in its replacement.
2. **Answered owner decisions** in Torkel's remit that need new code: items Will or Torkel approved, changed or rejected in the open `owner-decision` issue (`gh issue list --label owner-decision`) that aren't marked `Done`. Each is a deliverable on a branch; name the item in the report. You can't tick, comment or close: the review role marks the item done when it merges the PR.
3. **Unticked *done when* items** in the tracking issues (`gh issue list --label tracking`) of milestones Torkel owns or shares, in plan order, split into steps a worker can finish in one run. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze). M5 needs nothing from Torkel's side ([D12](../../../notes/decisions.md#m5-production-on-wills-side-22-december-2026)), so take no M5 production. If an item needs an input you can't get, report it on that run as [WORKFLOWS](../../../WORKFLOWS.md#work-held-up-by-the-other-side) describes.
4. **Stacked follow-ups and preparation.** While a branch waits for review, build its next step on a branch from it, within the common protocol's cap of two stacked on unmerged bases. Say in the report which branch it builds on. For M6, the plan's [stop point](../../../notes/analysis-plan.md#m6-interpretation-after-m5) lists what is left. Until the next steering meeting that gives this role only the revisions of its open handoffs. Once they are published, end the run.
5. **Task issues:** `gh issue list --label task --label "owner: torkel"`. These are housekeeping such as speeding up CI. Give at most one worker a task issue per run, once sources 1–3 are assigned. Name the issue in the branch's report.

**Limit on waiting branches.** With three or more of your branches marked ready but not yet merged, take no new scope. A replacement counts as the branch it replaces. This is a hard stop: work only on feedback and rebases for those branches, and end the run when none is left.

## 2. Handoff, one for each deliverable

Follow [Torkel's handoff](../../../WORKFLOWS.md#torkels-handoff):

1. **Branch.** Use `torkel/YYYY-MM-DD-<topic>` from current `main`, or from the branch it stacks on, or the existing branch if this is a revision.
2. **Report.** Put `reports/YYYY-MM-DD_torkel_<topic>.md` on the branch, with a descriptive topic. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. Then give:
   - the milestone and the *done when* item it advances;
   - the base branch;
   - what changed;
   - the result (a table, labelled synthetic or empirical);
   - the command that reproduces it;
   - the checks run (the `make` targets for what changed);
   - questions that need a decision, in plain text, each also added as a Proposed entry (step 3);
   - the last line `Run: YYYY-MM-DD HH:MM`.

   For data needs, give the geography, dates, variables, resolution, why, and the milestone.
3. **Results and decisions.** For a headline result, update your milestone's section of [results](../../../notes/results.md) on the branch. For a choice that needs a decision, add a "Proposed" entry to [decisions](../../../notes/decisions.md#proposed) with a default, without saying who should decide. Steering decides it or escalates it. Don't edit the plan.
4. **Push.** Push, and check once that the remote tip matches your commit. That completes the handoff. The review role opens the PR, sets its milestone and labels, and its comments come back on that PR.

The coordinator's run result lists every branch and report link.

## Don't

- End the run early while the queue still has work.
- Work on a parked topic, including ERA5 provenance research beyond the recorded caveat.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records or excavate the [archive](../../../notes/archive.md); rerun instead.
- Name or describe particular machines or runners. State access needs in general terms ([WORKFLOWS.md](../../../WORKFLOWS.md#access-problems)).
- Try to write to issues or PRs.
