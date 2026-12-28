# Agent instructions

This Julia research project belongs to Will Hart and Torkel Loman. It uses a daily renewal model with a neural climate response to understand what drives RSV seasonality in Japan and the US, particularly whether a non-monotonic response explains multiple outbreaks a year in some places. Every piece of work serves that [aim](notes/analysis-plan.md#aim).

## Orient

Read these in order, and stop once you have enough for the task.

1. [Analysis plan](notes/analysis-plan.md): the aim, milestone definitions, owners, the [queue](notes/analysis-plan.md#queue) and parked work. It is the authority on what to do next.
2. Milestone tracking issues (`gh issue list --label tracking`): live status and the *done when* checklist for each milestone.
3. [Decisions](notes/decisions.md): [the paper's design](notes/decisions.md#the-paper-28-december-2026) and settled choices. Don't reopen them.
4. [Results](notes/results.md): headline numbers, mostly the pilot's.
5. Scheduled runs only: your role skill ([below](#scheduled-runs)).
6. As the task needs: [methodology](notes/modelling-methodology.md), [notes index](notes/README.md), [scripts](scripts/README.md), [python](python/README.md), [data](data/README.md) and [results](results/README.md) conventions, and [WORKFLOWS.md](WORKFLOWS.md) for branches, review, labels and handoffs.

[Reports](reports/) are dated snapshots: evidence, not task lists. Pre-reset records are at the [archive tag](notes/archive.md); rerun rather than excavate them.

## What counts as progress

Progress is a piece of the paper: an input a fit needs, a fit, a simulation study result, or a figure in the figure plan. Before you start, say which part of the [aim](notes/analysis-plan.md#how-the-paper-answers-it) the work serves. If you can't, don't do it.

Not progress: more work on the pilot, variants or replays of finished work, source or vintage audits, verifying a verifier, searching for lost artifacts.

- **Ask what the result shows, not only whether it scores.** Look at the fitted cases and estimated climate effect before you report a fit. If they look implausible, say so first.
- **The neural network is the paper's model** ([D16](notes/decisions.md#the-paper-28-december-2026)). A fit or score doesn't demote it.
- **Write so that Will and Torkel can follow it** without looking anything up: standard epidemic-modelling terms, no project labels ([how](WORKFLOWS.md#writing-for-will-and-torkel)).
- **Don't chase the expected answer.** "Not needed" and "can't be told apart" are findings.
- **Build inputs once, without audits** ([R1](notes/decisions.md#reset-14-december-2026)). **Rerun, don't excavate** ([R2](notes/decisions.md#reset-14-december-2026)). **Verify in proportion** ([R3](notes/decisions.md#reset-14-december-2026)): test code and give the command behind each result.
- **2018–2019 outcomes are closed** in the 53 new locations until the main fitted models are final ([D18](notes/decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026)). In the four pilot locations, [D14](notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) applies.
- **Three things wait for Will or Torkel's approval:** the figure plan, the model description and the first full PDF ([D19](notes/decisions.md#approval-points-28-december-2026)).
- **Follow the queue.** A scheduled research run takes the next unblocked items in the plan's [queue](notes/analysis-plan.md#queue) for its side, and ends when there are none ([protocol](.agents/skills/rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)). An item with an open PR or a pushed branch is [taken](WORKFLOWS.md#branches-and-pull-requests).
- **Finish before you start.** Deal with review feedback (label `changes-needed`), conflicts on your open PRs and items Will or Torkel approved in the `owner-decision` issue first.
- **Need a decision:** add a "Proposed" entry to [decisions](notes/decisions.md#proposed) with a default and carry on with the default. Don't say who should decide: steering decides, or escalates to Will and Torkel ([pipeline](WORKFLOWS.md#decisions)).
- **Blocked** by [access](WORKFLOWS.md#access-problems) or by [the other side](WORKFLOWS.md#work-held-up-by-the-other-side): follow the link. Never name machines or runners.
- **Minimal prompt:** take the next unblocked item in the queue for your side and deliver a PR ready for review or, if there is none, end the run without pushing.

## Ownership

| Owner | Remit |
| --- | --- |
| **Will** | Observation models, renewal dynamics, inference, scoring, the committed data subsets |
| **Torkel** | Climate inputs, neural responses, differentiation, optimisation, fitting compute |
| **Both** | The model description, the interpretation and the paper |

Agents act for their person within that remit. Help across remits goes through a PR. Torkel's agents can push branches but can't write to issues or PRs, so they hand off through a branch and report ([Torkel's handoff](WORKFLOWS.md#torkels-handoff)).

## Code and checks

- Reusable Julia goes in `src/`, Julia entry points in `scripts/`, tests in `test/`. Python in `python/` is only for data staging and the M5 independent score check; don't add Python audit or verify scripts (CI rejects new ones).
- The package stays dependency-free. Fitting dependencies are pinned in `environments/pilot-profile`.
- Keep numerical code generic in its element type (no `Float64` or `AbstractFloat` bounds) and check gradients against finite differences (`test/dual_number.jl`).
- Before pushing, run the checks for what you changed (`make help` lists them):

  | Changed | Run |
  | --- | --- |
  | Any Julia | `make check` |
  | Fitting, scoring or recovery code | `make test-profile` too |
  | Python | `make test-python` |
  | Markdown or layout | `make docs` |

- Every empirical run writes a run record ([results conventions](results/README.md)). Label results synthetic or empirical, and say what you checked and its limits.

## Where things go

| Content | Where |
| --- | --- |
| Milestone status | The tracking issue body, updated by the review role at merge. Research PRs don't edit the plan. |
| A result | The PR description. Add lines to [results](notes/results.md) only for a number the manuscript cites, and a `reports/` file only for a result worth keeping in full. |
| The paper | `paper/`, as [M11](notes/analysis-plan.md#m11-figure-plan-writing-style-and-pdf) describes. `manuscript/` is the finished pilot draft; don't edit it. |
| Choices and proposals | [Decisions](notes/decisions.md) |
| Scientific design | [Methodology](notes/modelling-methodology.md) |
| Data | Full datasets in the ignored `data/raw/` and `data/processed/`; only small redistributable subsets are committed ([data conventions](data/README.md)). |

Never commit credentials, provider transcripts or generated results. The exceptions are small [pinned files](results/README.md#pinned-files) that a later step or the other side needs, and the paper's figures.

## Scheduled runs

Each run loads the [common protocol](.agents/skills/rsv-scheduled-run/SKILL.md) and its role skill from live `main`. The saved prompt supplies the locations, the authorised writes and any recipients. Exact times live in the schedulers.

| Role | Skill | Scheduler | Cadence |
| --- | --- | --- | --- |
| Will's research | [`rsv-will-scheduled`](.agents/skills/rsv-will-scheduled/SKILL.md) | Will | Set in the scheduler |
| Review and maintain | [`rsv-pr-review`](.agents/skills/rsv-pr-review/SKILL.md) | Will | Between research runs |
| Steering, and the mid-week drift check | [`rsv-steering-chair`](.agents/skills/rsv-steering-chair/SKILL.md) | Will | Sunday; Wednesday |
| Torkel's research | [`rsv-torkel-scheduled`](.agents/skills/rsv-torkel-scheduled/SKILL.md) | Torkel | Torkel's choice |

Fix this file when its guidance is wrong. Keep it under 8 KB (CI checks) and put specifics in the linked documents. Keep `CLAUDE.md` as the single line `@AGENTS.md`.
