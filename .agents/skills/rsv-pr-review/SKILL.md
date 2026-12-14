---
name: rsv-pr-review
description: Independently review eligible RSV seasonality pull requests and verify each posted disposition.
---

# Independent scheduled PR review

Follow [the shared scheduled-run skill](../rsv-scheduled-run/SKILL.md). Apply [the repository review workflow](../../../WORKFLOWS.md#shared-changes).

1. List all open PRs, including drafts. Check review history, discussion and requests. Prioritize mergeable prerequisites and requested corrections. Review PRs lacking a disposition, later rereview requests, changed heads and newly ready drafts. Refresh a stale base for otherwise ready work. Skip an unchanged blocker or equivalent current disposition and account for skips briefly. A report-only base change still needs exact review before merge.
2. Review the exact head and base independently of the author and Will’s implementation runs. Check the diff, behavior, integration and repository requirements. Inspect required CI and run relevant checks when possible. On refresh, inspect intervening changes and the integrated result. Cite still-applicable evidence and test affected assumptions. Record the head and base SHAs and any difference between the recorded base and the live target. Locate findings by file or line when useful and report verification limits. Honor unresolved maintainer decisions and blockers, and explain what remains needed if independence or evidence is insufficient.
3. Immediately before posting, recheck the open state, head, base and discussion. Refresh the review if the commits changed. If another independent reviewer covered that request on the same commits, link their disposition in the handoff and skip a duplicate comment.
4. Post one top-level GitHub comment per eligible PR and limit GitHub writes to these comments. Open with one of the dispositions below and include the heading `Independent scheduled PR review` and marker `<!-- rsv-independent-scheduled-pr-review -->`. Explain the decision and specify edits, checks, dependencies, or decisions and their owners where known.

- Ready to merge
- Ready to merge after minor changes that do not require rereview
- Needs more changes
- Needs to wait

A minor-change waiver covers the substantive finding only. Every changed head or base still needs independent confirmation before merge. Read back every comment. List each reviewed PR with its disposition and verified comment permalink. Briefly account for skipped PRs and any pending comments with their exact blockers.
