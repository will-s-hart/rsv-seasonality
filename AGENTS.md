# Agent instructions

This Julia research project belongs to Will Hart and Torkel Loman. It asks whether a shared temperature–humidity response in a daily renewal model explains and predicts RSV seasonality across Japan and the US.

## Orient

Read these in order, and stop once you have enough for the task.

1. [Analysis plan](notes/analysis-plan.md): milestones, owners, parked work and decisions waiting on people. It is the authority on what to do next.
2. [Decisions](notes/decisions.md): settled choices and the defaults to use before the freeze. Don't reopen them.
3. Scheduled runs only: your role skill, listed under [scheduled runs](notes/scheduled-runs.md).
4. As the task needs:
   - [modelling methodology](notes/modelling-methodology.md) for the science;
   - [notes index](notes/README.md) for audit and experiment records;
   - [scripts index](scripts/README.md);
   - [data conventions](data/README.md) and [result conventions](results/README.md);
   - [repository workflow](WORKFLOWS.md).

[Reports](Reports/) are dated snapshots. Use them as evidence, not as task lists. A "Will can…" or "next action" line in an old report or note is not a task unless the plan lists it.

## What counts as progress

Progress means moving a milestone's *done when*, in this order of value:

1. a fit, a score or a recovery result;
2. a decision proposal that unblocks the freeze;
3. getting ready work merged.

These are not progress:

- auditing sources or recovering archive vintages;
- reconciling denominators;
- verifying pinned inputs again;
- verifying a verifier;
- searching for lost artifacts;
- widening the geography.

- **The pilot inputs are final** ([R1](notes/decisions.md#reset-14-december-2026)). Do data work only when a milestone needs it. Name the milestone and the point at which you will stop before you begin.
- **Rerun, don't excavate** ([R2](notes/decisions.md#reset-14-december-2026)). Rerunning committed code on pinned inputs supersedes missing records.
- **Verify in proportion** ([R3](notes/decisions.md#reset-14-december-2026)). Test code. Back each result with the command that reproduces it. Keep independent reimplementation for the final held-out scores.
- **Don't wait for the freeze** ([R4](notes/decisions.md#reset-14-december-2026)). Work on training and tuning data uses the [provisional defaults](notes/decisions.md#provisional-defaults-before-the-freeze).
- **Protect the held-out years** ([R5](notes/decisions.md#reset-14-december-2026)). Until the freeze is recorded, don't fit, score, plot or quality-check anything that uses 2018–2019 outcomes.
- **Use the time.** A scheduled research run works for 1–2 hours and delivers several PRs or handoffs, using up to three parallel workers ([common protocol](.agents/skills/rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)). Stopping after one small item is a failed run unless nothing else could be done.
- **Finish before you start.** Deal with review feedback and conflicts on your open PRs before new work.
- **If a person is blocking you**, record the question once, with a proposed default: under "Decisions needed" in the plan, or under "Proposed" in the decisions file. Then move on.
- **If access is blocking you** (data, compute, credentials, network or GitHub permissions), state the need in general terms: the resource, the operation, why it matters and the milestone it blocks. Ask for any run or person with that access to do it. Don't name or describe particular machines, runners or environments in the repository. Then continue with work that doesn't need the access.
- **Minimal prompt** (such as "continue"): take the first unblocked milestone in your remit and deliver a PR ready for review. Keep going with the next deliverable while time allows. Use Will's or Torkel's remit if the prompt names one; otherwise take the earliest milestone.

## Ownership

| Owner | Remit |
| --- | --- |
| **Will** | Observation models, renewal dynamics, inference, scoring, the committed data subsets |
| **Torkel** | Climate inputs, neural responses, differentiation, optimisation, fitting compute |
| **Both** | The pilot freeze, interpretation |

Agents act for their person within that remit. Help across remits goes through a PR, but the other person still makes the decisions in their remit.

Torkel's agents can push branches but cannot write to issues or PRs. They hand off through a branch and a report ([Torkel's handoff](WORKFLOWS.md#torkels-handoff)). When Torkel's work needs new or changed data, the handoff report states:

- geography, dates, variables and resolution;
- what the current inputs lack;
- which milestone depends on it.

## Code and results

- Put reusable Julia in `src/`, entry points in `scripts/` and tests in `test/`.
- The package itself stays dependency-free. Pin fitting dependencies in a separate environment under `environments/`; draft #212 adds the first one.
- Keep numerical code generic in its element type, with no `Float64` or `AbstractFloat` bounds, so dual numbers pass through.
- Check gradients against finite differences, using `test/dual_number.jl` as the pattern.
- After code or environment changes, run:

  ```sh
  julia --startup-file=no --project=. scripts/check_setup.jl
  julia --startup-file=no --project=. test/runtests.jl
  ```

- Python is for data staging and the existing input checks. Model, fitting and scoring code is Julia. Don't add new Python audit or verify scripts.
- Every empirical run writes a run record ([results conventions](results/README.md)).
- Label results as synthetic or empirical. Report what you checked and its limits.

## Documentation

| Content | Where it goes |
| --- | --- |
| Milestone status | One status line in the plan, in the PR that changes it. No evidence or narrative in the plan. |
| Settled choices and proposals | [decisions](notes/decisions.md) |
| Scientific design | [modelling methodology](notes/modelling-methodology.md) |
| Acquisition | [data sources](notes/data-sources.md) |
| Evidence from the literature | [literature review](notes/literature-review.md) |
| Results | The PR description. Add a `Reports/` file only for a result worth keeping beyond the PR. |
| Data | Full datasets in the ignored `data/raw/` and `data/processed/`. Commit only small subsets that can be redistributed, with provenance and checksums ([data conventions](data/README.md)). |

Never commit credentials, provider transcripts or generated results.

Fix this file when its guidance is wrong. Keep it short and put specifics in the linked documents. Keep `CLAUDE.md` as the single line `@AGENTS.md`.
