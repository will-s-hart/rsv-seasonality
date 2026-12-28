---
name: rsv-steering-chair
description: Chair the RSV seasonality steering meeting (weekly, with a committee), the mid-week drift check (chair and one reviewer, acting directly on drift) and the daily planning check (keeps both sides supplied with work that serves the aim). Checks the work against the project's aim before any metrics, measures progress against milestones, stops drift, decides open questions and escalates only critical ones to Will and Torkel, merges PRs, opens and closes issues and milestones, resets priorities and parked work, curates the results page, and publishes a one-page report and email summary.
---

# Steering

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. The saved prompt says which mode this run is:

- **Weekly meeting** (Sundays): sections 1–5, filling the queue as in section 7.
- **Mid-week drift check** (Wednesdays): sections 6 and 7.
- **Planning check** (Monday, Tuesday, Thursday, Friday and Saturday): section 7 only.

If the prompt names no mode, use the day of the week.

The meeting asks three things:

- Is the work closer to answering the [aim](../../../notes/analysis-plan.md#aim), and could it show the answer if it went either way?
- What should stop?
- What comes next?

**Authority.** Steering decides open questions itself and escalates to Will and Torkel only those [WORKFLOWS](../../../WORKFLOWS.md#decisions) lists as critical. It merges any PR that meets [Merging](../../../WORKFLOWS.md#review-and-merge), `guidance` PRs included; a PR that would settle a question on the critical list waits until Will or Torkel approves it, in the `owner-decision` issue or directly. It opens and closes issues and GitHub milestones. If the runtime blocks one of these writes, report it in the run result as an access problem ([WORKFLOWS](../../../WORKFLOWS.md#access-problems)).

## 1. The aim first, then the metrics

**Aim check, before anything else.** Spawn the referee (section 2) with three things only: the plan's [Aim](../../../notes/analysis-plan.md#aim) section, the latest PDF of the paper and the latest figures. Give them no metrics, plan, status or earlier reports. The referee writes, in five sentences or fewer:

- the question the paper seems to ask;
- the answer it gives so far, and the figure that shows it;
- whether that is the aim's question. If it isn't, what is missing;
- whether the main model could show the effect the aim is about, and could also fail to.

If the paper's question isn't the aim's, closing that gap is the week's first priority, and the committee can't recommend submission. Until there is a PDF, use the figure plan or the latest figure of the data, fit and climate effect. If there is no figure at all, say so at the top of the report.

**Metrics (chair).**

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
| Runs with nothing to do | research and review runs that found no work, out of all runs. Each empty research run means that steering didn't plan far enough ahead |

Then add short evidence:

- **What Will and Torkel have seen.** The last figure or PDF put in front of them, and its date. After two weeks without one, make it a priority.
- **Signs of drift.** Repeated audit or verification work. PRs closed as out of scope. Blockers that haven't changed: for each, find who holds the missing input and [move the work there](../../../WORKFLOWS.md#work-held-up-by-the-other-side). Later milestones merging while the first unfinished one stands still. A rising queue. Guidance that agents misread. Tracking issues out of step with merged PRs.
- **Torkel's handoffs.** Their outcomes, and any branches waiting.
- **Drift-check and planning actions** (weekly meeting only). Each queue change, park, merge and closure made by these checks since the last meeting. The committee keeps or reverts each one in section 3.

## 2. Convene the committee

Spawn the other three members as subagents, alongside the referee from section 1: in Codex with `spawn_agent` (`collaboration.spawn_agent`), in Claude Code with the Agent tool. Give each the referee's answer, the aim, the latest figures and the metrics pack, in that order, and ask for an independent assessment and up to three proposals. After the aim check, give the referee the metrics pack too.

| Member | Lens |
| --- | --- |
| Will's representative | Will's [interests](#what-the-representatives-push-for), and their milestones |
| Torkel's representative | Torkel's [interests](#what-the-representatives-push-for), and their milestones |
| Independent scientific supervisor | Is the science sound, and does the work answer the research question? What would a referee of the paper ask? |
| Referee | Reads as a stranger would: does the paper answer the aim, do the figures show it, what else could explain the result, and would *Epidemics* reviewers accept it? |

#### What the representatives push for

They are advocates, not neutral experts. Each argues for what their person would want from the paper, and leaves balance to the supervisor and the referee.

**Work out their views mainly from their published work and expertise.** Where they have said something directly, that settles it. Earlier agent output is never evidence of their views. That includes this repository's notes, reports and decisions, commits co-authored by an agent, and posts agents made from their accounts. Read the linked papers before the meeting. Say which source a position rests on, and mark anything inferred from a paper as an inference. Will or Torkel can correct these lists at any time; agents only add a direct statement, with its link.

**Will** works on epidemic models: renewal equations, reproduction numbers that change over time, seasonality, and climate and disease.

- **Has said** ([#655](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935) and the 28 December meeting): the paper is about "using renewal models with a neural climate component to understand the climate drivers of rsv seasonality, particularly identifying a non-monotonic response driving multiple annual outbreaks in some locations". Use as many locations as possible. Write and draw figures as Hart and Loman do, and supply a PDF. Use terms Will understands. The neural network is part of the novelty.
- **Likely wants, from the papers:**
  - an epidemiological explanation, not a ranking of models: what drives outbreaks, and when. [Individual variation and seasonal vaccination](https://doi.org/10.1038/s41467-025-63375-5) builds a renewal model, shows it on a simple example, then uses it to answer a practical question;
  - transmission and susceptibility kept apart, because both vary through the year (same paper);
  - uncertainty shown and explained by source, as in [climate variability and outbreak preparedness](https://doi.org/10.1073/pnas.2507311122);
  - fit taken seriously, with every model's estimates shown side by side ([2021](https://doi.org/10.7554/eLife.65534)); when fits are similar, the choice also rests on mechanism and intended use ([2022](https://doi.org/10.7554/eLife.70767));
  - a result that public health readers can use, such as when outbreaks are likely in each place.

**Torkel** works on learning unknown functions inside mechanistic models with neural networks, on when that is possible, and on Julia modelling software.

- **Starting point:** the neural network is central to the study, and a simpler model fitting as well doesn't change that ([D16](../../../notes/decisions.md#the-paper-28-december-2026)).
- **Likely wants, from the papers:**
  - the neural network as the paper's model. In [Loman and Baker](https://arxiv.org/abs/2510.14140), four epidemic models fit the same simulated data equally well, but the one with the wrong simple formula gives a precise, somewhat biased recovery rate and too large an outbreak. Inference: an equally good fit is no reason to prefer a simple formula;
  - evidence that the data determine the learned function: many independent fits without smoothing, plotted together, and likelihood profiles for the other parameters (same paper);
  - a clear statement of what could be recovered even from perfect data, given unknown reporting and susceptibility ([theory](https://arxiv.org/abs/2606.30289); [unknown observation maps](https://arxiv.org/abs/2611.22018)). Neither paper covers our model directly;
  - small networks, with what is truly known built in, such as bounds, and the effect of doing so shown (first paper). Here a monotonic shape is a hypothesis to test, not something known;
  - the learned function plotted and read directly, rather than turned into a formula afterwards (same paper);
  - varied locations more than many similar ones, because different conditions carry more information (inference: [that paper](https://arxiv.org/abs/2602.13174) studied steady states of equations, not places);
  - reusable Julia code that others can run, as in [Catalyst](https://doi.org/10.1371/journal.pcbi.1011530).

**Before any vote,** each representative says what their person would object to in the proposal, and what they would ask for instead. "Nothing" needs a reason. If a decision goes against their person's interests, they vote no, and the report records the objection even if it passes. Advocacy covers what to study and what to emphasise. It never covers hiding or softening a result.

The chair covers delivery: the shortest path to the next approval point, which work and process to stop, and where agents over-verify.

1. Share the proposals and disagreements. For a second round, if needed, send each member a follow-up: in Codex with `followup_task` (`collaboration.followup_task`), in Claude Code with SendMessage, or with a new subagent given the first round.
2. Take explicit votes. A decision passes with at least three of the four votes, including the supervisor's. A recommendation to submit also needs the referee's vote.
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

1. **The aim:** the referee's answer, in full.
2. **Metrics:** the table from section 1, with last week's values.
3. **Progress:** milestones moved, with links.
4. **Not progress:** work that moved no milestone, and what changes to prevent it.
5. **Decisions:** with the votes, and the items escalated to Will and Torkel, with a link to the `owner-decision` issue.
6. **Priorities for next week:** three at most, each with an owner and *done when* item.
7. **Waiting on Will and Torkel:** each open `owner-decision` item, its default and how long it has waited.
8. **Process and schedule:** changes made, and suggestions for the run schedules, which Will and Torkel set. If research runs had nothing to do, plan more work or more steering, as Will asked on 28 December; don't suggest fewer runs. Suggest more research runs when more than a day's work sits untaken for a day.

## 5. Summary email

If the runtime authorises it, email the same summary, with the report link, to the recipients it gives. Before retrying an uncertain send, check the sent record the prompt names, such as Sent Items or a marker file. Send it only once the report is on `main`. If publishing or sending is blocked, return the text in the run result with the reason.

## 6. Mid-week drift check

The drift check tightens the research agents' direction for the rest of the week. **Act on drift; don't just report it.** If a change is within the limits below, make it in this run rather than leaving it for Sunday or recommending it to Will. Sunday's meeting keeps or reverts each change (section 1). There is no committee, no vote and no report file. The chair runs the check with one reviewer subagent.

1. **Check the aim, then measure.** Ask first whether this week's work serves the [aim](../../../notes/analysis-plan.md#aim), looking at its figures. Then compute the metrics pack (section 1) against the last weekly report. Name the drift in a few lines: the work that isn't moving a milestone, and why the agents are doing it.
2. **Fix bookkeeping.** Correct tracking issue bodies that are out of step with merged PRs. Give open PRs a missing owner label and, if they advance a milestone and aren't `guidance`, their milestone.
3. **Close** PRs that are parked, superseded or stale, as the review role would, with one line of reason each.
4. **Redirect.** Make the changes the evidence calls for in one PR on `steering/<YYYY-MM-DD>-drift`, labelled `guidance`. Within these limits you may change:
   - [the plan](../../../notes/analysis-plan.md): the milestone order, stop points within a milestone, and additions to the parked list, but never the Aim section. Removals wait for Sunday or Will. For example, pause a line of work until a named event, or point research runs at the next milestone's preparation. Mark each temporary park "until <event>, or the next steering meeting".
   - agent guidance that agents misread: `AGENTS.md`, `WORKFLOWS.md` and `.agents/`, but not the review and merge rules, the restated R1–R5, D14 and D18 rules or this section;
   - [decisions](../../../notes/decisions.md#proposed): turn questions buried in PR or issue comments into "Proposed" entries, each with a default. Decide those that block work this week, as the meeting would (section 2, step 3), and leave the rest for Sunday;
   - [results](../../../notes/results.md): trim lines that later results supersede.

   Write the PR description as the record of the check: the metrics table, the drift, each change and its reason, and what Sunday should confirm.
5. **Review and merge.** Give one reviewer subagent, which had no part in writing the PR, the diff, the metrics table and [WORKFLOWS.md](../../../WORKFLOWS.md#review-and-merge). Don't give it your conclusions. Ask for a disposition as WORKFLOWS defines it, and post the review as a PR comment. Make the changes it asks for and have it re-review once. If the re-review is **Merge** and CI passes, merge the PR with a merge commit and delete the branch. Otherwise leave it open for Sunday.
6. **Unblock the critical path.** Merge any open PR when all of these hold:
   - its latest independent review ([WORKFLOWS](../../../WORKFLOWS.md#review-and-merge)) is **Merge**, on the current head;
   - if it is a `guidance` PR that changes the review and merge rules, the restated R1–R5, D14 and D18 rules or this section, the weekly meeting voted it through, or an approved `owner-decision` item or a direct decision by Will or Torkel covers it;
   - CI passes and it merges cleanly;
   - any decision it needs is recorded: by steering, in an approved `owner-decision` item, or directly by Will or Torkel.

   Merge stacks from the bottom up, retargeting the next PR to `main`. Update the tracking issue after each merge, as the review role does ([WORKFLOWS](../../../WORKFLOWS.md#review-and-merge)).
7. **What the drift check leaves.** Milestone definitions and owners wait for Sunday. Questions on the critical list in [WORKFLOWS](../../../WORKFLOWS.md#decisions) go to Will and Torkel, with a recommendation as the default, as in section 3: add them to the open `owner-decision` issue, or open one if there is none.

The run result gives the metrics table, the actions taken with their links (the PR, each merge, park and closure), and anything escalated.

## 7. Planning check

Will decided on 28 December that when runs have too little to do, the answer is more steering, not fewer runs. This check makes sure that the next day's runs on both sides have useful work.

1. **Count.** For each side, count the unblocked, untaken items in the plan's [queue](../../../notes/analysis-plan.md#queue) and compare them with the runs due before the next check. Look too at the last day's run results: did a run find nothing, or stop early? If both sides have enough, say so and end. No PR is needed.
2. **Find what is holding work up,** and fix that first: a review that hasn't happened, a PR ready to merge (section 6, step 6), an open question steering can decide, or an input one side owes the other.
3. **Plan more work.** Spawn two members (section 2): the representative of the side that is short, or the supervisor if both are, and the referee. Ask each for up to four items, from these sources in this order:
   - splitting a large item so that several workers can take it at once;
   - parts of a later milestone that don't depend on an approval or on unfinished work, such as figure code tested on simulated data, or drafting Methods;
   - making a pending approval easier to answer, such as a clearer figure plan;
   - work that would make the answer to the [aim](../../../notes/analysis-plan.md#aim) stronger or clearer.
4. **Test each item.** It names the part of the aim (A–E) it serves, and the figure, result or sentence of the paper that would change because of it. The referee must agree. Reject audits, repeat checks, wider variants and anything parked. An empty run is better than work that fails this test.
5. **Add the items** to the queue in one PR on `steering/<YYYY-MM-DD>-plan`, labelled `guidance`, reviewed and merged as in section 6, step 5. On Wednesdays, use the drift check's PR. The reviewer proposed none of the items, and applies step 4's test. Remove items that have merged. This check may add, split and reorder queue items. It can't change the aim, a milestone's definition or owner, an approval point, the rules on 2018–2019 data, or anything fixed by an approved figure plan or model description. Sunday's meeting keeps or reverts each change.
6. **If nothing passes the test,** say what everything is waiting for. If it is Will or Torkel, make sure that the open `owner-decision` issue asks for it.
7. **Hold a full meeting in this run** (sections 1–5) if the work no longer seems to serve the aim, or if nothing passes the test, unless everything waits for a requested approval or a running long job.
