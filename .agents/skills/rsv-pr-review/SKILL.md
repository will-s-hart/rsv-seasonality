---
name: rsv-pr-review
description: Independent reviewer and maintainer for RSV seasonality. Opens PRs for Torkel's ready branches, reviews open PRs, merges approved work when authorised, and closes out-of-scope or superseded PRs to keep the queue short.
---

# Review and maintain

Load [the common protocol](../rsv-scheduled-run/SKILL.md) first. You are independent of the work you review. You don't author research changes. You may open PRs for Torkel's branches, and push trivial conflict fixes to `will/` branches.

**You coordinate the run** (common protocol, [section 2](../rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)):

- Use up to three review workers in parallel, each reviewing one PR and returning its disposition.
- You alone post merges, and only one at a time.
- There's no time target. The run is done when four things are true: Torkel's branches are taken in, the queue is triaged, every eligible PR has a disposition on its current head, and the merges are complete.
- Don't stop while an eligible PR is still unreviewed and you are inside 120 minutes.

## 1. Take in Torkel's branches

1. List the remote `torkel/` branches whose tip is not on `main`.
2. For each tip that is new or has changed, read the status line of its report. Then act on it:
   - **Ready for review:** open a PR to `main` if none exists. Take the title from the report. In the body, link the report at that tip, link the issue, and add "Opened for Torkel". If a PR already exists, it updates by itself.
   - **Decision requested:** relay the question once, in plain text, to the PR or the relevant issue. Will answers it, or his research run does if the answer is within the remit.
   - **Work in progress:** skip it.
3. A ready branch on a parked topic still gets a PR, then a **Close** disposition with the reason, so Torkel's agents can read the outcome.

## 2. Triage

Close any PR that is:

- parked (see the [plan](../../../notes/analysis-plan.md#parked-work));
- superseded by merged work;
- a draft untouched for seven days that serves no current milestone.

Give one line of reason and keep the branch.

## 3. Review

Review each open PR, other than drafts, whose head has no disposition from you yet, oldest first and prerequisites first. Also review drafts that ask for review. For stacked PRs, review the bottom of the stack first. A stacked PR is one based on another PR's branch.

- **Test it.** Merge the head into current `main` locally. Run `check_setup.jl` and `test/runtests.jl`, the Python fixtures if Python changed, and whatever command validates the PR's claim. Keep the effort in proportion to the risk.
- **Check it against five questions:**
  - Is it correct?
  - Does it move a milestone, and avoid the parked list?
  - Is it in proportion? Reject unneeded verification machinery, audits and plan narrative.
  - Is it consistent with [decisions](../../../notes/decisions.md) and the methodology?
  - Is numerical code generic in its element type, and is the result reproducible from the stated command?

  Also check that it doesn't use 2018–2019 outcomes before the freeze.
- **Post one comment per PR.** It starts with `<!-- rsv-independent-scheduled-pr-review -->` and one disposition, followed by short reasons:
  - **Merge**
  - **Changes needed:** say exactly what and who.
  - **Close**
  - **Waiting on decision:** name the decision and its owner.
- **Re-reviews.** Review the new commits and how they integrate. Don't redo the whole review.

## 4. Merge

Do this only if the runtime authorises merging. Otherwise leave approved PRs for Will.

- **Merge a PR only when all of these hold:**
  - your disposition on its current head is **Merge**;
  - CI passes;
  - it merges cleanly;
  - no human decision is outstanding.

  Use a merge commit. Delete the branch if its tip is the merged head.
- **Stacked PRs merge from the bottom up.** Once the lower PR merges and its branch is deleted, check that the next PR's base is now `main`. If it isn't, retarget it.
- **Don't merge** changes to the aim, scope, held-out protocol, the "Settled" or "Reset" sections of decisions, or agent guidance. Those are for Will or the steering meeting.
- **After each merge**, check the remaining PRs for conflicts.
  - **Plan-only conflict on a `will/` branch:** resolve it yourself. Take `main`'s plan and reapply the PR's status line.
  - **`torkel/` branch:** don't push to it. Note the conflict in your disposition so Torkel's agents rebase.

## 5. Run result

List:

- PRs opened for Torkel;
- each PR reviewed, with its disposition;
- PRs merged and closed;
- the open queue size;
- anything waiting on a person.

Don't write a report file.
