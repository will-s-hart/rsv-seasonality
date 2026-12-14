# Repository workflow

How work reaches `main`, gets reviewed and is handed between people and agents. The [agent instructions](AGENTS.md) say what to work on.

## Branches and pull requests

- Everything shared reaches `main` through a pull request from a topic branch. Use these branch names:

  | Author | Branch |
  | --- | --- |
  | Will's agents | `will/<topic>` |
  | Torkel's agents | `torkel/<YYYY-MM-DD>-<topic>` |
  | Steering | `steering/<YYYY-MM-DD>` |
  | Interactive sessions | `claude/<topic>` or `codex/<topic>` |

  The one direct commit to `main` is the weekly steering report.
- **One deliverable per PR.** A run can deliver several PRs. Extend your own open PR rather than opening a near-duplicate.
- **Stacked PRs.** Work that builds on an unmerged PR goes on a branch from that PR's branch, and its PR uses that branch as its base. Say so in the description. Reviewers review and merge stacks from the bottom up.
- **The PR description is the report.** It covers:
  - the milestone and *done when* it advances;
  - the result, as numbers or a table, labelled synthetic or empirical;
  - the command that reproduces it;
  - the checks you ran, and their limits;
  - what comes next.

  Add a `Reports/` file only for a result worth keeping beyond the PR, such as the M2 results table.
- **The plan.** Change only your milestone's status line in [the plan](notes/analysis-plan.md). If the plan conflicts, take `main`'s version and reapply your status line.
- **Drafts are not ready for review.** Mark a PR ready when it is done.

## Review and merge

- **Every PR needs one independent review before it merges.** Independent means a reviewer other than the author: the review role, a person, or a steering member other than the one who wrote it.
- **What the review checks.** The reviewer runs the tests and whatever command validates the claim. The review asks five questions:
  - Is it correct?
  - Does it move a milestone, and avoid the parked list?
  - Is it in proportion, with no unneeded verification machinery or plan narrative?
  - Is it consistent with [decisions](notes/decisions.md)?
  - Does it keep 2018–2019 outcomes out before the freeze?
- **Dispositions.** Post one comment per review, opening with one of these:
  - **Merge**
  - **Changes needed**: list the concrete changes.
  - **Close**: out of scope or superseded.
  - **Waiting on decision**: name the decision and its owner.

  On a re-review, check the new commits and how they integrate. Don't repeat the whole review.
- **Merging.** The review role merges approved PRs when it is authorised to, provided all of these hold:
  - CI passes on the reviewed head;
  - the PR merges cleanly;
  - no human decision is outstanding.

  Merge with a merge commit, then delete the branch if its tip is the merged head. People can merge anything.
- **Which changes need Will or the steering meeting to merge.** The reviewer can review these, but doesn't merge them:
  - changes to the aim or scope;
  - changes to the held-out protocol;
  - changes to the "Settled" or "Reset" sections of [decisions](notes/decisions.md);
  - changes to agent guidance (`AGENTS.md`, `WORKFLOWS.md`, `.agents/skills/`, `notes/scheduled-runs.md`).

## Torkel's handoff

Torkel's agents can push branches but cannot write to issues or PRs. A pushed branch with a report is the complete handoff.

1. Torkel's agent pushes `torkel/<YYYY-MM-DD>-<topic>`, branched from current `main`. The branch carries `Reports/YYYY-MM-DD_torkel_<topic>.md`. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. Then it gives:
   - the milestone;
   - what changed;
   - the result;
   - the command that reproduces it;
   - the checks run;
   - questions for Will, or data needs.
2. The review role then acts on the status:
   - **Ready for review:** open a PR from the branch, link the report, and review it. A PR on a parked topic is opened and then closed with the reason, so Torkel's agents can read the outcome.
   - **Decision requested:** relay the question once, in plain text, to the relevant issue or PR.
   - **Work in progress:** skip it.
3. Feedback comes back as PR comments and issue replies. Torkel's agents read them and push fixes to the same branch, which updates the PR.

## Issues

- Issues track milestones and decisions that need people. They don't track individual audits.
- Each issue body holds a short current summary: status, next action and owner.
- Comment only to ask a question that needs a person, record a decision or report a milestone result. No status-echo comments and no updates every run.
- Close an issue when its milestone is done or parked. Give a one-line reason and a link.
- Agents write names in plain text, without @-mentions or reviewer requests.

## Decisions

Settled choices, reset rules and pre-freeze defaults are in [decisions](notes/decisions.md). Will owns aims, scope and the held-out protocol. Torkel owns methods in his remit, and Will and Torkel own the freeze together. Agents propose by PR and carry on with the default ([R4](notes/decisions.md#reset-14-december-2026)).

## Reports

[Reports/](Reports/) holds three kinds of dated record: weekly steering reports, Torkel's handoffs and results worth keeping. Their conventions are in the [reports README](Reports/README.md). Keep a report short and lead with the result. Include a commit and input digest only where someone needs them to reproduce the result.

## Access problems

If a run can't reach something it needs (data, compute, credentials, network, or a GitHub permission), state the need in general terms. Give the resource, the operation, why it matters and the milestone it blocks. Put it in the PR, the handoff report or the run result, and ask for any run or person with that access to do it. Don't describe particular machines or runner environments in the repository.
