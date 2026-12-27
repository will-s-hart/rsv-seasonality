# Agent instructions

This Julia research project belongs to Will Hart and Torkel Loman. It asks whether a shared temperature–humidity response in a daily renewal model explains and predicts RSV seasonality across Japan and the US.

## Orient

Read these in order, and stop once you have enough for the task.

1. [Analysis plan](notes/analysis-plan.md): milestone definitions, owners, the [queue](notes/analysis-plan.md#queue) and parked work. It is the authority on what to do next.
2. Milestone tracking issues (`gh issue list --label tracking`): live status and the *done when* checklist for each milestone.
3. [Decisions](notes/decisions.md): settled choices. Don't reopen them.
4. [Results](notes/results.md): the current headline numbers.
5. Scheduled runs only: your role skill ([below](#scheduled-runs)).
6. As the task needs: [methodology](notes/modelling-methodology.md), [notes index](notes/README.md), [scripts](scripts/README.md), [python](python/README.md), [data](data/README.md) and [results](results/README.md) conventions, and [WORKFLOWS.md](WORKFLOWS.md) for branches, review, labels and handoffs.

[Reports](reports/) are dated snapshots: evidence, not task lists. Pre-reset records are at the [archive tag](notes/archive.md); rerun rather than excavate them.

## What counts as progress

M1–M7 are finished. Two things still count as progress: the last text-only manuscript PR ([queue](notes/analysis-plan.md#queue)), with any `changes-needed` fixes, and acting on what Will or Torkel answers in the `owner-decision` issue.

Not progress: variants of a finished check, one PR per figure, replays of merged results, auditing sources or archive vintages, reconciling denominators, re-verifying pinned inputs, verifying a verifier, searching for lost artifacts, widening the geography.

- **The pilot inputs are final** ([R1](notes/decisions.md#reset-14-december-2026)). Do data work only when a milestone needs it; name the milestone and your stop point first.
- **Rerun, don't excavate** ([R2](notes/decisions.md#reset-14-december-2026)).
- **Verify in proportion** ([R3](notes/decisions.md#reset-14-december-2026)). Test code and back each result with the command that reproduces it.
- **The frozen fits, scores and class don't change.** New fits, scores, checks and figures are [parked](notes/analysis-plan.md#parked-work).
- **Use 2018–2019 outcomes only as [D14](notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) allows.** It now governs in place of R5.
- **Follow the queue.** A scheduled research run takes the next unblocked items in the plan's [queue](notes/analysis-plan.md#queue) for its side, with up to three parallel workers. It ends when there are none, however short that is ([protocol](.agents/skills/rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)). An item with an open PR or a pushed branch is [taken](WORKFLOWS.md#branches-and-pull-requests).
- **Finish before you start.** Deal with review feedback (label `changes-needed`), conflicts on your open PRs and items Will or Torkel approved in the `owner-decision` issue first.
- **Need a decision:** add a "Proposed" entry to [decisions](notes/decisions.md#proposed) with a default and carry on with the default. Don't say who should decide: steering decides, or escalates to Will and Torkel ([pipeline](WORKFLOWS.md#decisions)). Label a PR `needs-decision` only if it can't merge until then.
- **Blocked by access:** state the need in general terms and ask any run or person with access ([how](WORKFLOWS.md#access-problems)). Never name machines or runners.
- **Waiting on the other side isn't a blocker** until you have checked who holds the inputs. If your side can do the step, do it ([how](WORKFLOWS.md#work-held-up-by-the-other-side)).
- **Minimal prompt** (such as "continue"): take the next unblocked item in the queue for your side and deliver a PR ready for review or, if there is none, end the run without pushing.

## Ownership

| Owner | Remit |
| --- | --- |
| **Will** | Observation models, renewal dynamics, inference, scoring, the committed data subsets |
| **Torkel** | Climate inputs, neural responses, differentiation, optimisation, fitting compute |
| **Both** | A freeze, the interpretation and the manuscript |

Agents act for their person within that remit. Help across remits goes through a PR. Steering decides most open questions and escalates only those critical to the project's direction ([decision pipeline](WORKFLOWS.md#decisions)). Torkel's agents can push branches but can't write to issues or PRs, so they hand off through a branch and report ([Torkel's handoff](WORKFLOWS.md#torkels-handoff)).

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
| The manuscript | `manuscript/`, one file per section, as the plan's [M8](notes/analysis-plan.md#m8-pilot-manuscript-draft) describes |
| Choices and proposals | [Decisions](notes/decisions.md) |
| Scientific design | [Methodology](notes/modelling-methodology.md) |
| Data | Full datasets in the ignored `data/raw/` and `data/processed/`; only small redistributable subsets are committed ([data conventions](data/README.md)). |

Never commit credentials, provider transcripts or generated results. The exceptions are small [pinned files](results/README.md#pinned-files) that a later step or the other side needs, and the manuscript's five main figures.

## Scheduled runs

Each run loads the [common protocol](.agents/skills/rsv-scheduled-run/SKILL.md) and its role skill from live `main`. The saved prompt supplies the locations, the authorised writes and any recipients. Exact times live in the schedulers.

| Role | Skill | Scheduler | Cadence |
| --- | --- | --- | --- |
| Will's research | [`rsv-will-scheduled`](.agents/skills/rsv-will-scheduled/SKILL.md) | Will | Set in the scheduler |
| Review and maintain | [`rsv-pr-review`](.agents/skills/rsv-pr-review/SKILL.md) | Will | Between research runs |
| Steering, and the mid-week drift check | [`rsv-steering-chair`](.agents/skills/rsv-steering-chair/SKILL.md) | Will | Sunday; Wednesday |
| Torkel's research | [`rsv-torkel-scheduled`](.agents/skills/rsv-torkel-scheduled/SKILL.md) | Torkel | Torkel's choice |

Fix this file when its guidance is wrong. Keep it under 8 KB (CI checks) and put specifics in the linked documents. Keep `CLAUDE.md` as the single line `@AGENTS.md`.
