# Analysis plan

Stable plan, reset 14 December 2026. It defines the milestones, who owns them and what we are not doing. Keep it under 15 KB (CI checks).

- **Live status** is in each milestone's tracking issue ([all tracking issues](https://github.com/will-s-hart/rsv-seasonality/issues/?q=is%3Aopen+label%3Atracking)). The review role updates it when a PR merges.
- **Current results** are in [results](results.md).
- **Settled choices and proposals** are in [decisions](decisions.md).
- **Scientific design** is in [methodology](modelling-methodology.md).

The evidence log up to the reset is [archived](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/archive/analysis-plan-2026-12-14.md).

**How to use it.** Take the first item in the [queue](#queue) that is unblocked, on your side and not already taken. When there is none, end the run. Research PRs don't edit this file. Only Will or the steering meeting changes a milestone's definition. The mid-week drift check may also change the order and stop points, and add to the parked list, until the next meeting confirms or reverts it.

## Scientific aim and initial country pair

Fit Japan and winter-seasonal US regions jointly with a daily renewal model. Transmission depends on a learned joint temperature–specific-humidity response. The pilot asks three questions:

1. Does a shared climate response improve out-of-sample RSV prediction?
2. Does that response transfer between the two countries?
3. What response shape do the data support?

The model treats climate-dependent behaviour (indoor crowding, ventilation, heating and cooling) as a hypothesis, not an assumption. The first paper-sized result is the **four-location retrospective pilot**: Hokkaido, Okinawa, and US HHS Regions 1 and 5. It trains on 2013–2016, tunes on 2017 and held out 2018–2019 for M5. [Design decisions](decisions.md#settled)

## Stages, deliverables, and ownership

| Stage | Covered by |
| --- | --- |
| 0. Hypotheses and observation assumptions | Done for the pilot ([methodology](modelling-methodology.md)) |
| 1. Two-country pilot panel | Done; inputs are final |
| 2. One renewal implementation with interchangeable climate responses | M1, M2 |
| 3. Recovery and complexity rules | Synthetic sequence done ([records](synthetic/)); M3 on the pilot weather |
| 4. Joint fit and held-out validation | M4 (freeze) and M5 (held-out scores) |
| 5. Explain contrasts | M6, and the checks in M7; expansion is parked |
| 6. Synthesis and manuscript | M8 |

The owners' remits are as follows. Agents act within their person's remit. Help across remits goes through a PR, and open questions go through the [decision pipeline](../WORKFLOWS.md#decisions).

- **Will:** observation models, renewal dynamics, inference, scoring and the data subsets.
- **Torkel:** climate inputs, neural responses, differentiation, optimisation and fitting compute.
- **Both:** a freeze, the interpretation and the manuscript.

## Finished milestones

| Milestone | Outcome | Tracking |
| --- | --- | --- |
| <a id="m1-fitting-pipeline-on-main"></a>**M1** Fitting pipeline | One documented command fits a named variant and writes a run record | [#423](https://github.com/will-s-hart/rsv-seasonality/issues/423) |
| <a id="m2-comparator-ladder-on-training-and-tuning-years"></a>**M2** Comparator ladder | Harmonics, linear weather and neural responses fitted on 2013–2016 and scored on 2017 | [#424](https://github.com/will-s-hart/rsv-seasonality/issues/424) |
| <a id="m3-recovery-on-the-pilot-weather"></a>**M3** Recovery on the pilot weather | Null and positive-control tests, and the neural promotion rule | [#425](https://github.com/will-s-hart/rsv-seasonality/issues/425) |
| <a id="m4-pilot-freeze-decision-by-will-and-torkel"></a>**M4** Pilot freeze | The [freeze](decisions.md#pilot-freeze), tagged `pilot-freeze` | [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108) |
| <a id="m5-held-out-evaluation-only-after-m4"></a>**M5** Held-out evaluation | The registered 2018–2019 scores, independently recomputed ([report](../reports/2026-12-22_will_m5_held_out_evaluation.md)) | [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426) |
| <a id="m6-interpretation-after-m5"></a>**M6** Interpretation | Response surfaces, country contrasts, timing scenario, rainfall comparison and [draft figures](pilot/pilot-manuscript-figures.md) | [#427](https://github.com/will-s-hart/rsv-seasonality/issues/427) |

## Current milestones

M7 and M8 run in parallel. Take the first item in the [queue](#queue) that is unblocked, in your remit and not already taken.

### M7. Checks behind the paper's claims

- **Owner:** Will. Torkel's side makes the slope table in C5.
- **Deliverable:** seven checks of what the M5 result can support, exactly as [specified](pilot/pilot-manuscript-checks.md). They fit on 2013–2016 and score 2017. Only C3 and C4 use 2018–2019, within [D14](decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026). The frozen fits, scores and class don't change.
- **Done when:**
  1. C1: the harmonic reference is refitted with a lower floor and pooled starts, with bounds flagged in run records.
  2. C2: the four calendar baselines are scored on 2017.
  3. C3: the block-resampling table for the held-out differences is on `main`.
  4. C4: coverage and widths of the frozen forecasts are reported.
  5. C5: the slope table and the profile region are on `main`.
  6. C6: the slopes borrowed from the other country are scored on 2017.
  7. C7: [results](results.md) reads each check against its "weakens" line.
- **Stop point:** the PRs the specification lists. Another arm, variant or check needs a steering vote.
- **Tracking:** [#626](https://github.com/will-s-hart/rsv-seasonality/issues/626)

### M8. Pilot manuscript draft

- **Owner:** both. Will's side drafts and integrates. Torkel's side drafts the model and inference methods, and the response shape.
- **Deliverable:** a complete draft that agents can finish without choosing a venue or authors.
- **Headline:** "In the 2018–2019 temporal hold-out, a shared two-slope weather model outpredicted the frozen location-specific harmonic reference." Don't write that climate drives RSV or that a shared response is confirmed. Quote the registered class as registered. "Shared" describes prediction, not equal responses: country-specific slopes fit training better.
- **Done when:**
  1. `manuscript/` holds one Markdown file per section: introduction, data and observation, model and inference, results, response shape, discussion and limitations, supplement, abstract. The supplement holds only existing figures and tables, and M7's.
  2. The five main figures are committed in `manuscript/figures/` and cited.
  3. `manuscript/numbers.md` lists every number the abstract and results quote, with its source, and one review has matched each.
  4. The text answers the pilot's three questions. It gives the common-dispersion and seasonal-profile results beside the primary ones, in the abstract too, and the calendar baselines, labelled 2017. It discloses the bound, the fold-fit shortfall and the humidity slope's dependence on Okinawa, and reports every M7 check, including any that weakens the claim.
  5. The review role's cold read, from `manuscript/` alone, is done, and each must-fix point is fixed or, after two rounds, listed for Will and Torkel.
  6. The draft is with Will and Torkel, with the questions only they can answer: venue, authorship and whether to extend to new locations. Agents then stop.
- **How to write it:** the outline PR goes first, alone (outline, claims list, `numbers.md`). Then one worker per section file, touching nothing else in `manuscript/`; list any number you add in the PR description. One integrator run at the end adds M7 results to sections drafted before them, and edits the abstract, `numbers.md` and cross-references. No build system, number-checking script or CI.
- **Tracking:** [#627](https://github.com/will-s-hart/rsv-seasonality/issues/627)

### Queue

One PR each. "After" means merged on `main`.

| Order | Will's side | After |
| --- | --- | --- |
| 1 | M8 outline, claims list and `numbers.md` | — |
| 2 | C1 first PR: floor option and bound flags | — |
| 3 | C3 block resampling | — |
| 4 | C2 baselines (start with arm a) | C1 first PR, for arms b–d |
| 5 | C4 calibration | — |
| 6 | C5 profile region | — |
| 7 | C1 second PR: harmonic refits | C1 first PR |
| 8 | Data and observation; introduction (one PR each) | outline |
| 9 | Supplement and the five figures | outline |
| 10 | Results | C1–C3 |
| 11 | C6 borrowed slopes | C1, C2 |
| 12 | Rainfall follow-up, only if C1 triggers it | C1 |
| 13 | C7 reading, then discussion | C1–C6 |
| 14 | Integration, with the abstract. The review role's cold read follows, then one PR for its must-fix points | everything above |

| Order | Torkel's side, from committed files | After |
| --- | --- | --- |
| 1 | C5 slope table | — |
| 2 | Model and inference methods | outline |
| 3 | Response shape, citing merged results only | C5, outline |

## Parked work

Don't work on these topics without a steering decision or a request from Will or Torkel. Close PRs on these topics, keeping their branches. Earlier outputs on these topics are at the [archive tag](archive.md).

- **Anything beyond the M7 specification:** sensitivities of the country contrast or of the 2017 ranking, rainfall variants, new synthetic nulls or benchmarks, neural band and cell profiles, and replays of merged results.
- **New figures,** other than M7's tables and plots. The manuscript uses the five main figures and the supplement figures already on `main`.
- **Uses of 2018–2019 outcomes** outside [D14](decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026).
- **New locations or countries.** Whether to extend the pilot goes to Will and Torkel with the draft. This covers Canada's RVDSS surveillance ([#107](https://github.com/will-s-hart/rsv-seasonality/issues/107)), and HHS Region 2, Puerto Rico, the US Virgin Islands and territorial demography ([#50](https://github.com/will-s-hart/rsv-seasonality/issues/50)).
- RSV-NET hospitalisation timing references.
- Historical as-of analysis: the release, revision and vintage history of outcomes or weather ([#34](https://github.com/will-s-hart/rsv-seasonality/issues/34)).
- School, kindergarten and childcare calendars, enrolment and attendance, except the existing Japan statutory-holiday sensitivity.
- ERA5 provenance beyond the recorded Great Lakes caveat: provider masks, station comparisons and assimilation feedback ([#22](https://github.com/will-s-hart/rsv-seasonality/issues/22)).
- Further demography and natality refinement: appendix births, weekday allocation and births in the opening month.
- Verification tooling for scoring or delivery.
- Moving the fitting code into a module. Reconsider it if the pilot is extended.
- Searching for the original records of archived exploratory runs. Rerun instead.

## Issue map

| Issue | Role |
| --- | --- |
| M1–M8 tracking issues (label `tracking`), linked above | Live status and the *done when* checklist |
| [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) Climate-response contrasts | Answered in M6 and C5; closes with C5 |
| [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50) Region 2, [#107](https://github.com/will-s-hart/rsv-seasonality/issues/107) Canada | Parked (label `parked`) |

Open decisions are the "Proposed" entries in [decisions](decisions.md#proposed), and `needs-decision` marks a PR or issue that waits on one. Steering decides them or escalates them to Will and Torkel in the `owner-decision` issue ([pipeline](../WORKFLOWS.md#decisions)). Labels and milestones are described in [WORKFLOWS.md](../WORKFLOWS.md#labels-and-milestones).
