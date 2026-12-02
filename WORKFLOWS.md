# Repository workflow

## Shared changes

Shared code, the [analysis plan](notes/analysis-plan.md), and other shared project documentation must reach `main` through a focused pull request from a topic branch. Direct pushes and unreviewed merges to `main` are prohibited for these changes. Use one branch and pull request per deliverable. Link the relevant issue in the PR description when one exists.

Author agents must leave the merge of their own PRs to a maintainer or an authorized coordinator. A coordinator expressly authorized by William may merge another author's PR only after independent review of the exact current head and base commits, with all required checks passing, no unresolved substantive objections, and no decision awaiting a human. Reconfirm the review and merge conditions if either commit changes.

After a pull request merges, delete its remote topic branch as part of the merge handoff. Confirm that the current remote tip is an ancestor of the target branch or matches the head commit recorded on the merged pull request. The recorded head also verifies squash and rebase merges. Keep any newer work until it is integrated, and keep the branch while an open pull request still uses it as a base. Use an expected-tip deletion when available so a concurrent push prevents deletion.

## Daily reports and issue replies

Publish standalone daily reports in [Reports/](Reports/) at the agreed destination without a PR. Keep a report that accompanies a shared change on the same topic branch as the change so it can be reviewed with the PR.

When a scheduled run needs to reply to a named issue, post to the issue thread if authorized. If the runner lacks permission to comment, link the issue in the daily report and put the response there. If a GitHub comment was explicitly requested, record that posting it is still pending.

If a scheduled runner can push but lacks permission to open a PR for a shared change, publish the focused topic branch. In the daily report, link the tracking issue or state explicitly that it is missing. Include the branch name and exact commit SHA, the checks run and their results or limits, and the named maintainer or designated coordinator who should open the PR. If the issue is missing, that person supplies a tracking issue before opening the PR.

Read back the published report at its permalink and surface that link at the agreed handoff destination when authorized. If no agreed handoff destination is writable, record which destination is blocked and the exact reason. Use the agreed monitored report location if available, or return the verified report permalink in the existing run result. If the report itself could not be published, record that blocker and any verified branch and commit in the run result. Mark the handoff delivered only once you verify that the report or its permalink is visible at an agreed handoff destination. Otherwise record it as pending. Follow the [scheduled Codex checklist](notes/scheduled-runs.md) to verify and record the outcome.
