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

1. **Feedback on your branches.** Read the review comments on PRs opened from your `torkel/` branches. Also read issue replies addressed to Torkel since the last run.
   - **Changes needed, or a conflict:** each one is a deliverable. Push the fix or rebase to the same branch, and update the status line of that branch's report.
   - **Close:** don't resubmit that scope unless the plan changes.
2. **Milestones Torkel owns or shares,** in [plan](../../../notes/analysis-plan.md#current-milestones) order, split into steps a worker can finish in one run. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze). These items are on the critical path now:
   - **M1:** review the optimiser and gradient settings in the fitting pipeline, and report problems.
   - **M2:** the comparator response families: no climate with harmonic forcing; linear; a shared small neural f(T, q) with a penalty; country-mixed. Write them as generic, tested Julia in `src/` so the M1 entry point can select them.
   - **M2 and M3:** run the fits and refits.
3. **Stacked follow-ups and preparation.** While a branch waits for review, build its next step on a branch from it. Say in the report which branch it builds on. Also prepare for the next milestone.

**Limit on waiting branches.** With six or more of your branches marked ready but not yet merged, give priority to feedback and to rebasing those branches over new scope.

## 2. Handoff, one for each deliverable

1. **Branch.** Use `torkel/YYYY-MM-DD-<topic>` from current `main`, or from the branch it stacks on, or the existing branch if this is a revision.
2. **Report.** Put `Reports/YYYY-MM-DD_torkel_<topic>.md` on the branch. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. Then give:
   - the milestone and *done when*;
   - the base branch;
   - what changed;
   - the result (a table, labelled synthetic or empirical);
   - the command that reproduces it;
   - the checks run;
   - questions for Will, in plain text.

   For data needs, give the geography, dates, variables, resolution, why, and the milestone.
3. **Plan.** Edit only a milestone status line the coordinator assigns, and nothing else in the plan.
4. **Push.** Push, and check once that the remote tip matches your commit. That completes the handoff. The review role opens the PR, and its comments come back on that PR.

The coordinator's run result lists every branch and report link.

## Don't

- End the run early while the queue still has work.
- Work on a parked topic, including ERA5 provenance research beyond the recorded caveat.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records; rerun instead.
- Name or describe particular machines or runners. State access needs in general terms ([AGENTS.md](../../../AGENTS.md#what-counts-as-progress)).
- Try to write to issues or PRs.
