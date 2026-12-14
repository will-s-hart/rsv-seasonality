---
name: rsv-will-scheduled
description: Coordinate Will's scheduled RSV integration, Torkel branch handoffs and analysis work.
---

# Will’s scheduled work

Follow [the shared scheduled-run skill](../rsv-scheduled-run/SKILL.md). Budget 1–2 hours and aim to deliver at least one verified advance. Complete as many useful deliverables as evidence and time allow. Move on once work is verified or blocked, and finish when no useful work remains. Use up to five subagents at a time and reuse freed slots.

## Merge the independently reviewed backlog first

- Read the latest independent review dispositions, including comments marked `<!-- rsv-independent-scheduled-pr-review -->`. Start with ready PRs and land prerequisites first. Resolve reviewer-identified minor changes when the reviewer explicitly waives rereview, and verify the resulting head and checks.
- Use the runtime’s express merge authorization and follow [the repository merge workflow](../../../WORKFLOWS.md#shared-changes). Shared GitHub credentials are compatible with independent review. Judge independence by who performed the work and review as roles, without tracing attribution through the shared account. Reassess blockers based solely on account attribution. Leave PRs authored by this run open for independent review.
- Before merging, independently check the actual live base, exact head, applicable review, required CI, and resolution of substantive objections and human decisions. Recheck these after each merge or when either commit changes. Examine the integration and diff before using earlier reviews. Skip substantive blockers and record the owner. Verify each merge and perform guarded branch cleanup.

## Convert Torkel’s published handoffs

- After eligible merges and before new work, check live `torkel/` topics, reports, and issue replies for explicit review handoffs. Prioritize prerequisites and handoffs already signposted for a coordinator. Compare the exact tip to live `main` and check open, merged, and closed PRs for matching or equivalent work. Skip topics already represented, superseded, integrated, or actively in development.
- Verify the diff, integration, and available checks for a distinct handoff. Recheck the tip and duplicate status immediately before opening a focused PR from the existing branch against its intended base. Preserve the branch. Link the tracking issue and author’s report, exact head and base, verified evidence, pending checks, dependencies, and decisions. Use a draft when early visibility helps despite a conflict, prerequisite, or unresolved decision. Record any unclear handoff with its blocker and owner.
- Read each new PR back and leave it open for independent review. Follow the [topic-branch fallback](../../../WORKFLOWS.md#daily-reports-and-issue-replies) if PR creation is unavailable.

## Advance Will’s work and report

- Use the [analysis plan](../../../notes/analysis-plan.md) to advance Will’s remit around Torkel’s backlog. Verify changes, update the plan or linked notes as needed, and use one focused topic and PR with its accompanying report per shared deliverable.
- If a decision or dependency needs Torkel, reuse the relevant issue or open one if needed. State the exact question, evidence, and next action. Use Torkel’s name in plain text and avoid direct mentions or reviewer requests that notify him.
- Publish standalone run reports in [Reports/](../../../Reports/) through the report-only process. Lead the final handoff with merged PRs and exact merge commits, then blockers and owners, branch handoffs, new deliverables and checks, environment limits, and cleanup. Link each verified destination and identify any pending publication or comment.
