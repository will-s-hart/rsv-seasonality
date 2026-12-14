# Pilot input manifest readiness

6 December 2026 · Started from GitHub main `a58f0fe178457264d44c312d1c020cb2fb38b098`.

The public inventory now records the agreed four-location pilot and the four single-location folds plus two directional country transfers. It also identifies the decision on the first continuous weather request, which has a pinned source snapshot, three hourly fields and seven local lag days. HHS Region 2 remains deferred. The analysis-wide freeze is still pending. [Input manifest](../data/analysis-inputs.toml) · [Pilot fold methods](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [ERA5 request](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

The inventory replay found identical records for all 79 original epidemiological artifacts, including their paths, pins and available metadata. Three readiness entries changed. All eight input-validator fixtures passed. The three committed ERA5 checksums and four committed demography checksums matched. The 29 surveillance originals matched their pins. The original natality and population receipt validation uses the documented department run. Its private originals were unavailable in this runner. [Source validation](../notes/archive/analysis-plan-2026-12-14.md#audited-analysis-input-manifest)

Torkel can publish the Japanese cell allocation and continuous resident-weighted weather. Will can join the pinned observation and demographic dates and verify their coverage, then both can freeze source versions, the retained geographic reserve and observation assumptions. The target reporting scale for blind transfer remains open. [ERA5 allocation handoff](../Reports/2026-12-05_3_torkel_codex.md)
