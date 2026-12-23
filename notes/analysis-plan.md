# Analysis plan

Stable plan, reset 14 December 2026. It defines the milestones, who owns them and what we are not doing. Keep it under 15 KB (CI checks).

- **Live status** is in each milestone's tracking issue ([all tracking issues](https://github.com/will-s-hart/rsv-seasonality/issues/?q=is%3Aopen+label%3Atracking)). The review role updates it when a PR merges.
- **Current results** are in [results](results.md).
- **Settled choices, pre-freeze defaults and proposals** are in [decisions](decisions.md).
- **Scientific design** is in [methodology](modelling-methodology.md).

The evidence log up to the reset is [archived](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/archive/analysis-plan-2026-12-14.md).

**How to use it.** Take the first unblocked milestone in your remit, read its tracking issue, and deliver against an unticked *done when* item. Research PRs don't edit this file. Only Will or the steering meeting changes a milestone's definition. The mid-week drift check may also change the order and stop points, and add to the parked list, until the next meeting confirms or reverts it.

## Scientific aim and initial country pair

Fit Japan and winter-seasonal US regions jointly with a daily renewal model. Transmission depends on a learned joint temperature–specific-humidity response. The model tests three things:

- whether a shared climate response improves out-of-sample RSV prediction;
- whether that response transfers between the two countries;
- what response shape the data support.

