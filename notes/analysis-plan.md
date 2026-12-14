# Analysis plan

Living plan, reset 14 December 2026. It says what we do next, who owns it and what we are not doing. Keep it under about 15 KB:

- Settled choices and pre-freeze defaults go in [decisions](decisions.md).
- Scientific design goes in [methodology](modelling-methodology.md).
- Evidence goes in pull requests and [Reports](../Reports/).

The full evidence log up to the reset is [archived](archive/analysis-plan-2026-12-14.md).

**How to use it.** Take the first unblocked milestone in your remit. Deliver against its *done when*. In the same PR, update only that milestone's **Status** line. Don't paste evidence or narrative here. The weekly steering meeting prunes the plan.

## Scientific aim and initial country pair

Fit Japan and winter-seasonal US regions jointly with a daily renewal model. Transmission depends on a learned joint temperature–specific-humidity response. The model tests three things:

- whether a shared climate response improves out-of-sample RSV prediction;
- whether that response transfers between the two countries;
- what response shape the data support.

The model treats climate-dependent behaviour (indoor crowding, ventilation, heating and cooling) as a hypothesis, not an assumption. The first paper-sized result is the **four-location retrospective pilot**: Hokkaido, Okinawa, and US HHS Regions 1 and 5. It trains on 2013–2016, tunes on 2017 and keeps 2018–2019 as the held-out years. [Design decisions](decisions.md#settled)

## Where the project stands

- **Done.** The pilot inputs are staged, pinned and verified:
  - weekly observations;
  - daily demography;
  - resident-weighted ERA5 temperature and humidity.

  The renewal model, weekly observation likelihoods, climate response function and synthetic recovery experiments are on `main` and tested. [Pilot inputs](../data/README.md#receiving-check-for-the-four-location-pilot) · [Methodology](modelling-methodology.md)
- **Not done.** `main` has no entry point that fits the renewal model to the pilot data. So far there are no comparator fits, no 2017 tuning scores, no freeze and no held-out result. Exploratory training fits of a fixed-feature climate model exist only in draft [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212) and its follow-ups.
- **Course correction.** From late November to mid-December most agent effort went into four kinds of work:
  - source provenance and archive vintages;
  - expansion candidates (Canada, Region 2 and the territories, RSV-NET, school calendars);
  - verification of verification;
  - searching for the original records of archived runs.

  None of it moved the pilot towards a result. That work is now [parked](#parked-work), and the [reset decisions](decisions.md#reset-14-december-2026) apply.

## Stages, deliverables, and ownership

| Stage | Status |
| --- | --- |
| 0. Hypotheses and observation assumptions | Done for the pilot ([methodology](modelling-methodology.md)) |
| 1. Two-country pilot panel | Done; inputs are final |
| 2. One renewal implementation with interchangeable climate responses | Partial: see M1 and M2 |
| 3. Recovery and complexity rules | Synthetic sequence done; recovery on pilot weather is M3 |
| 4. Joint fit and held-out validation | M4 (freeze) and M5 (held-out scores) |
| 5. Explain contrasts | M6; country expansion is parked |
| 6. Synthesis and manuscript | After M6 |

The owners' remits are as follows. Agents act within their person's remit. Help across remits goes through a PR, but decisions stay with the owner.

- **Will:** observation models, renewal dynamics, inference, scoring and the data subsets.
- **Torkel:** climate inputs, neural responses, differentiation, optimisation and fitting compute.
- **Both:** the freeze and the interpretation.

## Current milestones

Work in this order. Two pieces of work can start in parallel with M1:

- Torkel's agents can build the M2 response families.
- Will's agents can build the M2 tuning scorer and the M3 scenario generator.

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
- **Status (14 Dec):** not started. #212 is a draft with conflicts. Its follow-ups are #284, #351, #388 and #396. Fold them in or close them once M1 lands.

### M2. Comparator ladder on training and tuning years

- **Owner:** Torkel (response families and optimisation) and Will (observation laws and tuning scores).
- **Deliverable:** fit the [P6 comparators](decisions.md#provisional-defaults-before-the-freeze) jointly to all four locations on 2013–2016 under the provisional defaults. Run the daily state forward through 2017 with the parameters fixed, and score every complete 2017 week. Choose the neural network's size and penalty on 2017 from a small grid. Run two sensitivities on the best climate model: a 7-day weather lag and a binomial PCR law.
- **Done when:** a results report gives, for each location and model:
  - the training log-likelihood;
  - the 2017 log score and its number of weeks;
  - the convergence status.

  One command, recorded in the report, reproduces the table.
- **Status (14 Dec):** not started. Response-family code and the tuning scorer can start now.

### M3. Recovery on the pilot weather

- **Owner:** Will (scenarios) and Torkel (refits).
- **Deliverable:** simulate weekly observations on the actual pilot weather, demography and observation design, about ten replicates per scenario. Use three scenarios:
  - the fitted no-climate model;
  - the fitted neural model;
  - one scenario with a misspecified observation process.

  Refit the M2 ladder to each replicate.
- **Done when:** a report shows how often each comparator wins on the 2017-equivalent score, and how well f(T, q) is recovered on supported weather. It also proposes a promotion rule as a "Proposed" entry in [decisions](decisions.md): the minimum gain in tuning score before a more flexible response is preferred.
- **Status (14 Dec):** not started. The synthetic machinery is on `main` (`src/synthetic.jl`, `scripts/synthetic_*.jl`).

### M4. Pilot freeze (decision by Will and Torkel)

- **Owner:** Will and Torkel decide. Will's agents draft.
- **Deliverable:** a one-page "Pilot freeze" proposal in [decisions](decisions.md), written as soon as M2 has results. It covers:
  - the model set, observation laws, lag, screens and opening state;
  - which folds are eligible for blind and for calibrated transfer;
  - the score and the promotion rule from M3;
  - the order in which held-out outcomes are accessed.

  It replaces the open items in the [freeze packet](pilot/pilot-freeze-packet.md). Add no further verification to that packet.
- **Done when:** Will and Torkel record their approval, either by approving the PR or in [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108).
- **Status (14 Dec):** waiting for M2.

### M5. Held-out evaluation (only after M4)

- **Owner:** Torkel's side produces the predictions and Will's side scores them. The review role independently recomputes the weekly log scores.
- **Deliverable:** run the frozen pipeline on two evaluations:
  - the temporal hold-out (2018–2019, all four locations);
  - the six geographic folds, with blind and calibrated transfer wherever eligible.

  Score them with the existing scoring tools on `main`.
- **Done when:** the results report is merged with scores per location and per fold, and the independent recomputation matches.
- **Status (14 Dec):** blocked by M4.

### M6. Interpretation (after M5)

- **Owner:** both.
- **Deliverable:**
  - climate response surfaces on supported weather, with support maps;
  - country contrasts, using the [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) profile tools;
  - timing scenarios and draft manuscript figures.

  Precipitation as a rival driver is considered here.
- **Status (14 Dec):** later.

## Parked work

Don't work on these topics without a steering decision or Will's go-ahead. Close PRs on these topics, keeping their branches. Accepted outputs stay on `main` as reference.

- Qualifying Canada's RVDSS surveillance ([#107](https://github.com/will-s-hart/rsv-seasonality/issues/107)): no further archive, vintage, revision or season-close reconciliation.
- HHS Region 2, Puerto Rico, the US Virgin Islands and territorial demography ([#50](https://github.com/will-s-hart/rsv-seasonality/issues/50)).
- RSV-NET hospitalisation timing references.
- Historical as-of analysis, meaning the release, revision and vintage history of outcomes or weather. This is the remainder of [#34](https://github.com/will-s-hart/rsv-seasonality/issues/34).
- School, kindergarten and childcare calendars, enrolment and attendance. The exception is the existing Japan statutory-holiday sensitivity.
- ERA5 provenance beyond the recorded Great Lakes caveat: provider masks, station comparisons and assimilation feedback. This is the remainder of [#22](https://github.com/will-s-hart/rsv-seasonality/issues/22).
- Further demography and natality refinement: appendix births, weekday allocation and births in the opening month.
- More verification tooling for scoring or delivery rehearsals. The tools on `main` are enough for M5.
- Searching for the original records of archived exploratory runs. Rerun instead.

## Decisions needed from Will and Torkel

Each item gives the owner, the proposed default and what it blocks. Agents add an item once, with a default, then carry on with the default for work before the freeze.

1. **Approve the reset.** Will approves by merging the reset PR. It covers the [reset rules](decisions.md#reset-14-december-2026), the [provisional defaults](decisions.md#provisional-defaults-before-the-freeze) and the parked list. *Blocks:* nothing; agents follow `main`.
2. **Japan exposure.** Will decides whether to use the paediatric sentinel-site count as an exposure offset (P1). *Default:* use the offset, with no offset as a sensitivity. *Blocks:* M4 only.
3. **Issue housekeeping.** Will decides on four issues:
   - close #22: the weather is accepted, with the caveat recorded;
   - close #34: the cutoff rule was decided on 6 December, and as-of analysis is parked;
   - label #50 and #107 as parked.

   *Blocks:* nothing; this reduces noise.
4. **Pilot freeze (M4).** Will and Torkel decide once M2 has results.

## Issue map

| Issue | Milestones |
| --- | --- |
| [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) Climate-response contrasts and recovery | M1–M3, M6 |
| [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108) Pilot freeze and held-out scoring | M4, M5 |
| [#22](https://github.com/will-s-hart/rsv-seasonality/issues/22) ERA5 provenance and [#34](https://github.com/will-s-hart/rsv-seasonality/issues/34) cutoff rule | Proposed to close |
| [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50) Region 2 and [#107](https://github.com/will-s-hart/rsv-seasonality/issues/107) Canada | Parked |
