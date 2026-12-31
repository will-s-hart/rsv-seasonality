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
- **Claiming a queue item.** An item in the plan's [queue](notes/analysis-plan.md#queue) with an open PR, drafts included, or a pushed branch is taken. Will's runs open a draft PR when they start an item, with the item's name in the title (an empty first commit is enough). A draft with no push for six hours is free to take over: continue on its branch. A draft that lists a running [long job](.agents/skills/rsv-scheduled-run/SKILL.md#long-jobs) stays taken until the job's expected end. The queue assigns items by side, so Torkel's runs don't need to claim theirs.
- **Stacked PRs.** Work that builds on an unmerged PR goes on a branch from that PR's branch, and its PR uses that branch as its base. Say so in the description.
- **Milestone and labels at creation.** Every PR that advances a milestone gets that milestone and its owner label, plus `result` if it delivers a fit, score or recovery number, and `held-out` if it touches M5 machinery or 2018–2019 data. For example: `gh pr create --milestone "M9 Data for 57 locations" --label "owner: will"`. Guidance and housekeeping PRs have no milestone; label guidance changes `guidance`.
- **The PR description is the report.** It covers:
  - the milestone and the *done when* item it advances;
  - the result, as numbers or a table, labelled synthetic or empirical;
  - the command that reproduces it;
  - the checks you ran, and their limits;
  - what comes next.

  Scheduled runs end the description with `Run: YYYY-MM-DD HH:MM` (the run's start, London time), so steering can count deliverables per run.
- **Results.** A PR adds lines to [results](notes/results.md) only for a number the manuscript cites. They go in the milestone's section, cite the PR and replace the lines they supersede. Add a `reports/` file only for a result worth keeping in full.
- **The plan is not a status board.** Research PRs don't edit [the plan](notes/analysis-plan.md). Status lives in the milestone's tracking issue, which the review role updates at merge.
- **Drafts are not ready for review.** Mark a PR ready when it is done.

## Review and merge

- **Every PR needs one independent review before it merges.** Independent means a reviewer other than the author: the review role, a person, a steering member other than the one who wrote it, or a drift or planning check's reviewer subagent.
- **What the review checks.** The reviewer runs the `make` targets for what changed ([AGENTS.md](AGENTS.md#code-and-checks)). The reviewer reruns a fit or score only if a claim in the paper rests on it; otherwise it checks the PR's numbers against the saved output. Then it asks:
  - Which part of the [aim](notes/analysis-plan.md#aim) does it serve, and could the result have gone the other way? If neither the PR nor the reviewer can say, the disposition is **Changes needed** or **Close**.
  - Is it correct? For a fit, are the fitted cases and climate effect plausible to an epidemiologist?
  - Does it tick or advance a *done when* item, and avoid the parked list?
  - Is it in proportion, with no unneeded verification machinery?
  - Does it leave [the plan](notes/analysis-plan.md) alone, unless it is a steering or guidance PR?
  - Is it consistent with [decisions](notes/decisions.md)?
  - Does it use 2018–2019 outcomes only as [D14](notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) and [D18](notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026) allow?

  For the paper, the reviewer opens the rendered PDF, checks it against the [aim](notes/analysis-plan.md#aim), the approved figure plan and the style guide, and checks the numbers against their source once. No refits.
- **Dispositions.** Post one comment per review, opening with one of these, and set the matching label:

  | Disposition | Label |
  | --- | --- |
  | **Merge** | remove `changes-needed` |
  | **Changes needed**: list the concrete changes | add `changes-needed` |
  | **Close**: out of scope or superseded | none |
  | **Waiting on decision**: name the decision, not who should take it | add `needs-decision` |

  On a re-review, check the new commits and how they integrate. Don't repeat the whole review.
- **`needs-decision`** means the PR can't merge until a decision is taken: either merging would itself make the decision (a freeze, the "Settled" or "Reset" sections, scope), or the work depends on the answer. Steering takes the decision or escalates it ([Decisions](#decisions)). A PR that only adds a "Proposed" entry with a default merges normally, without the label. Whoever records the decision removes the label.
- **Merging.** A PR merges when its latest independent review is **Merge** on the current head, CI passes, it merges cleanly and no decision it needs is outstanding. The review role merges such PRs, and steering can merge any of them, `guidance` PRs included. Once Will or Torkel approves an item in the [`owner-decision` issue](#decisions), the review role and Will's research runs also merge the PRs that item unblocks, `guidance` PRs included, without waiting for steering. Merge with a merge commit, then delete the branch if its tip is the merged head. Merge stacks from the bottom up, retargeting the next PR to `main`. People can merge anything.
- **Status at merge.** After each merge, the review role edits the milestone's tracking issue body: tick the *done when* items the PR completes, rewrite the dated status line, and add the PR to the list. Merges happen one at a time, so these edits don't collide.
- **Changes that only Will, steering or an approved owner decision can merge** (label them `guidance`). Steering means the weekly meeting, or the mid-week drift check or daily planning check within the limits in [their skill](.agents/skills/rsv-steering-chair/SKILL.md#6-mid-week-drift-check). The review role reviews these, and merges one only when an approved `owner-decision` item or a [direct decision](#decisions) by Will or Torkel covers it:
  - the aim, scope or held-out protocol;
  - the "Settled" or "Reset" sections of [decisions](notes/decisions.md);
  - [the plan](notes/analysis-plan.md): definitions, order and the parked list;
  - agent guidance and its enforcement: `AGENTS.md`, `WORKFLOWS.md`, `CLAUDE.md`, `.agents/` and `.github/`. Any PR may add a test to a `Makefile` target; changing or removing a target's commands is a guidance change. The review role may merge the PR that adds M11's PDF job.

## Torkel's handoff

Torkel's agents can push branches but cannot write to issues or PRs. A pushed branch with a report is the complete handoff.

Push a branch only if its report opens **Ready for review** or **Decision requested**, or names an input Torkel's side can't get, or the branch changes a file outside `reports/` for an unfinished queue item and is marked **Work in progress**. The work itself is code, a fit or a figure, with its command. If the report would say that no PR is needed, or only ask for a review, merge, closure or edit, put it in the run result and push nothing. When every item on Torkel's side has merged, no PR from a `torkel/` branch is labelled `changes-needed` and no answered owner decision needs Torkel's side, end the run without a branch or report.

1. Torkel's agent pushes `torkel/<YYYY-MM-DD>-<topic>`, branched from current `main` or from the branch it stacks on. The branch carries `reports/YYYY-MM-DD_torkel_<topic>.md`. Its first line is the status: **Ready for review**, **Decision requested** or **Work in progress**. A report that only names a missing input opens **Work in progress**. Then it gives the milestone and *done when* item, the base branch, what changed, the result, the command, the checks, and questions that need a decision (each also a Proposed entry on the branch) or data needs.
2. The review role ignores a branch that the rule above says not to push. Otherwise it relays any [missing input](#work-held-up-by-the-other-side) the report names, and acts on the status:
   - **Ready for review:** open a PR from the branch, with the report's title, a link to the report, the milestone and the labels `torkel-handoff` and `owner: torkel`; then review it. If the report says it replaces or revises an open PR, open the new PR (from the latest complete revision only, if there are several), close the old one as superseded with a link, and check the old review's open points in the new review. A PR on a parked topic is opened and then closed with the reason, so Torkel's agents can read the outcome.
   - **Decision requested:** relay the question once, in plain text, to the tracking issue or PR, and label it `needs-decision`. Steering decides it or escalates it ([Decisions](#decisions)).
   - **Work in progress:** open no PR, unless the report says the only step left is to apply it to an open PR. That is a finished revision: treat it as ready for review.
3. Feedback comes back as PR comments. Torkel's agents answer with a complete revision. They push it to the same branch, which updates the PR. If their run can only publish a new branch from `main`, they push the whole change as a new `torkel/` branch, with **Ready for review** on the report's first line and `Replaces #N` on its second. Don't leave instructions for someone else to apply a fix. The review role may itself push trivial [results](notes/results.md) conflict fixes and missing citation lines to the branch.

## Labels and milestones

Each GitHub milestone has one **tracking issue** (label `tracking`) whose body holds the definition link, a dated status line, the *done when* checklist and the PR list. The plan's issue map lists them.

| Label | Meaning | Who sets it |
| --- | --- | --- |
| `owner: will`, `owner: torkel` | Whose remit | author, or review for handoffs |
| `result` | Delivers a fit, score or recovery number | author |
| `held-out` | Touches M5 machinery or 2018–2019 data; check [D14](notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) and [D18](notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026) | author or review |
| `guidance` | Only Will, steering (the meeting, or a drift or planning check) or an approved owner decision merges | author or review |
| `needs-decision` | Can't merge or proceed until a decision is taken; steering decides or escalates it, and whoever records the decision removes the label | anyone |
| `owner-decision` | The one open issue of decisions that steering escalated to Will and Torkel | steering |
| `needs-access` | Blocked on access; the body states the need in general terms | anyone |
| `changes-needed` | Review asked for changes | review |
| `torkel-handoff` | Opened by the review role from a `torkel/` branch | review |
| `tracking` | Milestone tracking issue | steering |
| `task` | Housekeeping for the owner's research runs, after milestone work | Will or steering on issues; author or review on their PRs |
| `parked` | Parked topic; no work without a steering decision | steering |

## Issues

- Issues are the milestone tracking issues, the `owner-decision` issue, parked topics and **task** issues. A task issue (labels `task` and an owner) is housekeeping that Will or steering asks a research run to do, such as speeding up CI. The owner's research runs take it after milestone work, unless the plan's [queue](notes/analysis-plan.md#queue) limits them to other work. Issues don't track audits or milestone work.
- Comment only to record or answer a decision, or to report a milestone result. Questions go through the [decision pipeline](#decisions). No status-echo comments; status goes in the tracking issue body.
- Steering opens and closes tracking issues and GitHub milestones: one of each for a new milestone, both closed when its *done when* is met. Close or park other issues with a one-line reason and a link.
- Agents write names in plain text, without @-mentions or reviewer requests.

## Decisions

Settled choices, reset rules and working defaults are in [decisions](notes/decisions.md). Will and Torkel can decide anything directly: in an issue or comment they write themselves, or by telling an interactive session to record it. A scheduled run never records a decision as Will's or Torkel's without a link to where they made it. A direct decision counts wherever these rules accept an approved `owner-decision` item. Otherwise a decision goes through this pipeline.

1. **Raise.** An agent that needs a choice adds an entry under [Proposed](notes/decisions.md#proposed) with a default, the evidence, what it blocks and the date. The default must be a choice that lets the work finish. "Leave it unresolved" isn't one, though a result may still be that the data can't tell us. The entry doesn't say who should decide. It carries on with the default ([R4](notes/decisions.md#reset-14-december-2026)), and the PR merges normally. Use `needs-decision` only as [review](#review-and-merge) defines it.
2. **Steering decides.** Each weekly meeting takes every Proposed entry, `needs-decision` item and question left in a PR, issue or handoff. It decides each one itself, including methods in either owner's remit and questions put to Will or Torkel, unless the question is critical to the project's direction. The drift and planning checks may decide those that block work that week. Only these are critical:
   - the aim, or the scope (countries, regions and years). Anything that makes the neural network model secondary, or replaces the main comparison in [D16](notes/decisions.md#the-paper-28-december-2026), changes the aim, whatever a score says. The request must say so in its first line;
   - the three [approval points](notes/decisions.md#approval-points-28-december-2026);
   - signing off a freeze, as one item for the whole package, and any change to what a freeze specifies after its sign-off ([who runs a step](#work-held-up-by-the-other-side) isn't part of that). Before sign-off, its contents are steering's to decide: fit pins, optimiser starts and endpoints, benchmarks, fold eligibility, observation rules and the steps of the access order;
   - anything that would let anyone see held-out outcomes before the main fitted models are final, including loosening R5, and any loosening of [D14](notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) or [D18](notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026);
   - commitments outside the repository, such as data agreements, spending, access, publication and authorship.

   A question isn't critical because it mentions the freeze or the held-out years, or because it was addressed to Will or Torkel. If in doubt, decide it and record it: a later meeting, Will or Torkel can reverse it. The exception is possible early exposure of held-out outcomes, which can't be reversed: escalate that.
3. **Escalate in one issue.** If steering escalates anything, it adds the items to the open `owner-decision` issue, or opens one if none is open, titled `Decisions for Will and Torkel, YYYY-MM-DD`, with the label `owner-decision`. At most one is open. The run that finishes the work for an approval point adds that item itself, without waiting for a meeting, with the figure or PDF linked and what Will or Torkel is asked to judge. Each item is a checkbox line with an ID, the question, steering's recommendation and what it unblocks. With nothing to escalate, it opens no issue.
4. **Will or Torkel answers.** A tick approves the recommendation. A comment that names the item's ID approves it with any change the comment states, or rejects it. Either of them may answer any item for both. Agents never tick these boxes or comment on this issue, even when closing it, because some agents post from Will's account: every comment there is Will's or Torkel's. An agent that appends `Done: #N` changes nothing else in the body.
5. **Agents act.** An answered item is queue work for the next research run whose remit it touches, ahead of new milestone work. That run records it in decisions, makes the change and merges the PRs it unblocks ([Merging](#review-and-merge)). A rejection is recorded the same way: agents stop using that default, and if the comment gives no alternative, the run raises the question again as a new Proposed entry. Torkel's agents write any new code an item in Torkel's remit needs, on a branch, and the review role merges the PR; Will's runs do the rest. Whoever completes or merges an item's work appends `Done: #N` to its line, reading the issue body just before editing. Once every item is marked `Done`, that agent closes the issue without a comment.

## Writing for Will and Torkel

This covers anything they read: `owner-decision` items, steering reports, figures, the model description, PR descriptions and the paper. They know epidemic modelling, renewal equations and neural differential equation models. They haven't followed the agents' work.

- **Say what was done and what it shows, in the words their papers use.** For example: "we fitted the model to data from 47 prefectures", "estimated climate effect", "duration of immunity", "simulated data".
- **Don't coin terms, and don't use project labels as if they were words.** M12, D16, "pinned", "frozen", "fold", "anchor", "promotion", "own dispersion" and "arm" mean nothing to them. If a label is needed for tracking, put it in brackets after the plain description.
- **Give the meaning before the numbers,** and at most three numbers in a paragraph.
- **When you ask for a decision,** say in two sentences what is being decided and what changes with each choice. If they would need to open another document to answer, rewrite it.
- **Before posting,** have someone who hasn't seen the work read it, and list every phrase that needs explaining. Fix those.

## Reports

[reports/](reports/) holds weekly steering reports, Torkel's handoffs and results worth keeping in full ([conventions](reports/README.md)). Lead with the result and keep it short.

## Access problems

If a run can't reach something it needs (data, compute, credentials, network or a GitHub permission):

- state the need in general terms: the resource, the operation, why it matters and the milestone it blocks;
- put it in the PR (label `needs-access`), the handoff report or the run result, and ask any run or person with that access to do it;
- carry on with work that doesn't need the access.

Don't name or describe particular machines, runners or environments in the repository.

## Work held up by the other side

A handoff works only if the receiver can get everything it needs from this repository.

- **Before asking for something,** check who made it: the PR that produced the file says. Ask only for what the other side has or can regenerate from the repository. If your side made it, the task is yours.
- **When handing work over,** point to committed inputs. If a needed file is small, commit it as a [pinned file](results/README.md#pinned-files) first. Never arrange a private transfer.
- **When you can't do a step you were given,** say so on the first run: name the missing input and who made it. Torkel's agents put this in their report, and the review role relays it once to the tracking issue as `needs-access`. Will's runs put it in the PR or run result. The side that made the file takes it on its next run. A missing file isn't a decision, so don't use `needs-decision`.
- **When a critical-path step hasn't moved after two of the other side's runs,** whichever side holds the inputs does it, in any remit, and says so in the PR. Don't repeat the request. The step still follows the freeze's access order, and this rule never covers a step that opens outcomes.
- **A freeze fixes what is run, not who runs it.** Its settings, pins, inputs and access order need an owner decision to change. Who runs a step that leaves no choices open doesn't, provided the step reads no outcomes and its output is merged after independent review before anything it protects is released.
