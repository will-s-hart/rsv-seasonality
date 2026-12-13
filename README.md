# RSV seasonality

Research project with Will and Torkel Loman on the relationship between climate and respiratory syncytial virus (RSV) transmission, using renewal equation models with a neural climate component in Julia.

The initial analysis will jointly model Japan and winter-dominant regions of the United States, using accessible historical surveillance data. A central hypothesis is that climate-dependent behaviour changes indoor exposure, contacts, and ventilation in both cold and hot/humid conditions. The neural component will represent the joint temperature–humidity response, including such behavioural pathways. We will test transfer across countries while accounting for susceptibility, local context, and observation processes, and retain a design that can expand to more countries. Canada is a promising alternative or additional comparator; the UK is optional.

## Planning notes

- [Literature review](notes/literature-review.md)
- [Data sources and feasibility](notes/data-sources.md)
- [Weekly RSV observation export for Japan and the US](notes/weekly-observations-2013-2019.md)
- [Tentative modelling methodology](notes/modelling-methodology.md)
- [Synthetic two-country renewal check](notes/synthetic-two-country-renewal.md)
- [Analysis plan and Will/Torkel responsibilities](notes/analysis-plan.md)
- [UDE types considered for integrating several datasets](notes/ude-types-considered.md)
- [Introduction to UDEs and fitting unknown functions](notes/introduction-to-udes.pdf) (source: `notes/introduction-to-udes.tex`)

These are provisional research notes. The reusable pilot subsets support ingestion and source checks. The pilot receipts verify the staged four-location panel and measured weather join and reconcile the exposure on common evaluation weeks. [Reusable pilot subsets](data/README.md#reusable-pilot-subsets) · [Pilot release receipt index](data/README.md#pilot-release-receipt-index)

Synthetic fits have tested the implementation. An independent receiving check recomputed selected weekly scores from archived exploratory fits to the measured training panel. Verification against the original producing runs, the joint input and methods freeze, and independent final held-out scoring are pending. [Archived training profile check](Reports/2026-12-13_will_pilot_opening_score_comparison.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Julia setup

The package targets Julia 1.10 or later and currently has no external dependencies. It has been checked locally on Julia 1.11.2.

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
```

`src/RSVSeasonality.jl` is the package entry point. See the [aggregate observation interface](notes/modelling-methodology.md#aggregate-observation-interface) for the likelihood API and the [daily renewal implementation](notes/modelling-methodology.md#daily-renewal-implementation) for the dynamics and observation link. Run the synthetic two-country experiment (about three minutes; `--quick` for a coarse check) with:

```sh
julia --startup-file=no --project=. scripts/synthetic_two_country.jl
```

`scripts/build_daily_demography.jl` converts the processed annual population and monthly natality CSVs into the daily population and births the renewal model takes. See the script header for its arguments.

Use `scripts/stage_first_panel.py` to build the weekly observations and daily demography for the four-location pilot from pinned surveillance files and the committed demography subset. [Pilot decisions and run command](notes/modelling-methodology.md#first-pilot-inputs)

Add dependencies and substantive modelling code as the design becomes concrete. Commit the generated `Manifest.toml` when establishing the first analysis environment; retain exact versions and random seeds for reported results.

## Layout

| Path | Purpose |
| --- | --- |
| `notes/` | Consolidated evidence, methodological decisions, and analysis plan |
| [Reports/](Reports/) | Dated research progress reports, evidence, blockers, and next actions |
| `src/` | Reusable Julia model, observation, and inference components |
| `scripts/` | Reproducible command-line entry points |
| `data/` | Data conventions, source manifests and reusable pilot subsets. Full source and processed datasets are kept locally. |
| `results/` | Local generated figures, tables, and fitted objects, excluded from Git |
| `.github/workflows/` | Julia package-loading smoke check and synthetic Julia and Python fixtures |

Reports on unmerged `torkel/` branches are available before they appear on `main`. On GitHub, find the relevant branch in the branch list or its pull request, select that branch, and open `Reports/`.

The [repository workflow](WORKFLOWS.md) covers report publication, pull requests, and review. The [scheduled Codex checklist](notes/scheduled-runs.md) describes what each run checks, delivers, and verifies.

For each downloaded dataset, record provenance, access date, source version, licence, units, and a checksum before using it. Data redistribution remains subject to the original provider's terms; the repository licence covers original project material only.
