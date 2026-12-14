# Scope for the first Japan and US ERA5 extraction

2 December 2026 · Starting commit `60a2ad06d08ec9ccb63e23538478a8ea0636d3ed`

Will proposes Hokkaido, Okinawa and HHS Region 1 for an ingestion check using hourly temperature, dewpoint and surface pressure. Region 1 uses one clock and exercises both US clock changes. The three sample weeks include the opening week in December 2012. The source note records request boxes, exact UTC windows and the file checks for Torkel. [Pilot specification](../notes/data-sources.md#proposed-japan-and-us-era5-acquisition-pilot)

I replayed the source week labels and generated each expected UTC sequence with Python `zoneinfo`. Japan needs 168 hours in each sample week. Region 1 needs 168, 167 and 169 hours, and the repeated autumn hour maps to two distinct UTC timestamps. This checks calendar arithmetic. ERA5 file coverage and digests for both countries are still pending. [Audited input manifest](../data/analysis-inputs.toml)

Torkel can check existing holdings or retrieve the samples and record the verified receipts in issue #22. Before the full draw, both owners need to settle the empirical geography and weighting, precipitation, and the start and lag for model weather. [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)
