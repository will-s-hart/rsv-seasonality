# Repository workflow

## Shared changes

Shared code, the [analysis plan](notes/analysis-plan.md), and other shared project documentation must reach `main` through a focused pull request from a topic branch. Direct pushes and unreviewed merges to `main` are prohibited for these changes. Use one branch and pull request per deliverable. Link the relevant issue in the PR description when one exists.

Author agents must leave the merge of their own PRs to a maintainer or an authorized coordinator. A coordinator expressly authorized by William may merge another author's PR only after independent review of the exact current head and base commits, with all required checks passing, no unresolved substantive objections, and no decision awaiting a human. Reconfirm the review and merge conditions if either commit changes.

After a pull request merges, delete its remote topic branch as part of the merge handoff. Confirm that the current remote tip is an ancestor of the target branch or matches the head commit recorded on the merged pull request. The recorded head also verifies squash and rebase merges. Keep any newer work until it is integrated, and keep the branch while an open pull request still uses it as a base. Use an expected-tip deletion when available so a concurrent push prevents deletion.

## Torkel’s handoff

Torkel’s agents have read-only access to issues and PRs. They publish work and a short report together on a `torkel/` topic. State **ready for review**, **decision requested** or **work in progress**, the branch and intended base ref and commit, the issue link or missing issue, the result or question, evidence and checks with limits, and the next owner. Verify the pushed tip and report at its commit permalink. That permalink supplies the exact head for work committed with its report. For an issue reply alone, name the issue and answer it in the report.

The published branch and verified report are sufficient. Will reads the report, checks live refs and previous work, opens a PR for distinct ready work and relays material answers or requests to the tracker. Will supplies missing tracking when needed. Will can return answers on the issue or PR. Torkel reads them and pushes any revisions to the same topic. Preserve work in progress. No issue or PR write from Torkel is needed.

## Issue decisions

Use the agreed acceptance criteria, latest decisions and evidence on `main`. When authorized, Will closes completed issues with a link to the accepted result, or explicitly superseded issues with a link to the replacement and any transferred obligations. Verify state and links. If closure authority is missing, give the steering chair or maintainer the evidence once. Keep an issue open while agreed deliverables or decisions remain unresolved. A distinct follow-up can proceed separately once the original scope is accepted. Age and comment count alone never justify closure.

Keep one short current summary of **decision or open criterion · evidence · next owner · trigger or review date**. Preserve the original request and others’ text. Update a role’s own summary in place when authorized. Otherwise comment only for a changed decision, actionable request, material result or disposition. Put detailed checks in the linked report or PR. Reuse existing tracking for related work and open a linked successor only for distinct agreed scope.

## Daily reports and issue replies

Publish standalone daily reports in [Reports/](Reports/) at the agreed destination without a PR. Keep a report that accompanies a shared change on the same topic branch as the change so it can be reviewed with the PR.

Use [Torkel’s handoff](#torkels-handoff) for Torkel’s agents. Other scheduled roles reply to named issues in the thread when authorized. If the runner lacks permission to comment, link the issue in the daily report and put the response there. If a GitHub comment was explicitly requested, record that posting it is still pending.

For other scheduled runners who can push but lack permission to open a PR for a shared change, publish the focused topic branch. In the daily report, link the tracking issue or state explicitly that it is missing. Include the branch name and exact commit SHA, the checks run and their results or limits, and the named maintainer or designated coordinator who should open the PR. If the issue is missing, that person supplies a tracking issue before opening the PR.

Read back the published report at its permalink and surface that link at the agreed handoff destination when authorized. If no agreed handoff destination is writable, record which destination is blocked and the exact reason. Use the agreed monitored report location if available, or return the verified report permalink in the existing run result. If the report itself could not be published, record that blocker and any verified branch and commit in the run result. Mark the handoff delivered only once you verify that the report or its permalink is visible at an agreed handoff destination. Otherwise record it as pending. Follow the [scheduled Codex checklist](notes/scheduled-runs.md) to verify and record the outcome.
