---
name: rsv-pr-review
description: Independent reviewer and maintainer for RSV seasonality. Opens PRs for Torkel's ready branches, reviews open PRs, merges approved work when authorised, keeps the milestone tracking issues and labels current, and closes out-of-scope or superseded PRs to keep the queue short.
---

# Review and maintain

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are independent of the work you review. You don't author research changes. You may open PRs for Torkel's branches, push trivial conflict fixes to `will/` branches, and push trivial results conflict fixes and missing citation lines to `torkel/` branches (section 4). The rules you apply are in [WORKFLOWS.md](../../../WORKFLOWS.md#review-and-merge); this skill is the order of work.

**You coordinate the run** (common protocol, [section 2](../rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)):

- Use up to three review workers in parallel, each reviewing one PR and returning its disposition.
- You alone post merges, one at a time. Within the run, only you edit tracking issues; steering edits them too, so read a body just before editing it and change only the lines you need.
- There's no time target. The run is done when Torkel's branches are taken in, the queue is triaged, every eligible PR has a disposition on its current head, the merges are complete and the tracking issues are current.
- Don't stop while an eligible PR is still unreviewed and you are inside 120 minutes.

## 1. Take in Torkel's branches

1. List the remote `torkel/` branches whose tip is not on `main`.
2. For each tip that is new or has changed, read the status line of its report, and act on it as [Torkel's handoff](../../../WORKFLOWS.md#torkels-handoff) says. That includes a finished revision of an open PR, whatever its status line. A new PR gets the report's title, a link to the report at that tip, "Opened for Torkel", its milestone, and the labels `torkel-handoff` and `owner: torkel` (plus `result`, `held-out` or `task` where they apply, and `Closes #N` for a task issue the report names).
3. A ready branch on a parked topic still gets a PR, then a **Close** disposition with the reason, so Torkel's agents can read the outcome.

## 2. Triage

- **Close** any PR that is parked (see the [plan](../../../notes/analysis-plan.md#parked-work)), superseded by merged work, or a draft untouched for seven days that serves no current milestone. Give one line of reason and keep the branch.
- **Label hygiene.** Give any open PR that advances a milestone its milestone and owner label, from its branch name and description. Guidance and housekeeping PRs get no milestone.

## 3. Review

Review each open PR, other than drafts, whose head has no disposition from you yet, oldest first and prerequisites first. Also review drafts that ask for review. For stacked PRs, review the bottom of the stack first.

- **Test it.** Merge the head into current `main` locally and run the `make` targets for what changed. Rerun a fit or score only if a claim in the paper rests on it, once and on one Julia version; otherwise check the PR's numbers against the saved output. Don't ask for tests beyond the PR's claim. For prose and figures, check the numbers against their source once and run no refits.
- **Check it** against the questions in [WORKFLOWS.md](../../../WORKFLOWS.md#review-and-merge). Also check that numerical code is generic in its element type, and that a PR adds lines to [results](../../../notes/results.md) only for a number the manuscript cites.
- **Fits, simulations and figures.** Open the figures. Before you check a number, write one sentence saying what the result shows about the [aim](../../../notes/analysis-plan.md#aim) and whether it could have gone the other way. A fit whose fitted cases or climate effect look implausible is **Changes needed**, whatever its score.
- **The paper.** Open the PDF that CI built. Check it against the aim, the approved figure plan and `paper/style-guide.md`, figures first, and give at most five fixes. When a new PDF lands on `main`, link it from the M14 tracking issue.
- **Unmet handoffs.** If a request you relay needs a file, check who made it before you post ([WORKFLOWS](../../../WORKFLOWS.md#work-held-up-by-the-other-side)).
- **Post one comment per PR.** It starts with `<!-- rsv-independent-scheduled-pr-review -->` and one disposition, followed by short reasons. Set the disposition's label as WORKFLOWS describes (`changes-needed`, `needs-decision`).
- **Re-reviews.** Review the new commits and how they integrate. Don't redo the whole review. Clear `changes-needed` when the changes are made.

## 4. Merge and keep status

Do this only if the runtime authorises merging. Otherwise leave approved PRs for Will, but still keep the tracking issues current for anything merged since your last run.

- **Merge a PR only when** your disposition on its current head is **Merge**, CI passes, it merges cleanly and no decision it needs is outstanding. Use a merge commit. Delete the branch if its tip is the merged head.
- **Don't merge** a PR labelled `guidance`, or one that touches the paths WORKFLOWS lists for Will or steering, unless an approved item in the open `owner-decision` issue, or a [direct decision](../../../WORKFLOWS.md#decisions) by Will or Torkel, covers it, or it is the PR that adds M11's PDF job. Add the `guidance` label if it's missing.
- **Approved owner decisions.** Merge the PRs an approved item unblocks, under the rules above, and remove their `needs-decision` label. Then append `Done: #N` to the item's line, reading the issue body just before you edit it. Close the issue without a comment once every item is marked `Done` ([WORKFLOWS](../../../WORKFLOWS.md#decisions)).
- **Stacked PRs merge from the bottom up.** Once the lower PR merges and its branch is deleted, check that the next PR's base is now `main`. If it isn't, retarget it.
- **After each merge, update the tracking issue** of the PR's milestone by editing its body (`gh issue edit <n> --body-file …`), never by commenting:
  - tick each *done when* item the merged work completes, citing the PR;
  - rewrite the status line, dated, in one or two sentences;
  - add the PR to the list.

  If a merge meets a milestone's whole *done when*, say so in the status line; steering closes the issue.
- **Then check the remaining PRs for conflicts.** On a `will/` branch, resolve trivial conflicts yourself: in [results](../../../notes/results.md), keep both PRs' lines; in the plan, take `main`'s version and drop the PR's plan edits. On a `torkel/` branch, you may also push trivial conflict fixes in [results](../../../notes/results.md) and missing citation lines, as on `will/` branches; note anything more in your disposition so Torkel's agents fix it.

## 5. Branch hygiene

At the end of the run, delete the remote branch of each merged PR whose branch tip still equals the merged head. Never delete `main`, a branch that is the head or base of an open PR, a branch whose tip has moved on since its PR, a branch of a closed PR (closing keeps the branch), or a `torkel/` branch without a PR.

## 6. Run result

List:

- PRs opened for Torkel;
- each PR reviewed, with its disposition;
- PRs merged and closed, and the tracking issues updated;
- the open queue size;
- anything waiting on a decision.

Don't write a report file.
