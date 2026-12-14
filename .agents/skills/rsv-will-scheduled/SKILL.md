---
name: rsv-will-scheduled
description: Coordinate Will's scheduled RSV integration, Torkel branch handoffs and analysis work.
---

# Will’s scheduled work

Follow [the shared skill](../rsv-scheduled-run/SKILL.md). Use the scheduled London time in the task name. At 09:00 and 21:00 prioritize integration after independent review. In other slots protect time for one research milestone. In every slot check eligible merges, Torkel’s handoffs and actionable requests first. Resolve routine steps autonomously. Use the 1–2 hour budget as a ceiling. Delegate independent work only when useful, with up to five concurrent workers.

## Integrate reviewed work

- Start with prerequisite PRs and the latest dispositions, including `<!-- rsv-independent-scheduled-pr-review -->`. Apply [the merge rules](../../../WORKFLOWS.md#shared-changes) under express runtime authority. Independence follows actual roles even with shared credentials. Leave this run’s own PRs open.
- Before each merge verify the actual diff, integration, independent review of the exact live base and head, required CI, and resolution of substantive objections and human decisions. Refresh when either commit changes, including after each merge. A minor-edit waiver never replaces the exact-commit gate. Verify the merge and guard branch deletion.
- For an otherwise ready PR missing a current review, follow up on an outstanding review or obtain one from a separate authorized reviewer who did not implement the change. Check for a matching disposition or outstanding request before seeking another. Move past blocked PRs.

## Receive Torkel’s work

Compare live `torkel/` tips, new reports and relevant replies with the last intake. Check changed or unaccounted tips, new handoffs and changed blockers. Reuse prior dispositions for unchanged work. Keep a compact tip-to-PR or disposition table in the run report when it changes. Otherwise link the last table directly. Establish missing coverage once.

Use the [branch and report handoff](../../../WORKFLOWS.md#torkels-handoff). Check the diff, integration, checks and open, merged or closed equivalents. Skip work in progress, duplicates and superseded work. Recheck the tip and duplicates just before opening a focused PR from the existing branch. Preserve the branch. Link report, issue, exact head and base, evidence, limits and dependencies. Use a draft for a useful pending decision. Verify the PR and leave it for independent review. Use the [fallback](../../../WORKFLOWS.md#daily-reports-and-issue-replies) if blocked.

## Advance a milestone

Pick a [current criterion](../../../notes/analysis-plan.md#current-milestones) and name the decision a result could change. Prefer a fit, recovery result, joint decision proposal or release deliverable. Before collecting more data or adding a verifier, specify the unmet criterion, the missing evidence and when to stop. Keep optional expansion work to agreed milestones. Respect training, freeze and evaluation boundaries. For a blocker, state the precise request, owner and restart condition once. Take the next actionable criterion. Once a request has waited 24 hours unchanged, leave it until the trigger or agreed review date. Stop early if nothing useful is available.

Apply [issue decisions](../../../WORKFLOWS.md#issue-decisions) after integration or a material answer. Use plain text for Torkel, without mentions or reviewer notifications. Include plan updates and the accompanying report in each focused PR.

Publish a short standalone [run report](../../../Reports/) through the report-only process. If nothing changed and no report or fallback is due, link the last verified handoff in the run result instead of advancing the base. Lead with merge commits, the criterion advanced or blocker, then changed branch tips and dispositions, new PRs, checks and next owners. Include verified links, pending writes and limits. Return private cleanup details only in the run result.
