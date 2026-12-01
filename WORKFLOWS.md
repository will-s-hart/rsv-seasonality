# Repository workflow

## Shared changes

Shared code, the [analysis plan](notes/analysis-plan.md), and other shared project documentation must reach `main` through a focused pull request from a topic branch. Direct pushes and unreviewed merges to `main` are prohibited for these changes. Use one branch and pull request per deliverable. Link the relevant issue in the PR description when one exists.

Author agents must leave the merge of their own PRs to a maintainer or an authorized coordinator. A coordinator expressly authorized by William may merge another author's PR only after independent review of the exact current head and base commits, with all required checks passing, no unresolved substantive objections, and no decision awaiting a human. Reconfirm the review and merge conditions if either commit changes.

## Daily reports and issue replies

Publish standalone daily reports in [Reports/](Reports/) at the agreed destination without a PR. Keep a report that accompanies a shared change on the same topic branch as the change so it can be reviewed with the PR.

When a scheduled run needs to reply to a named issue, post to the issue thread if authorized. If the runner lacks permission to comment, link the issue in the daily report and put the response there. If a GitHub comment was explicitly requested, record that posting it is still pending.

If a scheduled runner can push but lacks permission to open a PR for a shared change, publish the focused topic branch. In the daily report, include the issue link when one exists, the branch name and exact commit SHA, the checks run and their results or limits, and a handoff naming the maintainer or designated coordinator who should open the PR. The [scheduled Codex checklist](notes/scheduled-runs.md) covers access and delivery verification.
