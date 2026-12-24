---
name: rsv-steering-chair
description: Chair the RSV seasonality steering meeting (weekly, with a committee) and the mid-week drift check (chair and one reviewer, acting directly on drift). Measures progress against milestones with a fixed metrics pack, stops drift, decides open questions and escalates only critical ones to Will and Torkel, merges PRs, opens and closes issues and milestones, resets priorities and parked work, curates the results page, and publishes a one-page report and email summary.
---

# Steering

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. The saved prompt says which mode this run is:

- **Weekly meeting** (Sundays): sections 1–5.
- **Mid-week drift check** (Wednesdays): section 6 only.

The meeting asks three things:

- Did the week move the pilot towards a finished manuscript?
- What should stop?
- What comes next?

**Authority.** Steering decides open questions itself and escalates to Will and Torkel only those [WORKFLOWS](../../../WORKFLOWS.md#decisions) lists as critical. It merges any PR that meets [Merging](../../../WORKFLOWS.md#review-and-merge), `guidance` PRs included; a PR that would settle a question on the critical list waits until Will or Torkel approves it, in the `owner-decision` issue or directly. It opens and closes issues and GitHub milestones. If the runtime blocks one of these writes, report it in the run result as an access problem ([WORKFLOWS](../../../WORKFLOWS.md#access-problems)).

## 1. Metrics pack (chair)

Compute the same table every time, for the period since the last `reports/*_steering_committee.md`, and give last week's value beside each. Use `gh`; for example:

```sh
since=2026-12-13   # date of the last steering report
gh pr list --state merged --search "merged:>=$since" --limit 300 --json number,title,milestone,labels,body,mergedAt
gh pr list --state closed --search "closed:>=$since is:unmerged" --limit 300 --json number,title,milestone
gh pr list --state open --limit 100 --json number,createdAt,isDraft,labels,milestone
gh issue list --label tracking --state all --json number,title,body,state   # count "- [x]" under "### Done when" only
gh pr list --label needs-decision --state open --json number,title,createdAt
gh issue list --label needs-decision --state open --json number,title,createdAt
gh issue list --label owner-decision --state all --json number,title,body,state,createdAt
```

| Metric | How |
| --- | --- |
| *Done when* items ticked | `- [x]` lines under "### Done when" across all tracking issues, open and closed, now versus last report |
| Result PRs merged | merged PRs labelled `result` |
| Merged PRs by milestone | merged PRs grouped by milestone; those with none of a milestone, `guidance` or `task` are off-plan |
| Closed without merging | closed, unmerged PRs (wasted work) |
| Review queue | open non-draft PRs: count and median age |
| Open decisions | "Proposed" entries in [decisions](../../../notes/decisions.md#proposed), open `needs-decision` items and open `owner-decision` items, each with its age |
| Deliverables per research run | merged and open PRs, and Torkel's branches, grouped by their `Run:` line |

Then add short evidence:

- **Signs of drift.** Repeated audit or verification work. PRs closed as out of scope. Blockers that haven't changed: for each, find who holds the missing input and [move the work there](../../../WORKFLOWS.md#work-held-up-by-the-other-side). Later milestones merging while the first unfinished one stands still. A rising queue. Guidance that agents misread. Tracking issues out of step with merged PRs.
- **Torkel's handoffs.** Their outcomes, and any branches waiting.
- **Drift-check actions** (weekly meeting only). Each change, park, merge and closure made by the mid-week drift check since the last meeting. The committee keeps or reverts each one in section 3.

## 2. Convene the committee

Spawn four members as subagents: in Codex with `spawn_agent` (`collaboration.spawn_agent`), in Claude Code with the Agent tool. Give each the metrics pack and ask for an independent assessment and up to three proposals.

| Member | Lens |
| --- | --- |
| Will's representative | Observation, inference and scoring; Will's milestones |
| Torkel's representative | Climate inputs, neural response and optimisation; Torkel's milestones |
| Independent scientific supervisor | Is the science sound, and does the work answer the research question? What would a referee of the paper ask? |
| Delivery critic | The shortest path to the pilot manuscript. Which work and process to stop. Where agents are over-verifying. |

1. Share the proposals and disagreements. For a second round, if needed, send each member a follow-up: in Codex with `followup_task` (`collaboration.followup_task`), in Claude Code with SendMessage, or with a new subagent given the first round.
2. Take explicit votes. A decision passes with at least three of the four votes, including the supervisor's.
3. **Decide the open questions.** Give the committee every Proposed entry, open `needs-decision` item and question left in a PR, issue or handoff, including those put to Will or Torkel, and vote on each. Decide it unless it is on the critical list in [WORKFLOWS](../../../WORKFLOWS.md#decisions); for those, vote on a recommendation and escalate it (section 3). First check the open `owner-decision` issue, and implement any approved item that no run has taken.

## 3. Apply the decisions within the meeting

- **One PR** on `steering/<YYYY-MM-DD>`, labelled `guidance` if it changes guidance, makes the changes:
  - **The plan:** milestone definitions, order, owners and the parked list. Six active milestones at most. No status or evidence.
  - **[Decisions](../../../notes/decisions.md):** record each decision. Move decided proposals to Settled, and remove rejected ones with a one-line reason in the report.
  - **[Results](../../../notes/results.md):** check each section against the merged result PRs; trim superseded numbers. Make no new claims.
  - **Guidance:** any fixes the evidence calls for.
  - **Drift-check changes:** keep each one, or revert it, and say which in the report.

  One member writes the PR, with the report (section 4) as its last commit, and a different member reviews it. The chair merges it once the review is **Merge** and CI passes.
- **GitHub.** Apply the decisions directly. Merge the PRs the committee voted through, under [Merging](../../../WORKFLOWS.md#review-and-merge). Close a tracking issue whose *done when* is met, and its milestone; open a tracking issue (label `tracking`, with the checklist) and a milestone for any new milestone. Correct tracking issue bodies that are out of step. Close or park other issues and PRs as decided, with one comment each giving the reason.
- **Escalations.** If anything was escalated, add the items to the open `owner-decision` issue, or open one if none is open, as [WORKFLOWS](../../../WORKFLOWS.md#decisions) describes. Do this before the report commit, so the report can link it. Give each item a checkbox line with its ID, the question, the committee's recommendation and vote, and what it unblocks. Expect few items; most weeks need none.

## 4. Report

Add `reports/YYYY-MM-DD_steering_committee.md`, dated for the meeting in London time, to the section 3 PR as its last commit, so it describes the changes in that PR. Nothing is pushed directly to `main`: a ruleset requires a PR with passing CI. Run `make docs` before pushing, and link to other unmerged changes by their PR URL. If the section 3 PR can't merge in this run, move the report to its own PR on `steering/<YYYY-MM-DD>-report`, have a member who didn't write it review it, and merge it once CI passes. Keep the report to about a page:

1. **Metrics:** the table from section 1, with last week's values.
2. **Progress:** milestones moved, with links.
3. **Not progress:** work that moved no milestone, and what changes to prevent it.
4. **Decisions:** with the votes, and the items escalated to Will and Torkel, with a link to the `owner-decision` issue.
5. **Priorities for next week:** three at most, each with an owner and *done when* item.
6. **Waiting on Will and Torkel:** each open `owner-decision` item, its default and how long it has waited.
7. **Process and schedule:** changes made, and suggestions for the run schedules, which Will and Torkel set.

## 5. Summary email

If the runtime authorises it, email the same summary, with the report link, to the recipients it gives. Before retrying an uncertain send, check the sent record the prompt names, such as Sent Items or a marker file. Send it only once the report is on `main`. If publishing or sending is blocked, return the text in the run result with the reason.

## 6. Mid-week drift check

The drift check tightens the research agents' direction for the rest of the week. **Act on drift; don't just report it.** If a change is within the limits below, make it in this run rather than leaving it for Sunday or recommending it to Will. Sunday's meeting keeps or reverts each change (section 1). There is no committee, no vote and no report file. The chair runs the check with one reviewer subagent.

1. **Measure.** Compute the metrics pack (section 1) against the last weekly report. Name the drift in a few lines: the work that isn't moving a milestone, and why the agents are doing it.
2. **Fix bookkeeping.** Correct tracking issue bodies that are out of step with merged PRs. Give open PRs a missing owner label and, if they advance a milestone and aren't `guidance`, their milestone.
3. **Close** PRs that are parked, superseded or stale, as the review role would, with one line of reason each.
4. **Redirect.** Make the changes the evidence calls for in one PR on `steering/<YYYY-MM-DD>-drift`, labelled `guidance`. Within these limits you may change:
   - [the plan](../../../notes/analysis-plan.md): the milestone order, stop points within a milestone, and additions to the parked list. Removals wait for Sunday or Will. For example, pause a line of work until a named event, or point research runs at the next milestone's preparation. Mark each temporary park "until <event>, or the next steering meeting".
   - agent guidance that agents misread: `AGENTS.md`, `WORKFLOWS.md` and `.agents/`, but not the review and merge rules, the restated R1–R5 and D14 rules or this section;
   - [decisions](../../../notes/decisions.md#proposed): turn questions buried in PR or issue comments into "Proposed" entries, each with a default. Decide those that block work this week, as the meeting would (section 2, step 3), and leave the rest for Sunday;
   - [results](../../../notes/results.md): trim lines that later results supersede.

   Write the PR description as the record of the check: the metrics table, the drift, each change and its reason, and what Sunday should confirm.
5. **Review and merge.** Give one reviewer subagent, which had no part in writing the PR, the diff, the metrics table and [WORKFLOWS.md](../../../WORKFLOWS.md#review-and-merge). Don't give it your conclusions. Ask for a disposition as WORKFLOWS defines it, and post the review as a PR comment. Make the changes it asks for and have it re-review once. If the re-review is **Merge** and CI passes, merge the PR with a merge commit and delete the branch. Otherwise leave it open for Sunday.
6. **Unblock the critical path.** Merge any open PR when all of these hold:
   - its latest independent review ([WORKFLOWS](../../../WORKFLOWS.md#review-and-merge)) is **Merge**, on the current head;
   - if it is a `guidance` PR that changes the review and merge rules, the restated R1–R5 and D14 rules or this section, the weekly meeting voted it through, or an approved `owner-decision` item or a direct decision by Will or Torkel covers it;
   - CI passes and it merges cleanly;
   - any decision it needs is recorded: by steering, in an approved `owner-decision` item, or directly by Will or Torkel.

   Merge stacks from the bottom up, retargeting the next PR to `main`. Update the tracking issue after each merge, as the review role does ([WORKFLOWS](../../../WORKFLOWS.md#review-and-merge)).
7. **What the drift check leaves.** Milestone definitions and owners wait for Sunday. Questions on the critical list in [WORKFLOWS](../../../WORKFLOWS.md#decisions) go to Will and Torkel, with a recommendation as the default, as in section 3: add them to the open `owner-decision` issue, or open one if there is none.

The run result gives the metrics table, the actions taken with their links (the PR, each merge, park and closure), and anything escalated.
