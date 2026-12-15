# RSV seasonality

A research project by Will Hart and Torkel Loman on how climate relates to respiratory syncytial virus (RSV) transmission. It uses daily renewal-equation models with a learned (neural) temperature–humidity response, written in Julia.

The first analysis models Japan and winter-seasonal regions of the United States jointly, using historical surveillance data that are publicly accessible. A central hypothesis is that climate-dependent behaviour (indoor time, crowding, ventilation, heating and cooling) amplifies transmission in both cold and hot, humid conditions. The model learns a joint temperature–humidity response and allows limited local adaptation. It tests prediction and transfer between the two countries, accounting for susceptibility, local context and the observation process. The design can later extend to more countries.

## Status

The four-location retrospective pilot covers Hokkaido, Okinawa, and US HHS Regions 1 and 5. Its inputs are staged, pinned and verified. The renewal model, weekly observation likelihoods and climate response are implemented and tested on synthetic data. Next come four steps:

1. a fitting pipeline on `main`;
2. comparator fits on the training (2013–2016) and tuning (2017) years;
3. a joint freeze;
4. scoring on the held-out years (2018–2019).

[Analysis plan](notes/analysis-plan.md) · [Decisions](notes/decisions.md)

## Documentation

| Document | Contents |
| --- | --- |
| [Analysis plan](notes/analysis-plan.md) | Milestones, owners, parked work and open decisions |
| [Decisions](notes/decisions.md) | Settled choices and pre-freeze defaults |
| [Modelling methodology](notes/modelling-methodology.md) | Hypothesis, renewal model, observation links, comparators and transfer protocol |
| [Literature review](notes/literature-review.md) | Evidence on climate, behaviour and RSV |
| [Data sources](notes/data-sources.md) | Acquisition and weather staging |
| [Notes index](notes/README.md) | Audit, pilot-design and synthetic-experiment records |
| [UDE types considered](notes/ude-types-considered.md) | Background on universal differential equations |
| [Introduction to UDEs](notes/introduction-to-udes.pdf) | Background PDF; source in `notes/introduction-to-udes.tex` |
| [AGENTS.md](AGENTS.md) | Instructions for coding agents |
| [WORKFLOWS.md](WORKFLOWS.md) | Branches, review and handoffs |
| [Scheduled runs](notes/scheduled-runs.md) | Scheduled agent roles |

## Julia setup

The [pilot profile environment](environments/pilot-profile/README.md) pins the fitting dependencies separately from the dependency-free package and documents measured-weather training runs.

The package targets Julia 1.10 or later, has no external dependencies, and has been checked on Julia 1.11.2.

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
```

The package entry point is `src/RSVSeasonality.jl`. The methodology documents the [observation interface](notes/modelling-methodology.md#aggregate-observation-interface) and the [daily renewal implementation](notes/modelling-methodology.md#daily-renewal-implementation). The synthetic two-country experiment takes about three minutes; add `--quick` for a coarse check:

```sh
julia --startup-file=no --project=. scripts/synthetic_two_country.jl
```

To build the four-location pilot bundle from the pinned surveillance files and the committed demography subset, use `python/stage_first_panel.py` ([pilot inputs](notes/modelling-methodology.md#first-pilot-inputs)). The [scripts index](scripts/README.md) lists the other entry points.

Fitting dependencies, such as an optimiser and automatic differentiation, go in a separate pinned environment under `environments/`. The package itself stays dependency-free. Record exact versions and random seeds for every reported result ([results conventions](results/README.md)).

## Layout

| Path | Purpose |
| --- | --- |
| `src/` | Reusable Julia model, observation and climate-response components |
| [scripts/](scripts/README.md) | Julia entry points: fitting, scoring, recovery and diagnostics |
| [python/](python/README.md) | Input staging and the independent M5 score check, with their tests |
| `test/` | Julia tests |
| `notes/` | Plan, decisions, methodology and reference records |
| [Reports/](Reports/) | Dated steering reports, Torkel's handoffs and results worth keeping |
| `data/` | Data conventions, source manifests and small redistributable subsets. Full datasets stay local. |
| `environments/` | Pinned fitting environments, separate from the dependency-free package |
| `results/` | Generated outputs, excluded from Git |
| `.agents/skills/` | Skills for the scheduled agent roles |
| `.github/workflows/` | CI: Julia package and tests, Python fixtures |

Reports from Torkel's agents arrive on unmerged `torkel/` branches before they reach `main`.

For each downloaded dataset, record its provenance, access date, source version, licence, units and checksum before using it. The original provider's terms still govern redistribution of the data. The repository licence covers only original project material.
