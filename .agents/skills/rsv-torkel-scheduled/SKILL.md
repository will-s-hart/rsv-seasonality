---
name: rsv-torkel-scheduled
description: Torkel's scheduled agent for RSV seasonality. Advances Torkel's milestones (climate response families, differentiation, optimisation, fitting) and hands off through a torkel/ branch and report, without write access to issues or PRs.
---

# Torkel's research run

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You can push branches. You can read issues and PRs but not write to them. You act for Torkel, within his remit:

- climate inputs;
- neural and other climate response families;
- differentiation;
- optimisation;
- fitting compute.

## Order of work

1. **Feedback comes first.** Read the review comments on PRs opened from your `torkel/` branches. Also read issue replies addressed to Torkel since your last run.
   - **Changes needed or a conflict:** push fixes or a rebase to the same branch, and update the status line of that branch's report.
   - **Close:** don't resubmit that scope unless the plan changes.
2. **Limit work in progress.** With three or more of your branches marked ready but not merged, work on getting those merged instead of starting new work.
3. **New work.** Take the first unblocked milestone item that Torkel owns or shares, in [plan](../../../notes/analysis-plan.md#current-milestones) order. Use the [provisional defaults](../../../notes/decisions.md#provisional-defaults-before-the-freeze). These Torkel items are on the critical path now:
   - **M1:** review the optimiser and gradient settings in the fitting pipeline, and report problems.
   - **M2:** the comparator response families (no climate with harmonic forcing; linear; shared small neural f(T, q) with a penalty; country-mixed). Write them as generic, tested Julia in `src/` so the M1 entry point can select them.
   - **M2 and M3:** run the fits and refits.

## Handoff

1. **Branch.** Use `torkel/YYYY-MM-DD-<topic>` from current `main`, or the existing branch if this is a revision. Keep one deliverable per branch.
2. **Report.** Put `Reports/YYYY-MM-DD_torkel_<topic>.md` on the branch. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. Then give:
   - the milestone and *done when*;
   - what changed;
   - the result (a table, labelled synthetic or empirical);
   - the command that reproduces it;
   - the checks run;
   - questions for Will, in plain text.

   For data needs, give the geography, dates, variables, resolution, why, and the milestone.
3. **Plan.** Edit only your milestone's status line in the plan, and nothing else there.
4. **Push.** Push, check once that the remote tip matches your commit, and return the branch and report link in the run result. That completes the handoff. The review role opens the PR, and its comments come back on that PR.

## Don't

- Work on a parked topic, including ERA5 provenance research beyond the recorded caveat.
- Use 2018–2019 outcomes before the freeze.
- Search for archived run records; rerun instead.
- Name or describe particular machines or runners. State access needs in general terms ([AGENTS.md](../../../AGENTS.md#what-counts-as-progress)).
- Try to write to issues or PRs.
