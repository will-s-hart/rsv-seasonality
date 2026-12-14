# Reconcile a Japan ERA5 allocation receipt

Use this optional replay format to check the population and area accounting of a delivered overlay. The allocation runner can keep its own output format and translate its receipts into these tables for replay. The checker uses the same [pinned census owner replay](japan-2010-small-area-sources.md#population-owners-for-boundary-pieces) and [resident allocation rule](../data-sources.md#allocating-the-pinned-2010-resident-counts) as the pilot.

## Replay tables

Use UTF-8 CSVs and preserve leading zeros in census keys. Report equal-area measurements in square metres and use fractional residents without integer rounding.

| Table | Required columns | Meaning |
| --- | --- | --- |
| Ownership | `boundary_key,owner_key` | One row per distinct published boundary key, including keys with several features. Use the linked numeric Table 2 key as owner. Leave the owner blank for the no-count and unlinked zero-GIS-population keys. |
| Owner-cell ledger | `owner_key,latitude,longitude,owner_area_m2,overlap_area_m2,allocated_residents` | One row per positive owner–cell land intersection. Repeat the independently measured dissolved owner area across its cells. Use cell centres on the ERA5 quarter-degree grid and longitude in [0, 360). Keep the intersections of zero-population numeric owners with zero allocated residents. A zero-population owner with zero measured area can be represented by one row with blank coordinates and all numeric values zero. |
| Positive cells | `prefecture_code,latitude,longitude,clock,allocated_residents,population_share` | One row per positive prefecture–cell total. Use `01` or `47` and clock `Asia/Tokyo`. Calculate the share as the cell's residents divided by the published prefecture total. |

The checker verifies the four e-Stat files against their SHA-256 pins before deriving the published owner assignments and counts. It checks each allocated count against the corresponding population and land-area fraction and closes area and population for every owner. It reconciles the resident totals by municipality or ward and prefecture, checks the complete set of positive cells, and reconciles cell residents and shares. The JSON records input digests, the tolerances used, coverage counts and residuals. [Published source pins](../../data/japan-2010-small-area-sources.csv)

## Run the check

Use Python with `pyshp` for the boundary DBFs. The replay used version 2.3.1. Pass explicit, finite absolute tolerances consistent with the written precision and the allocation receipt's documented numerical error. The same resident tolerance applies to both row and aggregate comparisons. The area tolerance is an acceptance limit for each owner in square metres. The signed area sums by municipality or ward and prefecture are diagnostics, and they can exceed an individual owner's tolerance through accumulation. The share tolerance is on the unit scale. The check reports the values supplied and makes no production choice about them.

```sh
python3 -B scripts/check_japan_era5_allocation.py \
  "$ESTAT_ORIGINALS" "$OWNERSHIP_CSV" "$OWNER_CELL_LEDGER" "$POSITIVE_CELLS_CSV" \
  --area-atol-m2 "$AREA_TOLERANCE_M2" \
  --residents-atol "$RESIDENT_TOLERANCE" \
  --share-atol "$SHARE_TOLERANCE"
```

Geometry review still needs the measured overlay and its coverage evidence. Check the polygons, source-to-cell intersections, offshore support and the exclusion of no-count geometries from the measured areas in the allocation runner. After the ledger reconciles, verify the pinned cell-hour weather and the local-date join with seven lag days. [Weather delivery and coverage](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Local-date check](../data-sources.md#check-the-first-daily-weather-join)
