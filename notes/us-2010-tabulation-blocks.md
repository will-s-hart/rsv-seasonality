# US Census 2010 tabulation-block coverage

The Census Bureau's 2010 TIGER/Line tabulation-block archives cover all twelve states in HHS Regions 1 and 5. The [source manifest](../data/us-tiger2010-tabblock-sources.csv) pins the complete public-domain ZIPs retrieved on 4 December 2026. All twelve ZIP checks passed, and their shape indexes and attribute tables agree on 2,327,929 records. [Census archive](https://www2.census.gov/geo/tiger/TIGER2010/TABBLOCK/2010/) · [TIGER/Line release documentation](https://www.census.gov/geographies/mapping-files/time-series/geo/tiger-line-file.2010.html)

The attribute tables have one 15-digit `GEOID10` per block. It agrees with the concatenated state, county, tract and block fields. The replay compared the exact key sets to the Census 2010 SF1 geographic headers at summary level 101 and geographic component 00. Every state has zero missing, extra or duplicate keys. All native `INTPTLAT10` and `INTPTLON10` fields parse as decimal degrees in range. The separate population audit verifies `POP100` against `P001001` and county totals. [SF1 source manifest at the reviewed head](https://github.com/will-s-hart/rsv-seasonality/blob/4c1dc4ed3766daed2cfc50fbfa6d33d28b4f551e/data/us-sf1-2010-sources.csv) · [Population replay in PR #69](https://github.com/will-s-hart/rsv-seasonality/pull/69)

Four internal points lie exactly on an edge of the nominal 0.25° grid. Three have latitude edges and one a longitude edge, measured by an absolute coordinate remainder of 0.125° modulo 0.25°. Their SF1 populations are all zero. A deterministic edge rule should still be recorded with the spatial weights. Torkel can use the verified keys and internal points to build the cell–clock pairs and reconcile allocated residents to every county control and each clock total. Polygon topology, cell allocations and continuous weather coverage remain outside this check. [Integration proposal](data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Download the files in both source manifests to separate ignored directories. Use Python 3.11 or later and the optional PyShp reader. The third argument points to the pinned SF1 manifest.

```sh
python -m pip install 'pyshp==2.3.1'
python -B scripts/check_us_tiger_blocks.py "$TIGER_ARCHIVES" "$SF1_ARCHIVES" "$SF1_SOURCES"
```
