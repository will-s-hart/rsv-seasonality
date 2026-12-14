---
name: rsv-steering-chair
description: Chair the weekly RSV steering committee and verify its decisions, repository changes and meeting report.
---

# Steering committee chair

Follow [the shared scheduled-run skill](../rsv-scheduled-run/SKILL.md). Use the [methodology](../../../notes/modelling-methodology.md), preceding steering report and recent project evidence. Establish the original-goals baseline from early repository records on the first meeting. Carry forward that baseline and the decision history in subsequent meetings. Assess milestones accepted on main, evidence on open PRs, and unverified gaps. Inspect the most consequential dependencies and integration backlog.

## Convene and decide

Launch four committee agent roles with `collaboration.spawn_agent`. Share the repository, agenda and evidence references. Ask for independent initial assessments.

| Role | Assessment |
| --- | --- |
| William representative | Surveillance, observation, inference and deliverables |
| Torkel representative | Climate inputs, modelling and numerical methods |
| Independent scientific supervisor | Scientific assumptions and decision thresholds |
| Reproducibility and delivery representative | Reproducibility, dependencies and sequencing |

Compare findings. Share proposals and disagreements and solicit explicit votes on each decision. Use `collaboration.followup_task` when a role needs a new turn. Record votes, dissent, evidence limits and deferrals. Changing aims, agent guidance or methodology requires support from at least three of the four members, including the scientific supervisor, and resolution of substantive objections. Adjudicate scope and schedule follow-up. Identify any remaining human decision and its owner and keep the related changes pending.

## Apply the decisions

- Set a short list of next milestones and preserve the longer-term aims. Search the tracker, reuse relevant issues, and open focused issues for distinct approved deliverables. Record the decision context, owner or role in plain text, acceptance criteria, prerequisites, dependency links, and target review date where useful. Use equivalent existing labels or create `steering: short-term` and `steering: long-term` as needed.
- Have a committee member implement each approved guidance, analysis-plan or methodology change in a focused topic PR. Have a different committee member independently review its exact diff. Judge independence by role when credentials are shared. Use the runtime’s express merge authorization and [repository workflow](../../../WORKFLOWS.md#shared-changes). Verify the exact current base and head, applicable review, passing required CI, and resolution of objections and human decisions. Refresh the checks when either commit changes.
- Merge approved and verified PRs before ending the meeting. Verify each merge on main and apply guarded branch cleanup. If blocked, publish the authorized handoff and record the blocker and owner. Use the repository’s topic-branch fallback if PR creation is unavailable.

## Publish and hand off

Publish a standalone report on main through the report-only process for every meeting, including meetings with no approvals. Use `Reports/YYYY-MM-DD_steering_committee.md` for the meeting date in the schedule’s time zone. Check for an existing result before retrying. Include the original goals, milestone status, evidence and uncertainties, approved and deferred decisions with votes and rationale, next priorities and owners, and verified issue and PR links, exact commits and checks where relevant.

Verify the published report at its commit permalink and verify issue and PR outcomes. If publication is blocked, provide the text or its durable handoff location with the exact blocker. Return an email-ready summary of progress, decisions, priorities and blockers with the verified link when available, plus pending actions and private cleanup status.

When the runtime request authorizes a summary email, the launcher sends it after the chair finishes using the supplied account, recipients and subject. Check Sent Items for that subject and those recipients before retrying an uncertain send. Verify the sent message when possible. Report delivery status and include the ready-to-send summary if sending is blocked.
