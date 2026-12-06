# US Census 2010 tabulation-block coverage

The Census Bureau's 2010 TIGER/Line tabulation-block archives cover all twelve states in HHS Regions 1 and 5. The [source manifest](../data/us-tiger2010-tabblock-sources.csv) pins the complete public-domain ZIPs retrieved on 4 December 2026. All twelve ZIP checks passed, and their shape indexes and attribute tables agree on 2,327,929 records. [Census archive](https://www2.census.gov/geo/tiger/TIGER2010/TABBLOCK/2010/) · [TIGER/Line release documentation](https://www.census.gov/geographies/mapping-files/time-series/geo/tiger-line-file.2010.html)

The attribute tables have one 15-digit `GEOID10` per block. It agrees with the concatenated state, county, tract and block fields. The replay compared the exact key sets to the Census 2010 SF1 geographic headers at summary level 101 and geographic component 00. Every state has zero missing, extra or duplicate keys. All native `INTPTLAT10` and `INTPTLON10` fields parse as decimal degrees in range. The separate population audit verifies `POP100` against `P001001` and county totals. [SF1 source manifest at the reviewed head](https://github.com/will-s-hart/rsv-seasonality/blob/4c1dc4ed3766daed2cfc50fbfa6d33d28b4f551e/data/us-sf1-2010-sources.csv) · [Population replay in PR #69](https://github.com/will-s-hart/rsv-seasonality/pull/69)

Download the files in both source manifests to separate ignored directories. Use Python 3.11 or later and the optional PyShp reader. The third argument points to the pinned SF1 manifest.

```sh
python -m pip install 'pyshp==2.3.1'
python -B scripts/check_us_tiger_blocks.py "$TIGER_ARCHIVES" "$SF1_ARCHIVES" "$SF1_SOURCES"
```

## Retained cells and county reconciliation

The allocation uses the published TIGER internal-point latitude and longitude, in their native NAD83 angular coordinates, on ERA5 centres spaced at 0.25°. A block counts once in the cell containing its point. West and south edges are inclusive, and east and north edges are exclusive. The calculation uses the full published decimal coordinates. Four points lie on exact nominal edges and their population is zero. For a coordinate perturbation of up to 0.00001° on each axis, cells can change only for blocks within that distance of an edge. This envelope contains 34 populated blocks with 3,001 residents in Region 1 and 191 populated blocks with 5,928 residents in Region 5. It describes numerical sensitivity to the grid convention. [TIGER/Line documentation](https://www.census.gov/geographies/mapping-files/time-series/geo/tiger-line-file.2010.html) · [ERA5 grid and pilot](../data/pilots/era5/)

Carry the five-digit county code from the 15-digit GEOID into the allocation and re-sum the cell contributions by county. All 591 counts match the independent county controls exactly. Sum by region and clock only after reconciliation. The [retained input table](../data/pilots/us-era5-cells/retained-cells.csv) holds 356 Region 1 cells and 1,766 Region 5 cell–clock rows across 1,727 unique cells. Both Region 5 clocks contribute positive residents in 39 cells. An independent calculation parsed the original DBF byte records and read SF1 segment 01, and reproduced all 2,122 rows and their integer counts. [County controls](https://github.com/will-s-hart/rsv-seasonality/blob/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls/counties.csv)

```sh
python -B scripts/check_us_tiger_blocks.py "$TIGER_ARCHIVES" "$SF1_ARCHIVES" "$SF1_SOURCES" \
  --county-controls "$COUNTY_CLOCK_CONTROLS" --cells /tmp/us-era5-retained-cells.csv
cmp /tmp/us-era5-retained-cells.csv data/pilots/us-era5-cells/retained-cells.csv
(cd data/pilots/us-era5-cells && sha256sum -c SHA256SUMS)
```

The county crosswalk must match its pinned bytes. The optional path reads the same SF1 geographic-header counts that were independently verified against segment 01. Torkel can use the retained rows for the continuous request and check local-day coverage before producing resident-exposure summaries. Will can then verify the joins and denominators on the retrospective panel. [Extraction proposal](data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

The same public ERA5 snapshot used for the pilot, `VKGPX45BPEQJMVZZXZEG`, opened anonymously on this runner. Its coordinate axes contain every retained US row and its time axis exactly matches the 61,488 consecutive hours for each of the three proposed clocks. The first and last planned hours returned finite temperature, dewpoint and pressure at two locations per US region–clock stratum and one representative cell per Japan prefecture. The temporal chunks group 8,736 hours and 12 × 12 grid cells. These checks verify the axes and 30 sampled field values. Full field coverage still needs a replay across all retained cells and hours. [Pinned pilot archive](../data/pilots/era5/) · [Public Earthmover archive](https://registry.opendata.aws/earthmover-era5/)
