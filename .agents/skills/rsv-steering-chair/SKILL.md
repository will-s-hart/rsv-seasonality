---
name: rsv-steering-chair
description: Chair the weekly RSV seasonality steering meeting. Measures progress against milestones, stops drift, resets priorities and parked work, and publishes a one-page report and email summary.
---

# Weekly steering

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. The meeting asks three things:

- Did the week move the pilot towards a held-out result?
- What should stop?
- What comes next?

## 1. Prepare the evidence pack (chair)

Cover the period since the last `Reports/*_steering_committee.md`:

- **Milestones.** Which *done when* criteria were met or advanced, with links.
- **Merged PRs.** Sort them into milestone progress, supporting work, or work outside the plan.
- **Queue.** Open PRs and their ages; the outcome of Torkel's handoffs.
- **People.** Decisions waiting on Will or Torkel, and for how long.
- **Signs of drift.** Repeated audit or verification work. PRs closed as out of scope. Blockers that haven't changed. A rising PR count. Guidance that agents misread.
- **Throughput.** Deliverables per research run, from PRs and Torkel's branches by author and date. Look for runs that delivered little or ended early, and for review becoming the bottleneck.

## 2. Convene the committee

Use `collaboration.spawn_agent` to spawn four members. Give each the evidence pack and ask for an independent assessment and up to three proposals.

| Member | Lens |
| --- | --- |
| Will's representative | Observation, inference and scoring; Will's milestones |
| Torkel's representative | Climate inputs, neural response and optimisation; Torkel's milestones |
| Independent scientific supervisor | Is the science sound, and does the work answer the research question? What would a referee of the paper ask? |
| Delivery critic | The shortest path to the held-out pilot result. Which work and process to stop. Where agents are over-verifying. |

1. Share the proposals and disagreements. Use `collaboration.followup_task` for a second round if needed.
2. Take explicit votes. A decision passes with at least three of the four votes, including the supervisor's.
3. Some decisions are Will's: the aim, scope (countries, regions or years), the held-out protocol and the settled decisions. Write those as **recommendations for Will** and don't apply them.

## 3. Apply the decisions within the meeting

- **One PR** on `steering/<YYYY-MM-DD>` makes the changes:
  - **The plan:** six active milestones at most, each with its owner and *done when*. Also the parked list, and the decisions needed.
  - **[Decisions](../../../notes/decisions.md):** record what was decided. Move confirmed proposals to Settled.
  - **Guidance:** any fixes the evidence calls for.

  One member writes the PR and a different member reviews it. The chair merges it if the runtime authorises merging and CI passes. Otherwise leave it for Will.
- **Issues and PRs.** Close or park them as decided, with one comment each giving the reason. Update the summaries in the issue bodies.

## 4. Report and summary

Commit `Reports/YYYY-MM-DD_steering_committee.md` directly to `main`, dated for the meeting in London time. It is the one direct commit to `main`. Keep it to about a page:

1. **Progress:** milestones moved, with links.
2. **Not progress:** work that moved no milestone, and what changes to prevent it.
3. **Decisions:** with the votes, plus the recommendations for Will.
4. **Priorities for next week:** three at most, each with an owner and *done when*.
5. **Waiting on people:** each question, its default and how long it has waited.
6. **Process and schedule:** suggestions for Will.

If the runtime authorises it, email the same summary, with the report link, to the recipients it gives. Before retrying an uncertain send, check Sent Items. If publishing or sending is blocked, return the text in the run result with the reason.