The model treats climate-dependent behaviour (indoor crowding, ventilation, heating and cooling) as a hypothesis, not an assumption. The first paper-sized result is the **four-location retrospective pilot**: Hokkaido, Okinawa, and US HHS Regions 1 and 5. It trains on 2013–2016, tunes on 2017 and keeps 2018–2019 as the held-out years. [Design decisions](decisions.md#settled)

## Stages, deliverables, and ownership

| Stage | Covered by |
| --- | --- |
| 0. Hypotheses and observation assumptions | Done for the pilot ([methodology](modelling-methodology.md)) |
| 1. Two-country pilot panel | Done; inputs are final |
| 2. One renewal implementation with interchangeable climate responses | M1, M2 |
| 3. Recovery and complexity rules | Synthetic sequence done ([records](synthetic/)); M3 on the pilot weather |
| 4. Joint fit and held-out validation | M4 (freeze) and M5 (held-out scores) |
| 5. Explain contrasts | M6; country expansion is parked |
| 6. Synthesis and manuscript | After M6 |

The owners' remits are as follows. Agents act within their person's remit. Help across remits goes through a PR, and open questions go through the [decision pipeline](../WORKFLOWS.md#decisions).

- **Will:** observation models, renewal dynamics, inference, scoring and the data subsets.
- **Torkel:** climate inputs, neural responses, differentiation, optimisation and fitting compute.
- **Both:** the freeze and the interpretation.

## Current milestones

Work in this order. Prepare later milestones in parallel where nothing blocks them, using the [provisional defaults](decisions.md#provisional-defaults-before-the-freeze).

### M1. Fitting pipeline on main

- **Owner:** Will's agents integrate. Torkel's agents review the optimiser and gradient settings through a handoff report.
- **Deliverable:** bring the fitting code in draft #212 up to date with `main` and merge it. That code is the pinned `environments/pilot-profile` environment, `src/training_profile.jl` and `scripts/pilot_training_profile.jl`. Generalise the entry point to take four arguments:
  - model variant;
  - observation laws;
  - weather lag;
  - retained locations.
- **Done when:**
  1. The code is merged with tests, including a check of the gradient against finite differences on a short trajectory.
  2. One documented command fits a named variant to the staged 2013–2016 training weeks, using seeded multiple starts.
  3. Each fit writes a run record: commit, input digests, settings, and the objective and maximum |gradient| for each start.
  4. A rerun from `main` reproduces the #212 baseline training log-likelihoods, or the PR explains the difference.

  The rerun supersedes the archived runs ([R2](decisions.md#reset-14-december-2026)).
- **Tracking:** [#423](https://github.com/will-s-hart/rsv-seasonality/issues/423)

### M2. Comparator ladder on training and tuning years

- **Owner:** Torkel (response families and optimisation) and Will (observation laws and tuning scores).
- **Deliverable:** fit the [P6 comparators](decisions.md#provisional-defaults-before-the-freeze) jointly to all four locations on 2013–2016 under the provisional defaults. Run the daily state forward through 2017 with the parameters fixed, and score every complete 2017 week. Choose the neural network's size and penalty on 2017 from a small grid. Run two sensitivities on the best climate model: a 7-day weather lag and a binomial PCR law.
- **Done when:** a results report gives, for each location and model:
  - the training log-likelihood;
  - the 2017 log score and its number of weeks;
  - the convergence status.

  One command, recorded in the report, reproduces the table.
- **Tracking:** [#424](https://github.com/will-s-hart/rsv-seasonality/issues/424)

### M3. Recovery on the pilot weather

- **Owner:** Will (scenarios) and Torkel (refits).
- **Deliverable:** simulate weekly observations on the actual pilot weather, demography and observation design, about ten replicates per scenario. Use three scenarios:
  - the fitted no-climate model;
  - the fitted neural model;
  - one scenario with a misspecified observation process.

  Refit the M2 ladder to each replicate.
- **Done when:** a report shows how often each comparator wins on the 2017-equivalent score, and how well f(T, q) is recovered on supported weather. It also proposes a promotion rule as a "Proposed" entry in [decisions](decisions.md): the minimum gain in tuning score before a more flexible response is preferred.
- **Tracking:** [#425](https://github.com/will-s-hart/rsv-seasonality/issues/425)

### M4. Pilot freeze (decision by Will and Torkel)

- **Owner:** Will and Torkel decide. Will's agents draft.
- **Deliverable:** a one-page "Pilot freeze" proposal in [decisions](decisions.md), written as soon as M2 has results. It covers:
  - the model set, observation laws, lag, screens and opening state;
  - which folds are eligible for blind and for calibrated transfer;
  - the score and the promotion rule from M3;
  - the order in which held-out outcomes are accessed.

  It replaces the open items in the [freeze packet](pilot/pilot-freeze-packet.md). Add no further verification to that packet.

  **Frozen run configurations.** The fitting, scoring and recovery entry points read a run configuration file (`configs/<milestone>/<name>.toml`) instead of long positional argument lists, and each run record embeds its configuration. Will's agents build this, and Torkel's agents review the optimiser settings. The freeze is then concrete: the approved `configs/frozen/` set, tagged at approval, which M5 runs unchanged.
- **Done when:**
  1. The freeze proposal is merged into [decisions](decisions.md).
  2. The frozen configurations are committed, and Will tags them at approval.
  3. Will or Torkel confirms in [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108) that they have conferred and both approve.
- **Stop point:** agent analysis on M4 stopped when both owners approved the freeze proposal on 16 December. Until Will tags the freeze, M4 work is limited to its *done when* items: review feedback on [#443](https://github.com/will-s-hart/rsv-seasonality/pull/443) (Torkel's optimiser review behind the fit pins) and answers to owner questions in #108. Start no new analysis that fits or scores 2017 for M4 unless Will or Torkel asks for it in #108.
- **Tracking:** [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### M5. Held-out evaluation (only after M4)

- **Owner:** Will's side produces, calibrates and scores the predictions ([D12](decisions.md#m5-production-on-wills-side-22-december-2026)). The review role independently recomputes the weekly log scores. Nothing in M5 waits on Torkel's side.
- **Deliverable:** run the frozen pipeline, tagged `pilot-freeze`, on two evaluations:
  - the temporal hold-out (2018–2019, all four locations), classified by the [freeze addendum](decisions.md#freeze-addendum-20-december-2026);
  - the four same-country folds, with blind and calibrated transfer wherever eligible. Both cross-country folds are unavailable ([R4](decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)).

  Score them with the existing scoring tools on `main`. Also produce the addendum's three pre-registered secondary scores on the temporal fold. Pin them before the outcome release, or report them as not run.
- **Order:** follow the four steps in [D12](decisions.md#m5-production-on-wills-side-22-december-2026). Release no 2018–2019 outcome until the ten primary blind files and every eligible calibrated pair are on `main`.
- **Done when:** the results report is merged with scores per location and per fold, and the independent recomputation matches.
- **Tracking:** [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426)

### M6. Interpretation (after M5)

- **Owner:** both.
- **Deliverable:**
  - climate response surfaces on supported weather, with support maps;
  - country contrasts, using the [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) profile tools;
  - timing scenarios and draft manuscript figures.

  Precipitation as a rival driver is considered here.
- **Order and stop point (23 December), until the next steering meeting:** M5 has reported. What is left of M6, in this order:
  1. *Timing scenario (Will's side).* Run the scenario in [#619](https://github.com/will-s-hart/rsv-seasonality/pull/619) once, on calendar 2017 at the four locations, with the committed temporal linear fit. Stop at one result PR.
  2. *Precipitation (Will's side).* The daily series, then the comparison in [D13](decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026). Stop at one PR for each.
  3. *Torkel's open handoffs (review role).* Open these finished revisions now, whatever their status line, in place of #568, #570 and #594 in turn: `torkel/2026-12-23-m6-neural-comparator-rebase`, `torkel/2026-12-22-m6-weather-partition-rebase` and `torkel/2026-12-23-m6-neural-band-roundoff`. Run no more replays of the synthetic band profiles.

  The draft figure set is complete ([#616](https://github.com/will-s-hart/rsv-seasonality/pull/616) arranges it), and the surfaces and contrasts have enough evidence. Start no other figure, fit, profile or sensitivity. PRs open on 23 December are finished and reviewed as normal. When these items are done or in review, end the run.
- **Held-out years:** the 2018–2019 outcomes were released for the frozen evaluation. Until the next steering meeting, M6 may plot them beside the saved M5 predictions and scores, but may not fit, tune, rescore or select anything with them.
- **Tracking:** [#427](https://github.com/will-s-hart/rsv-seasonality/issues/427)

## Parked work

Don't work on these topics without a steering decision or Will's go-ahead. Close PRs on these topics, keeping their branches. Earlier outputs on these topics are at the [archive tag](archive.md).

- Qualifying Canada's RVDSS surveillance ([#107](https://github.com/will-s-hart/rsv-seasonality/issues/107)): no further archive, vintage, revision or season-close reconciliation.
- HHS Region 2, Puerto Rico, the US Virgin Islands and territorial demography ([#50](https://github.com/will-s-hart/rsv-seasonality/issues/50)).
- RSV-NET hospitalisation timing references.
- Historical as-of analysis, meaning the release, revision and vintage history of outcomes or weather. This is the remainder of [#34](https://github.com/will-s-hart/rsv-seasonality/issues/34).
- School, kindergarten and childcare calendars, enrolment and attendance. The exception is the existing Japan statutory-holiday sensitivity.
- ERA5 provenance beyond the recorded Great Lakes caveat: provider masks, station comparisons and assimilation feedback. This is the remainder of [#22](https://github.com/will-s-hart/rsv-seasonality/issues/22).
- Further demography and natality refinement: appendix births, weekday allocation and births in the opening month.
- More verification tooling for scoring or delivery rehearsals. The tools on `main` are enough for M5.
- Further sensitivity analyses of the 2017 tuning ranking, replays of merged results and new synthetic benchmark nulls, until the next steering meeting or a request from Will or Torkel. D13's comparison is exempt. Raise candidate questions as Proposed entries.
- New sensitivities of the training-period country contrast (omitted locations or years, dispersion rules, waning, cell or band choices), until the next steering meeting. PRs and ready branches open on 22 December are exempt, and so are their revisions.
- New fits, scores or sensitivities that use 2018–2019 outcomes, and new draft figures other than for the timing and precipitation results, until the next steering meeting. PRs open on 23 December and their revisions are exempt.
- Searching for the original records of archived exploratory runs. Rerun instead.

## Issue map

| Issue | Role |
| --- | --- |
| [#423](https://github.com/will-s-hart/rsv-seasonality/issues/423) M1, [#424](https://github.com/will-s-hart/rsv-seasonality/issues/424) M2, [#425](https://github.com/will-s-hart/rsv-seasonality/issues/425) M3, [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108) M4, [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426) M5, [#427](https://github.com/will-s-hart/rsv-seasonality/issues/427) M6 | Milestone tracking issues (label `tracking`): live status and the *done when* checklist |
| [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) Climate-response contrasts | M6 work item |
| [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50) Region 2, [#107](https://github.com/will-s-hart/rsv-seasonality/issues/107) Canada | Parked (label `parked`) |

Open decisions are the "Proposed" entries in [decisions](decisions.md#proposed), and `needs-decision` marks a PR or issue that waits on one. Steering decides them or escalates them to Will and Torkel in the `owner-decision` issue ([pipeline](../WORKFLOWS.md#decisions)). Labels and milestones are described in [WORKFLOWS.md](../WORKFLOWS.md#labels-and-milestones).
