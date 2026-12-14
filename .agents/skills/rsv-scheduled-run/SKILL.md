---
name: rsv-scheduled-run
description: Prepare, verify and clean up a scheduled RSV seasonality run. Use with the repository skill for the assigned role.
---

# Scheduled run

## Start from live GitHub

- Read [AGENTS.md](../../../AGENTS.md), [README.md](../../../README.md), [WORKFLOWS.md](../../../WORKFLOWS.md), and the [analysis plan](../../../notes/analysis-plan.md). The runtime request supplies the role, identity, and write authorization. Check access to GitHub and the required inputs from the scheduled identity. A successful read establishes read access. Verify write access through the authorized deliverable and its readback.
- Resolve and record live `main` before reading current instructions or editing. Use an isolated checkout if the mounted copy is stale. If shell setup is blocked, use an available GitHub read path to load the files at the verified commit, advance work that remains feasible, and record the local limits.
- Read the relevant issues and replies, recent [reports](../../../Reports/), PRs and topic branches. Check prior blockers for changes and reuse evidence that already covers the task. Follow the role’s priorities and confirm ownership before duplicating active work.

## Scratch and retained artifacts

- Check bytes and inodes on the checkout, the authorized artifact store, and `${TMPDIR:-/tmp}` before cloning or running large jobs. The paths may share one overlay. Budget for concurrent workers, decompression, verification, and the sandbox launcher's temporary files. Use another verified writable volume or a smaller check when needed.
- Put checkouts, temporary files, test and replay outputs, and writable depots in one run-owned scratch root. Coordinate its use with workers. The [scratch setup](../../../notes/scheduled-runs.md#scratch-space-and-julia) shows how to locate an installed Julia and use a writable depot.
- Read the private artifact index supplied by the runner before rebuilding or downloading. Retain one verified copy for a named downstream use, pending handoff, or substantial reconstruction cost or evidence value. Use authorized persistent storage and compress when helpful. Index the stable location, purpose and next use, owner, source commit or input version, size, SHA-256, verification or recovery steps, and a retention review point. Verify retrieval and the hash before retiring originals. If storage is unavailable, preserve and signpost unique pending work and identify the blocker.
- Wait for or stop this run’s workers, check for unpublished edits and pending handoffs, then remove the run’s one-time outputs, logs, caches, and checkouts after verification. Scope exit traps and cleanup to the invocation or worker that owns the scratch, including on failures and early exits. Preserve other runs’ files and shared inputs.

## Verify delivery

- Validate the result in the run environment. Distinguish the supplied snapshot, checks on directly accessible inputs, and current GitHub evidence. Treat a missing snapshot entry as a limit on what the snapshot establishes. Say which metadata or hashes matched, which checks ran, and which limits remain. Distinguish synthetic checks from empirical findings.
- Follow [the publication and fallback workflow](../../../WORKFLOWS.md#daily-reports-and-issue-replies). Read back exact PR heads, bases and changed files, or published branches and report permalinks. For a requested comment, verify its text and permalink in the thread. Check the destination before retrying an uncertain write.
- Record the starting commit or snapshot, verified links and refs, checks and limits, and the next action and owner. Mark unverified delivery as pending with the exact reason and any partial result. Include any missing tracking issue and who will supply it. For runner or configuration problems, record impact, remediation tried, what was verified, and any approval or change still needed.
- Report what was retained, what was removed, pending cleanup, and available bytes and inodes. Keep private paths, credentials, restricted inputs and private transcripts out of public reports and comments. Reference the private index in private handoffs.
