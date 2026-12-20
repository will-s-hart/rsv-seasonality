# Repository workflow

How work reaches `main`, gets reviewed, is tracked and is handed between people and agents. This file is the one full statement of each process rule; skills link here rather than repeat it. The [agent instructions](AGENTS.md) say what to work on.

## Branches and pull requests

- Everything shared reaches `main` through a pull request from a topic branch:

  | Author | Branch |
  | --- | --- |
  | Will's agents | `will/<topic>` |
  | Torkel's agents | `torkel/<YYYY-MM-DD>-<topic>` |
  | Steering | `steering/<YYYY-MM-DD>`, `steering/<YYYY-MM-DD>-report` or `steering/<YYYY-MM-DD>-drift` |
  | Interactive sessions | `claude/<topic>` or `codex/<topic>` |

  Nothing is pushed directly to `main`: a ruleset requires a PR whose CI checks pass. The weekly steering report reaches `main` in the steering PR.
- **One deliverable per PR.** A run can deliver several PRs. Extend your own open PR rather than opening a near-duplicate.
- **Stacked PRs.** Work that builds on an unmerged PR goes on a branch from that PR's branch, and its PR uses that branch as its base. Say so in the description.
- **Milestone and labels at creation.** Every PR that advances a milestone gets that milestone and its owner label, plus `result` if it delivers a fit, score or recovery number, and `held-out` if it touches M5 machinery or 2018–2019 data. For example: `gh pr create --milestone "M2 Comparator ladder" --label "owner: will" --label result`. Guidance and housekeeping PRs have no milestone; label guidance changes `guidance`.
- **The PR description is the report.** It covers:
  - the milestone and the *done when* item it advances;
  - the result, as numbers or a table, labelled synthetic or empirical;
  - the command that reproduces it;
  - the checks you ran, and their limits;
  - what comes next.

  Scheduled runs end the description with `Run: YYYY-MM-DD HH:MM` (the run's start, London time), so steering can count deliverables per run.
- **Results.** A result PR also adds its own lines to its milestone's section of [results](notes/results.md), citing the PR, and removes lines it supersedes. Add a `reports/` file only for a result worth keeping in full.
- **The plan is not a status board.** Research PRs don't edit [the plan](notes/analysis-plan.md). Status lives in the milestone's tracking issue, which the review role updates at merge.
- **Drafts are not ready for review.** Mark a PR ready when it is done.

## Review and merge

- **Every PR needs one independent review before it merges.** Independent means a reviewer other than the author: the review role, a person, a steering member other than the one who wrote it, or the drift check's reviewer subagent.
- **What the review checks.** The reviewer runs the `make` targets for what changed ([AGENTS.md](AGENTS.md#code-and-checks)) and whatever command validates the claim, then asks:
  - Is it correct?
  - Does it tick or advance a *done when* item, and avoid the parked list?
  - Is it in proportion, with no unneeded verification machinery?
  - Does it leave [the plan](notes/analysis-plan.md) alone, unless it is a steering or guidance PR?
  - Is it consistent with [decisions](notes/decisions.md)?
  - Does it keep 2018–2019 outcomes out before the freeze?
- **Dispositions.** Post one comment per review, opening with one of these, and set the matching label:

  | Disposition | Label |
  | --- | --- |
  | **Merge** | remove `changes-needed` |
  | **Changes needed**: list the concrete changes | add `changes-needed` |
  | **Close**: out of scope or superseded | none |
  | **Waiting on decision**: name the decision and its owner | add `needs-decision` and the owner label |

  On a re-review, check the new commits and how they integrate. Don't repeat the whole review.
- **`needs-decision`** means the PR can't merge until a person decides: either merging would itself make the decision (the freeze, the "Settled" or "Reset" sections, scope), or the work depends on the answer. A PR that only adds a "Proposed" entry with a default merges normally, without the label. The owner or steering removes the label once the decision is recorded.
- **Merging.** The review role merges approved PRs when it is authorised to, provided CI passes on the reviewed head, the PR merges cleanly and no human decision is outstanding. Merge with a merge commit, then delete the branch if its tip is the merged head. Merge stacks from the bottom up, retargeting the next PR to `main`. People can merge anything.
- **Status at merge.** After each merge, the review role edits the milestone's tracking issue body: tick the *done when* items the PR completes, rewrite the dated status line, and add the PR to the list. Merges happen one at a time, so these edits don't collide.
- **Changes only Will or steering merge** (label them `guidance`). Steering means the weekly meeting, or the mid-week drift check within the limits in [its skill](.agents/skills/rsv-steering-chair/SKILL.md#6-mid-week-drift-check). The review role reviews these but doesn't merge them:
  - the aim, scope or held-out protocol;
  - the "Settled" or "Reset" sections of [decisions](notes/decisions.md);
  - [the plan](notes/analysis-plan.md): definitions, order and the parked list;
  - agent guidance and its enforcement: `AGENTS.md`, `WORKFLOWS.md`, `CLAUDE.md`, `.agents/` and `.github/`. Any PR may add a test to a `Makefile` target; changing or removing a target's commands is a guidance change.

## Torkel's handoff

Torkel's agents can push branches but cannot write to issues or PRs. A pushed branch with a report is the complete handoff.

1. Torkel's agent pushes `torkel/<YYYY-MM-DD>-<topic>`, branched from current `main` or from the branch it stacks on. The branch carries `reports/YYYY-MM-DD_torkel_<topic>.md`. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. Then it gives the milestone and *done when* item, the base branch, what changed, the result, the command, the checks, and questions for Will or data needs.
2. The review role acts on the status:
   - **Ready for review:** open a PR from the branch, with the report's title, a link to the report, the milestone and the labels `torkel-handoff` and `owner: torkel`; then review it. A PR on a parked topic is opened and then closed with the reason, so Torkel's agents can read the outcome.
   - **Decision requested:** relay the question once, in plain text, to the tracking issue or PR, and label it `needs-decision`.
   - **Work in progress:** skip it.
3. Feedback comes back as PR comments. Torkel's agents read them and push fixes to the same branch, which updates the PR. The review role may itself push trivial [results](notes/results.md) conflict fixes and missing citation lines to the branch.

## Labels and milestones

Each GitHub milestone M1–M6 has one **tracking issue** (label `tracking`) whose body holds the definition link, a dated status line, the *done when* checklist and the PR list. The plan's issue map lists them.

| Label | Meaning | Who sets it |
| --- | --- | --- |
| `owner: will`, `owner: torkel` | Whose remit and decision | author, or review for handoffs |
| `result` | Delivers a fit, score or recovery number | author |
| `held-out` | Touches M5 machinery or 2018–2019 data; check R5 | author or review |
| `guidance` | Only Will or steering (the meeting or the drift check) merges | author or review |
| `needs-decision` | Can't merge or proceed until a named person decides; the owner or steering removes it | anyone |
| `needs-access` | Blocked on access; the body states the need in general terms | anyone |
| `changes-needed` | Review asked for changes | review |
| `torkel-handoff` | Opened by the review role from a `torkel/` branch | review |
| `tracking` | Milestone tracking issue | steering |
| `task` | Housekeeping for the owner's research runs, after milestone work | Will or steering on issues; author or review on their PRs |
| `parked` | Parked topic; no work without a steering decision | steering |

## Issues

- Issues are the milestone tracking issues, decisions that need people, parked topics and **task** issues. A task issue (labels `task` and an owner) is housekeeping that Will or steering asks a research run to do, such as speeding up CI. The owner's research runs take it after milestone work. Issues don't track audits or milestone work.
- Comment only to ask a question that needs a person, record a decision or report a milestone result. No status-echo comments; status goes in the tracking issue body.
- Close a tracking issue when its milestone's *done when* is met and steering confirms. Close or park other issues with a one-line reason and a link.
- Agents write names in plain text, without @-mentions or reviewer requests.

## Decisions

Settled choices, reset rules and pre-freeze defaults are in [decisions](notes/decisions.md). Will owns aims, scope and the held-out protocol. Torkel owns methods in his remit, and Will and Torkel own the freeze together. Agents propose under "Proposed" with a default and carry on with the default ([R4](notes/decisions.md#reset-14-december-2026)); the PR merges normally. Use `needs-decision` only as [review](#review-and-merge) defines it.

## Reports

[reports/](reports/) holds weekly steering reports, Torkel's handoffs and results worth keeping in full ([conventions](reports/README.md)). Lead with the result and keep it short.

## Access problems

If a run can't reach something it needs (data, compute, credentials, network or a GitHub permission):

- state the need in general terms: the resource, the operation, why it matters and the milestone it blocks;
- put it in the PR (label `needs-access`), the handoff report or the run result, and ask any run or person with that access to do it;
- carry on with work that doesn't need the access.

Don't name or describe particular machines, runners or environments in the repository.
