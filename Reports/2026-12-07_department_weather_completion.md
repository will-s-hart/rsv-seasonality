# Department completion of the four-location weather replay

7 December 2026 · Starting main `8784720` · [ERA5 #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Pilot #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Department completed the combined measured extraction using the exact code at PR #127 head `628cde613566e6f5c5a7e31a62578db72672edaa`. All 41 tiles succeeded from a cold start; the cloud runner's partial cache was not needed. The pinned Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, supplied finite temperature, dewpoint and pressure at all 2,318 distinct cells over the 61,498-hour union of the local calendars. The extraction checked 142,552,364 cell-hours per native field. Each of the five clock strata has its required 61,488 hours and 2,562 local dates, including seven lag dates. The three US strata each retain seven 23-hour and seven 25-hour days. Humidity is derived hourly before daily and resident aggregation. [Extraction and checkpoint proposal](https://github.com/will-s-hart/rsv-seasonality/pull/127)

The delivered directory is `data/processed/first-panel-weather-department-20261207/` on department. It contains 6,038,634 cell-day rows, 12,810 clock-day rows, 10,248 regional-day rows and the source/coverage receipt. All generated files remain ignored. A second run reused all 41 verified checkpoints and reproduced all three output files byte for byte, including every raw-field tile hash. Checkpoints remain in `data/processed/first-panel-weather-checkpoints-department-20261207/`.

| Artifact | SHA-256 |
| --- | --- |
| `cell_daily.csv.gz` | `2b5649d3fbde4c0e3764d1c292d85728517c07c79ed361337363b4273707136a` |
| `clock_daily.csv` | `4b6afd78c8e09944a891ad4d7ae5bd2330bfc755bfe10bbd26557020b39ae717` |
| `weather_daily.csv` | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Extraction `receipt.json` | `2bc9ea9ab2bfadf3d8e1fcd8687af30070f6e9946f557cb0dc8848b0af37444f` |
| Independent cell reconciliation | `298f2df89300438f28ddb43414542a73e54d4d326977f25ae3043642356a7459` |
| Native-date and clock join | `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b` |

The regional digest exactly matches the [previous measured split delivery](2026-12-07_will_pilot_measured_weather_join.md). The clock digest differs only in stratum order: putting the three US strata before the two Japanese strata exactly reproduces the previous `fb59b86f289d2b814326c047d96e090da22f23a8e77df1567629d2e7a70ffdd7` digest. The values and keys therefore match without changing any source pin.

The independent [cell checker](../scripts/check_pilot_cell_weather.py) reads every expected cell, clock and date key against the committed weight pins, rejects extra or missing rows and changed allocations, and recomputes weighted means with compensated summation. Its maximum discrepancies are `9.036e-10 °C` and `8.732e-10 g/kg`, within the nine-decimal output rounding bound. The native join independently reconciles both Region 5 clocks and all 1,460 observation intervals, including eight unassigned crossings. The seven-fold screen receipt reproduces SHA-256 `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626`. A separate read of the three committed NetCDF files matched 63 resident-weighted location-days, including both Eastern clock transitions, within `4.91e-10` in each published unit. Reconciliation receipts are under `results/department-weather-20261207/`.

## Receiving Japan allocation

All four newly downloaded e-Stat originals match their [published source pins](../data/japan-2010-small-area-sources.csv). Department's GDAL 3.12.2, GEOS 3.14.1 and PyShp 2.3.1 rebuild validates all source geometries and reproduces the ownership table exactly at `55a945168b3c3a7dc9bc64121dbe31234d6f61c9744f7141fc876cc85a8bfc06`. The 23,060 ledger rows cover 20,693 owners, reconcile all 229 municipality/ward controls and retain the same 202 Hokkaido and 33 Okinawa positive cells. The allocation checker passes the existing per-owner area tolerance of 0.002 m², resident tolerance of `5e-7` and share tolerance of `1e-12`. The largest area residual is 0.001114485 m²; the largest municipality/ward population residual is `2.272e-7` resident.

The newer geometry libraries produce different last digits in the ledger and cell allocation. The largest difference from the reference is `2.6304e-7` resident per cell and `1.1857e-13` in population share. The weather extraction uses the unchanged committed weights, with positive-cell digest `299c5565be8cf6778e6061d55ccd43028cb0f66428ced701b019a4d7375218eb`. The receiving allocation receipt is `d940c6633697a6a9d4d820f7b3b4074339afefd2f6ecc25be3bcf9357aecd105`; its generated ledger and comparison remain under the ignored results directory. [Allocation method and reference](../data/pilots/japan-era5-reference-cells/)

## Verification and handoff

Python 3.14.4 ran the extraction with icechunk 2.4.1, NumPy 2.5.5, Xarray 2026.12.0 and Zarr 3.4.2. All five extraction fixtures passed. The main-based review branch passed all 186 Python fixtures, including new rejection cases for incomplete, duplicate, altered and nonfinite cell outputs. Julia 1.12.6 passed setup and all 21 test sets, including dual-number likelihood gradients. No Julia model or environment file changed. ERA5 attribution and CC BY 4.0 terms remain as recorded in the [pilot inventory](../data/pilots/era5/).

The pending remote cleanup for merged PRs #134, #135, #136 and #137 is complete. Each remote tip matched the merged PR head, all eight open PRs used `main` as their base, and atomic expected-tip deletion succeeded. Remote readback confirmed all four branches absent. A command-local GitHub CLI credential helper bypassed a missing system credential-helper executable; no persistent Git or SSH configuration changed.

The measured cell-day and receiving-allocation tasks are complete on department. PR #127 remains open for its maintainer's review and merge; this report does not merge it or change its author branch. Torkel can now compute retained-training support, ranks and weak directions using the measured weather. Will and Torkel still need the observation, opening-state, transfer and scoring decisions before an empirical fit or the analysis-wide freeze. The analysis manifest remains unready. The extraction and checks provide input evidence, with no empirical transmission result.
