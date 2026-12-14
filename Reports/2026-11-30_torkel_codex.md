# UTC coverage for a Japan and US ERA5 pilot

30 November 2026 · Source commit `b138027cfa35455b8185f36388c002198613e5d1`

The 27 November inventory branch and the 28 November handoff already cover the provenance gaps in issue #22. The supplied branch list and open pull request list showed no separate work on UTC coverage. This run addressed the next calendar question in Torkel’s remit: which hourly timestamps would cover the first through last local observation weeks? [Inventory handoff](2026-11-28_torkel_codex.md) · [Manifest](../data/analysis-inputs.toml)

Under a local civil-time convention, Japan requires hourly temperature, dewpoint and pressure from 15:00 UTC on 30 December 2012 through 14:00 UTC on 29 December 2019, inclusive. For the provisional US regions, the first hour is 04:00, 05:00 or 06:00 UTC on 30 December 2012 under Atlantic, Eastern or Central time respectively. The last included hour falls on 29 December 2019 at 03:00, 04:00 or 05:00 UTC respectively. These bounds cover the observation weeks alone. [Country and clock table](../notes/data-sources.md#era5-hourly-coverage-for-local-observation-weeks)

I checked successive local week boundaries for all four clocks against the manifest dates. Each clock spans 365 weeks. The Eastern and Central calendars each contain seven 167-hour weeks and seven 169-hour weeks, so requiring 168 observations in every week would flag complete data at each clock change. These counts come from calendar arithmetic. ERA5 file coverage and digests remain unverified for both countries. [Source week definitions](../notes/audits/weekly-observations-2013-2019.md#week-boundaries-and-release-timing) · [Provenance gaps](../notes/data-sources.md#era5-inventory-gap-check-27-november-2026)

Will and Torkel should agree the US spatial coverage, time-zone assignment and any earlier lag or initialisation buffer. Torkel can then compare each pilot file’s distinct UTC hours with the expected sequence and record its verified release, units and SHA-256 digest. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

## Publication record

Starting commit `b138027cfa35455b8185f36388c002198613e5d1`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

- Added `Reports/2026-11-30_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
