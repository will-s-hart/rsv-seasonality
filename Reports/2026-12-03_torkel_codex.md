# Use HHS Regions 1 and 5 for the first joint RSV comparison

3 December 2026 · Source commit `16691273fdce65d12258aefeda42e17157585174` · [Issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

**Yes. Use Regions 1 and 5 for the primary US PCR panel and defer Region 2.** This answers Will’s geography question for the separate, shared and mixed UDE fits. All three fits can use the same regional observations and demographic definitions. Reconsider Region 2 if a comparison of training-period weather shows that it adds joint temperature and specific-humidity support relevant to Japan. That comparison requires verified weather for the candidate footprints. [Analysis plan](../notes/analysis-plan.md#scientific-aim-and-initial-country-pair) · [Method](../notes/modelling-methodology.md#us-geography-for-the-first-joint-fit)

| Primary US PCR panel | Baseline weeks | Training | Tuning | Holdout | Unassigned |
| --- | ---: | ---: | ---: | ---: | ---: |
| Each region | 365 | 208 | 52 | 103 | 2 |
| Both regions, counted as region-weeks | 730 | 416 | 104 | 206 | 4 |

I enumerated the Saturday week endings from 5 January 2013 to 28 December 2019 and assigned each Sunday–Saturday interval by both endpoints. The weeks ending 5 January 2013 and 6 January 2018 cross boundaries. Keep both in the export. These are calendar counts before additional observation screens. The source audit establishes that every PCR week has a positive test denominator. Its weekly minima were one test in Region 1 and 286 in Region 5. Retain the reported denominators and flags. Neither region’s series identifies weekly laboratory participation or patient residence. [Source audit](../notes/surveillance-audit-2013-2019.md#us-historical-nrevss) · [Cutoff replay](../notes/weekly-observations-2013-2019.md#historical-nrevss-cutoff-replay)

**Why defer Region 2?** The NREVSS label includes NJ, NY, Puerto Rico and the US Virgin Islands. The `hhs2-states` demographic preset covers only NJ and NY. Will’s territorial replay reconciled 84 of 84 Puerto Rico residence-birth months and 24 of 84 US Virgin Islands months. The other 60 months lack full residence counts. Even a complete birth series would leave the geographic mix of reported tests unknown. [Demographic presets](../scripts/build_daily_demography.jl) · [Territorial replay](https://github.com/will-s-hart/rsv-seasonality/blob/eb8fd6504da881901e7d8e3e5eaa04c1ed78608f/notes/territorial-natality-2013-2019.md)

**If Region 2 adds climate support**, compare two assumptions against its published outcome. In one, use NJ/NY demography and resident-population weather weights confined to those states. In the other, use all four jurisdictions, forming local dates separately in the Eastern and Atlantic strata. Freeze the population weights before fitting. For the full-region sensitivity, retain the verified natality months. In each incomplete year, check that the observed US Virgin Islands monthly counts are lower bounds and that births elsewhere explain the gap to the annual residence total. Allocate that residual evenly across months, then move it to the first or last month as timing sensitivities. Carry the annual population source uncertainty separately. An unreconciled annual total leaves the full-region fit pending. [Sensitivity specification](../notes/modelling-methodology.md#us-geography-for-the-first-joint-fit)

**Blockers and next action.** The current manifest still marks climate as missing. The issue #22 branch already records the gaps for Hokkaido, Okinawa and Region 1. The supplied branch and PR summaries cover territorial natality, the cutoff rule and synthetic fits. This report uses those results to select the panel. No weather or surveillance files were replayed and no empirical UDE was fitted in this run. Will can build the `hhs1` and `hhs5` demographic inputs. Torkel can verify the existing three-area ERA5 pilot specification against acquired files, then prepare Region 5’s population weights and sub-state Eastern/Central clock assignments for the wider extraction. Will or Torkel can open the review PR for issue #50 from the runner’s branch record. [Manifest](../data/analysis-inputs.toml) · [Issue #22 inventory](https://github.com/will-s-hart/rsv-seasonality/blob/752c812/Reports/2026-12-02_torkel_codex.md) · [ERA5 pilot](../notes/data-sources.md#proposed-japan-and-us-era5-acquisition-pilot)

## Publication record

Starting commit `16691273fdce65d12258aefeda42e17157585174`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-03-issue-50-us-primary-panel` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-03-issue-50-us-primary-panel?expand=1).

- Added `Reports/2026-12-03_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
