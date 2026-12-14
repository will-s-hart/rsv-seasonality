# TIGER/Line coverage of US Census blocks

4 December 2026 · Starting main `75f1bebedda06d015b350532866abe9e4b0e3193` · Branch base `295dd5b5939de790eb032c6c5634a83f22b5f8fd` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Retrieved and SHA-256 pinned all twelve 2010 Census TIGER/Line tabulation-block ZIPs for HHS Regions 1 and 5. The archives total 1,218,686,761 bytes. All ZIP member CRC checks passed. The shapefile indexes and attribute tables agree on 2,327,929 records. The native block GEOIDs matched the SF1 geographic headers exactly in each state, with zero missing, extra or duplicate keys. An intentionally incomplete state manifest failed as expected. [Source pins](../data/us-tiger2010-tabblock-sources.csv) · [Replay and coverage details](../notes/audits/us-2010-tabulation-blocks.md)

All native internal-point coordinates were present and within longitude and latitude bounds. Four points land exactly on nominal 0.25° grid edges. Their corresponding SF1 population is zero in all four cases. Torkel can now allocate the resident counts using the verified point keys and county clocks, record a deterministic boundary rule, and reconcile the cell totals to all county and clock controls. The Japan masks and continuous weather remain open. [Pinned population replay](https://github.com/will-s-hart/rsv-seasonality/pull/69) · [County clock controls](https://github.com/will-s-hart/rsv-seasonality/pull/64)

The exact archive and GEOID replay ran with Python 3.12 and PyShp 2.3.1 in an isolated target. Julia 1.11.2 setup and Git whitespace checks passed. The replay checks the archive and point-key coverage. Polygon topology and geographic allocation await separate validation.
