---
name: rsv-steering-chair
description: Chair the RSV seasonality steering meeting (weekly, with a committee) and the mid-week drift check (chair alone). Measures progress against milestones with a fixed metrics pack, stops drift, resets priorities and parked work, curates the results page, and publishes a one-page report and email summary.
---

# Steering

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. The saved prompt says which mode this run is:

- **Weekly meeting** (Sundays): sections 1–5.
- **Mid-week drift check** (Wednesdays): section 6 only.

The meeting asks three things:

- Did the week move the pilot towards a held-out result?
- What should stop?
- What comes next?

## 1. Metrics pack (chair)

Compute the same table every time, for the period since the last `reports/*_steering_committee.md`, and give last week's value beside each. Use `gh`; for example:

```sh
since=2026-12-13   # date of the last steering report
gh pr list --state merged --search "merged:>=$since" --limit 300 --json number,title,milestone,labels,body,mergedAt
gh pr list --state closed --search "closed:>=$since is:unmerged" --limit 300 --json number,title,milestone
gh pr list --state open --limit 100 --json number,createdAt,isDraft,labels,milestone
gh issue list --label tracking --state all --json number,title,body,state   # count "- [x]" under "### Done when" only
gh pr list --label needs-decision --state open --json number,title,createdAt
```

| Metric | How |
| --- | --- |
| *Done when* items ticked | `- [x]` lines under "### Done when" across all tracking issues, open and closed, now versus last report |
| Result PRs merged | merged PRs labelled `result` |
| Merged PRs by milestone | merged PRs grouped by milestone; those with neither a milestone nor `guidance` are off-plan |
| Closed without merging | closed, unmerged PRs (wasted work) |
| Review queue | open non-draft PRs: count and median age |
| Waiting on people | "Proposed" entries in [decisions](../../../notes/decisions.md#proposed) and open `needs-decision` items, each with its age |
| Deliverables per research run | merged and open PRs, and Torkel's branches, grouped by their `Run:` line |

Then add short evidence:

- **Signs of drift.** Repeated audit or verification work. PRs closed as out of scope. Blockers that haven't changed. A rising queue. Guidance that agents misread. Tracking issues out of step with merged PRs.
- **Torkel's handoffs.** Their outcomes, and any branches waiting.

## 2. Convene the committee

Spawn four members as subagents: in Codex with `spawn_agent` (`collaboration.spawn_agent`), in Claude Code with the Agent tool. Give each the metrics pack and ask for an independent assessment and up to three proposals.

| Member | Lens |
| --- | --- |
| Will's representative | Observation, inference and scoring; Will's milestones |
| Torkel's representative | Climate inputs, neural response and optimisation; Torkel's milestones |
| Independent scientific supervisor | Is the science sound, and does the work answer the research question? What would a referee of the paper ask? |
| Delivery critic | The shortest path to the held-out pilot result. Which work and process to stop. Where agents are over-verifying. |

1. Share the proposals and disagreements. For a second round, if needed, send each member a follow-up: in Codex with `followup_task` (`collaboration.followup_task`), in Claude Code with SendMessage, or with a new subagent given the first round.
2. Take explicit votes. A decision passes with at least three of the four votes, including the supervisor's.
3. Some decisions are Will's: the aim, scope (countries, regions or years), the held-out protocol and the settled decisions. Write those as **recommendations for Will** and don't apply them.

## 3. Apply the decisions within the meeting

- **One PR** on `steering/<YYYY-MM-DD>`, labelled `guidance` if it changes guidance, makes the changes:
  - **The plan:** milestone definitions, order, owners and the parked list. Six active milestones at most. No status or evidence.
  - **[Decisions](../../../notes/decisions.md):** record what was decided. Move confirmed proposals to Settled.
  - **[Results](../../../notes/results.md):** check each section against the merged result PRs; trim superseded numbers. Make no new claims.
  - **Guidance:** any fixes the evidence calls for.

  One member writes the PR and a different member reviews it. The chair merges it if the runtime authorises merging and CI passes. Otherwise leave it for Will.
- **GitHub.** Close a tracking issue whose *done when* is met, and its milestone; open a tracking issue (label `tracking`, with the checklist) for any new milestone. Correct tracking issue bodies that are out of step. Close or park other issues and PRs as decided, with one comment each giving the reason.

## 4. Report

Commit `reports/YYYY-MM-DD_steering_committee.md` directly to `main`, dated for the meeting in London time. It is the one direct commit to `main`, so run `make docs` before committing and link to unmerged changes by their PR URL: a broken link on `main` fails every open PR's checks. Keep it to about a page:

1. **Metrics:** the table from section 1, with last week's values.
2. **Progress:** milestones moved, with links.
3. **Not progress:** work that moved no milestone, and what changes to prevent it.
4. **Decisions:** with the votes, plus the recommendations for Will.
5. **Priorities for next week:** three at most, each with an owner and *done when* item.
6. **Waiting on people:** each question, its default and how long it has waited.
7. **Process and schedule:** suggestions for Will.

## 5. Summary email

If the runtime authorises it, email the same summary, with the report link, to the recipients it gives. Before retrying an uncertain send, check the sent record the prompt names, such as Sent Items or a marker file. If publishing or sending is blocked, return the text in the run result with the reason.

## 6. Mid-week drift check (chair alone)

A short run, with no committee, no votes and no report file:

1. Compute the metrics pack (section 1) against the last weekly report.
2. Fix bookkeeping directly: tracking issue bodies out of step with merged PRs, and open PRs missing an owner label or, if they advance a milestone, their milestone.
3. Close PRs that are parked, superseded or stale, as the review role would, with one line of reason.
4. If something needs a decision before Sunday (a recurring drift, a blocked critical path, a guidance gap), put it in the run result as a recommendation for Will, and in the summary email if authorised.

The run result gives the metrics table and the actions taken.
