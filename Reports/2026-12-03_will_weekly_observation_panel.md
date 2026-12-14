# Staged Japan–US weekly observations

3 December 2026 · Starting main `16691273fdce65d12258aefeda42e17157585174`

The weekly exporter now stages all 47 candidate Japan prefectures and historical PCR observations from HHS Regions 1 and 5. The staged CSV has 17,885 unique rows and preserves each source value, denominator, flag and inclusive local week. It records the primary complete-interval assignment and the source-label sensitivity. All 98 crossing rows remain available with a blank primary assignment and a named boundary. [Run command and coverage](../notes/audits/weekly-observations-2013-2019.md#stage-the-retrospective-observation-panel) · [Split agreement](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7345166618) · [Geography agreement](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792).

Japan contributes 9,729 training, 2,444 tuning and 4,888 holdout observations. Each US region contributes 208 training, 52 tuning and 103 holdout observations. Every row has a positive denominator. The Region 1 series includes 36 training weeks with fewer than 100 tests, including a one-test week. Both US series retain two native flags apiece. Denominators describe designated paediatric sites in Japan and reported method-specific tests in the US. [Source definitions and denominator limits](../notes/audits/weekly-observations-2013-2019.md#columns).

## Verification

- Replayed the source audit on the preserved official bytes. All 28 Japan workbook pins and the CDC CSV pin matched. A separate calendar calculation verified unique keys, uninterrupted seven-day grids and both assignments across all 49 series. A direct CDC CSV comparison matched counts, tests and flags on all 730 staged US rows. [Source pins](../scripts/surveillance_sources.sha256).
- The panel written to a file matched the stdout replay byte for byte. Its SHA-256 is `f03305078392172f1935553942d366bce0fad949d418b3a02548102c430805d6`. The default 24,455-row export matched the starting implementation byte for byte. Generated tables stay outside Git.
- All 135 Python fixtures passed, including a CLI fixture for panel preservation, split columns and four boundary dates. Julia 1.11.2 setup and all 18 Julia test sets passed using the installed binary outside `PATH` and a writable temporary depot.

Will and Torkel still need to reserve geographic folds and confirm the Japanese analysis geography. Will owns daily demographics and the reporting and likelihood sensitivities. Torkel owns verified weather, local clock strata and spatial weights. Historical release-time availability remains unresolved. [Analysis plan](../notes/analysis-plan.md).
