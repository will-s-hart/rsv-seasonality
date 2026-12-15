# Japan resident cell reference for ERA5

`positive_cells.csv` supplies a measured reference for the Japan weather allocation in [issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22). Use it to compare a receiving run's overlay. The daily weather delivery and the final input choice remain subject to review.

The project produced the table from Japan's 2010 Population Census Table 2 and matching JGD2000 town and aza boundaries from the Portal Site of Official Statistics of Japan, e-Stat. The project joined the published owner links, dissolved the polygons, measured land intersections with ERA5 cells and summed fractional residents by grid cell. [Four input pins](../../japan-2010-small-area-sources.csv) · [Published ownership reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/japan-2010-small-area-sources.md#population-owners-for-boundary-pieces) · [e-Stat terms](https://www.e-stat.go.jp/en/terms-of-use) · [GIS terms](https://www.e-stat.go.jp/gis-terms)

| Prefecture | Positive cells | Published resident control | Latitude range | Longitude range |
| --- | ---: | ---: | --- | --- |
| Hokkaido `01` | 202 | 5,506,419 | 41.50–45.50°N | 139.50–145.75°E |
| Okinawa `47` | 33 | 1,392,818 | 24.00–27.00°N | 123.00–131.25°E |

Both series use `Asia/Tokyo`. `latitude` and `longitude` are the WGS84 quarter-degree cell centres. `allocated_residents` preserves fractional residents and `population_share` divides that field by the published prefecture total. These are resident geometry weights. Matching a sentinel catchment to them requires separate observation evidence. [Weather allocation method](../../../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

## Rebuild

Use the pinned originals with GDAL Python bindings and PyShp. This run used GDAL 3.10.3, GEOS 3.13.1 and PyShp 2.3.1. Treat no-count pieces and the unlinked zero-population Okinawa features as coverage controls. Dissolve the population-bearing polygons by their published owners in EPSG:6933. WGS84 quarter-degree grid boundaries are rectangles in this equal-area projection. Intersect the dissolved geometry with each candidate grid cell and allocate the owner's published resident count in proportion to the intersected area. [Replay script](../../../python/build_japan_era5_reference_cells.py)

```sh
python3 -B python/build_japan_era5_reference_cells.py "$ESTAT_ORIGINALS" "$JAPAN_CELL_REPLAY"
cmp "$JAPAN_CELL_REPLAY/positive_cells.csv" data/pilots/japan-era5-reference-cells/positive_cells.csv
(cd data/pilots/japan-era5-reference-cells && sha256sum -c SHA256SUMS)
```

`ownership.csv` and `owner_cells.csv` are generated audit tables. The optional [receipt checker](https://github.com/will-s-hart/rsv-seasonality/pull/120) validated them against the four census pins along with the published positive-cell table. [Measured reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_will_japan_era5_measured_reference.md)
