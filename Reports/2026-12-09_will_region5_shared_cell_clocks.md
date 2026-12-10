# Both local clocks reproduce the received Region 5 ERA5 cell values

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [ERA5 provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

The Eastern and Central daily means for the same ERA5 cell agree with their own UTC windows in all 64 sampled cell-clock days. Across the full pinned delivery, 39 Region 5 cells contain residents assigned to both clocks. They cover 160,308 Central and 243,498 Eastern residents, or 0.78% of the regional census weights. Their 99,918 same-cell, same-date pairs isolate the difference made by local-day alignment. The complete rollup can verify both published clock averages from the daily cell table. This check also compares the cell table itself with hourly source values for Region 5. [Committed census weights](../data/pilots/us-era5-cells/) · [Previous full receiving checks](2026-12-07_department_weather_completion.md)

| Comparison over the received dates | Temperature median | Temperature maximum | Specific humidity median | Specific humidity maximum |
| --- | ---: | ---: | ---: | ---: |
| Central versus Eastern means within the same shared cell | 0.11020 °C | 0.94128 °C | 0.04318 g/kg | 0.47434 g/kg |
| Regional mean if Eastern values replace Central values within shared cells | 0.000318 °C | 0.002383 °C | 0.000127 g/kg | 0.001264 g/kg |

The table reports absolute differences. The second row keeps both resident weights and all other cell means fixed. It measures the effect of an accidental substitution in shared cells. The largest cell-level temperature difference occurred at 38.25°N, 87.25°W on 13 January 2013. The largest specific humidity difference occurred at 46.00°N, 87.50°W on 4 October 2018. An independent pandas calculation reproduced both table rows and identified these extrema. The small regional change reflects the 0.31% of residents allocated to the Central side of shared cells. Preserve each `(cell, clock, date)` key when receiving or repackaging the file. [Cell and clock provenance](../notes/data-sources.md#verify-shared-cell-local-days-in-region-5)

## Hourly cross-check

The audit selected the shared cell with the highest allocated resident count in each clock. The Central cell is 41.75°N, 86.75°W and the Eastern cell is 39.50°N, 87.50°W. For each cell it read the first lag date, the last received date, and all 14 daylight-saving transition dates. Exactly 800 unique cell-hours per field came from ERA5 snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`. The received series spans 23 December 2012 through 28 December 2019. An independent calendar calculation using the federal spring and autumn transition dates agreed with all 2,563 UTC midnight edges for each of the two IANA zones. The date windows comprise seven 23-hour, 2,548 24-hour and seven 25-hour days per clock. [2018 U.S. Code, 15 U.S.C. § 260a](https://www.govinfo.gov/content/pkg/USCODE-2018-title15/pdf/USCODE-2018-title15-chap6-subchapIX-sec260a.pdf) · [US clock crosswalk](../data/pilots/us-clock-controls/)

For a given date both windows have the same number of hours, with Central starting and ending one UTC hour later. Their mean difference therefore equals the final incoming hour minus the initial outgoing hour divided by the number of hours in the local day. I independently converted the native temperature, dewpoint and pressure values before calculating both daily means and that boundary difference. The largest error between a recomputed mean and a delivered value was `4.85e-10 °C` or `4.99e-10 g/kg`, within the half-unit rounding bound. The largest error in the clock-mean difference was `7.97e-10 °C` or `8.79e-10 g/kg`, within the bound for two rounded means. The source comparison samples Region 5 at two cells and 16 dates. The full hourly extraction, reconciliation and native join have their separate receipts. [Source snapshot and units](../data/pilots/era5/) · [Delivered archive and receipts](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7496047159)

## Reproduction

```sh
python3 -B scripts/check_region5_shared_cell_clocks.py \
    "$WEATHER_BUNDLE/cell_daily.csv.gz" --check-hourly
```

The offline command without `--check-hourly` reads the pinned measured cell archive and committed weights only. The source check used Python 3.12.14, IANA tzdata 2026c, Icechunk 2.4.1, Xarray 2026.12.0 and Zarr 3.4.2. The cell archive digest was `2b5649d3fbde4c0e3764d1c292d85728517c07c79ed361337363b4273707136a`. The two receipt digests were `45201a29057fb123380bf60ab33de91215a9978e6896c4e17f677aa1bb338106` for the offline check and `4802cde9e58c2baa8ebf5b654c0124485e310048164fdd18901e6e1fd279e696` with the source read. The CLI rejected an altered archive before emitting JSON, and a fixture verified that copying the Eastern mean under the Central key fails the independent 25-hour-day check.

Torkel can carry the verified clock assignment with the pinned weather input. The comparison concerns resident-weighted weather and its local-day definition. Historical laboratory and tested-patient catchments still lack weights. The audit used weather and census records. [Input release and joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
