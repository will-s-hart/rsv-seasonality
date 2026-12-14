# Which hourly precipitation totals belong to a reporting week?

1 December 2026 · Source commit `8cb3ae5f7849ea792138931cc74e2827e5a7c133`

The task was to specify the retrieval window if the Japan and US pilots include precipitation. Issue #22 already has a public provenance gap table. The supplied manifest still lists climate as missing for both countries. The November reports cover the inventory and instantaneous weather fields. The two listed open pull requests cover renewal dynamics and demography. [Inventory gaps](../notes/data-sources.md#era5-inventory-gap-check-27-november-2026) · [Manifest](../data/analysis-inputs.toml) · [30 November report](2026-11-30_torkel_codex.md)

For a one-hour total labelled by its ending time, the timestamp at the start of a local week belongs to the previous week. Include the timestamp at the following local midnight that closes the week. Japan’s final Sunday illustrates the retrieval consequence. The instantaneous series ends at 14:00 UTC on 29 December 2019, but the precipitation total for that last hour is labelled 15:00 UTC. The source note gives both endpoints for Japan and the three candidate US clocks. [Hourly precipitation bounds](../notes/data-sources.md#hourly-precipitation-at-reporting-week-boundaries)

I checked all four rows against the published UTC boundaries. Each precipitation series starts one hour after the opening boundary, ends at the closing boundary and has 61,320 expected hourly labels before any lag buffer. This calendar calculation uses no observed weather values. Acquired releases, native variable metadata, actual hourly coverage and verified SHA-256 digests remain undocumented for both countries. [Instantaneous bounds](../notes/data-sources.md#era5-hourly-coverage-for-local-observation-weeks) · [Manifest](../data/analysis-inputs.toml)

Will and Torkel should decide whether to include precipitation and agree the US clock assignments and lag buffer. Torkel can then check the product, units, accumulation interval and timestamp convention against each pilot file, check for missing or duplicate hours, and publish the verified coverage and digest. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

## Publication record

Starting commit `8cb3ae5f7849ea792138931cc74e2827e5a7c133`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

- Added `Reports/2026-12-01_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
