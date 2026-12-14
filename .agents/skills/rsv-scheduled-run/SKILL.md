---
name: rsv-scheduled-run
description: Prepare, verify and clean up a scheduled RSV seasonality run. Use with the repository skill for the assigned role.
---

# Scheduled run

## Start from live GitHub

1. Resolve and record live `main`. Read the role and shared skill at that commit. If the mount lags, use an isolated checkout or pinned GitHub reads. Record access limits and continue feasible work. The runtime supplies identity and authority. Verify writes through the authorized deliverable and readback.
2. Read [AGENTS](../../../AGENTS.md), [README](../../../README.md), [WORKFLOWS](../../../WORKFLOWS.md) and the analysis plan’s [aim](../../../notes/analysis-plan.md#scientific-aim-and-initial-country-pair), [current milestones](../../../notes/analysis-plan.md#current-milestones) and [stage criteria](../../../notes/analysis-plan.md#stages-deliverables-and-ownership). Read deeper sections for the chosen task. Check the latest steering priorities and relevant role handoff for changes since the plan update.
3. Start with live queue metadata, the selected issue body, current decision and newer replies. Follow relevant links to the PR, branch report, methods or evidence. Expand history to resolve gaps, objections or conflicts. Confirm ownership. Act on routine work within remit. Escalate only decisions that need another owner or exceed authority.

## Scratch and retained artifacts

- Check bytes and inodes on the checkout, the authorized artifact store, and `${TMPDIR:-/tmp}` before cloning or running large jobs. The paths may share one overlay. Budget for concurrent workers, decompression, verification, and the sandbox launcher's temporary files. Use another verified writable volume or a smaller check when needed.
- Put checkouts, temporary files, test and replay outputs, and writable depots in one run-owned scratch root. Coordinate its use with workers. The [scratch setup](../../../notes/scheduled-runs.md#scratch-space-and-julia) shows how to locate an installed Julia and use a writable depot.
- Read the private artifact index supplied by the runner before rebuilding or downloading. Retain one verified copy for a named downstream use, pending handoff, or substantial reconstruction cost or evidence value. Use authorized persistent storage and compress when helpful. Index the stable location, purpose and next use, owner, source commit or input version, size, SHA-256, verification or recovery steps, and a retention review point. Verify retrieval and the hash before retiring originals. If storage is unavailable, preserve and signpost unique pending work and identify the blocker.
- Wait for or stop this run’s workers, check for unpublished edits and pending handoffs, then remove the run’s one-time outputs, logs, caches, and checkouts after verification. Scope exit traps and cleanup to the invocation or worker that owns the scratch, including on failures and early exits. Preserve other runs’ files and shared inputs.

## Verify delivery

- Validate the claim at risk. Preserve mandatory setup, CI, integration, numerical, independent reproduction and scientific gates. For prose, check the changed facts, links and instructions. For changed behavior, test the affected path and relevant failures. Widen testing for shared effects, discrepancies or uncertain coverage.
- Reuse applicable pinned evidence and say what ran here. Repeat an optional audit or replay only for a changed input, method or dependency, a concrete gap or discrepancy, or a decision that the result can change. An unchanged absence of producer records waits for a new lead. Distinguish snapshot limits from live evidence and synthetic checks from empirical findings.
- Follow [the publication and fallback workflow](../../../WORKFLOWS.md#daily-reports-and-issue-replies). Read back exact PR heads, bases and changed files, or published branches and report permalinks. For a requested comment, verify its text and permalink in the thread. Check the destination before retrying an uncertain write.
- Record the starting commit or snapshot, verified links and refs, checks and limits, and the next action and owner. Mark unverified delivery as pending with the exact reason and any partial result. Include any missing tracking issue and who will supply it. For runner or configuration problems, record impact, remediation tried, what was verified, and any approval or change still needed.
- Report what was retained, what was removed, pending cleanup, and available bytes and inodes. Keep private paths, credentials, restricted inputs and private transcripts out of public reports and comments. Reference the private index in private handoffs.
