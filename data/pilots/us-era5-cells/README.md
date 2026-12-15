# US resident cells and clocks for the first ERA5 extraction

[`retained-cells.csv`](retained-cells.csv) gives one row per HHS region, ERA5 cell centre and civil clock with positive allocated 2010 residents. Latitude and longitude are degrees north and signed degrees east, on 0.25° centres. The weight for a row is `allocated_residents / region_residents`. In a cell with residents in two clocks, use both rows for their separate local days. A provider request can retrieve that cell's weather once and reuse it for both clocks. [Coverage and date conventions](../../../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

| HHS region | Clock | Positive cell–clock rows | Residents |
| --- | --- | ---: | ---: |
| 1 | America/New_York | 356 | 14,444,865 |
| 5 | America/Chicago | 1,082 | 25,081,979 |
| 5 | America/New_York | 684 | 26,643,510 |

Region 1 spans 41.00–47.50°N and −73.75–−67.00°E. Region 5 spans 37.00–49.25°N and −97.25–−80.50°E, with 1,727 distinct cells and 39 shared by both clocks. Convert signed longitude to the provider's range when required. [Allocation replay and provenance](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/us-2010-tabulation-blocks.md#retained-cells-and-county-reconciliation)

The table uses the Census Bureau's public-domain 2010 SF1 and TIGER/Line files. The project selected the blocks, applied the published county and clock crosswalk, and summed each region's residents by grid centre and clock. These fixed resident weights represent the region's population distribution. Historical NREVSS laboratory catchment weights remain unknown. [Census reuse policy](https://www.census.gov/about/policies/citation.html) · [County clock and population controls](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls)
