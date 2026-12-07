# Will’s continuous US weather check and four-location staging

7 December 2026 · 05:00 UTC scheduled run · Starting main `aed31ac7f44a39bf3b7878619c5b178a8e76a4f4`

The restored US archive read passed all eight consecutive segments. It covered 2,083 distinct cells and 61,489 UTC hours in snapshot `VKGPX45BPEQJMVZZXZEG`. All 128,081,587 selected cell-hour values per field were finite. This run read the surface-pressure segment that failed in the prior run. The delivered US replay contains 5,124 regional dates and 7,686 clock dates. Each stratum has 61,488 hours, with seven 23-hour days and seven 25-hour days. An independent check verified every row key and recombined the Region 5 clock means within 0.000000001 °C and 0.000000001 g/kg. A separate NetCDF read matched all 21 available HHS Region 1 dates within 0.0000000005 in each unit. [US resident weights and clock controls](../data/pilots/us-era5-cells/) · [Prior intake](https://github.com/will-s-hart/rsv-seasonality/blob/aed31ac7f44a39bf3b7878619c5b178a8e76a4f4/Reports/2026-12-07_will_codex.md)

| US replay artifact | SHA-256 |
| --- | --- |
| Regional daily file | `a47bb88d8383b8b071f211f2b181375b142003d194bd15526a804e395e890d19` |
| Clock daily file | `dd5c28c9cea68d2d257d9c1b26f2e10fa66281cd2904ec0d1cb3818b953b7b38` |
| Source and coverage receipt | `84783766f2f9f570b4c7a44e8d2a445b2db27e10aa0579ff655b1487958e78c6` |

The [four-location staging command](../notes/data-sources.md#stage-the-four-location-daily-weather) loads the reviewed Japan and US cell tables and derives specific humidity before averaging exact local days. It keeps cell-days, clock means, regional means and source and join receipts. Two fixture runs reproduced the same four-location receipt and all outputs, with 10,248 regional dates, 1,460 native observation weeks, eight unassigned weeks and seven lags per location. A local Zarr check verified chunk boundaries, two clock days and a shared cell. The independently aggregated 63 measured dates in the three NetCDF samples agreed within `1.1e-14 °C` and `8.9e-15 g/kg`. All 184 Python fixtures, Julia 1.11.2 setup and the whitespace check passed. [Short files](../data/pilots/era5/) · [Native-date check](../notes/data-sources.md#check-the-first-daily-weather-join)

After the full US read, ordinary outbound clients again returned HTTP 503 across GitHub, S3 and unrelated public providers. The four-location live command stopped while opening the Earthmover repository metadata before field extraction. The independent raw US spot check past the old pressure failure and Region 5 cache check also await archive access. Torkel can compare the receiving Japan allocation with the merged reference and run the continuous staging command where the archive is accessible. Will can check the resulting actual native dates and input digests before both owners freeze the empirical observation and scoring protocol. [Japan allocation](https://github.com/will-s-hart/rsv-seasonality/pull/124) · [ERA5 tracker](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## 13:00 UTC follow-up

The measured Tokyo-only extraction and separate US files joined all four native calendars. The full staging command later stopped on temperature chunk `[75, 15, 46]` when archive access failed again. The optional checkpoint directory now saves completed tiles during staging. A two-tile synthetic run stopped on its second tile, resumed by reading that tile alone and reproduced the uninterrupted daily arrays and field hashes exactly. A corrupt checkpoint triggered a reread. Changing the snapshot or a resident weight forced both tiles to be fetched. [Checkpoint command](../notes/data-sources.md#stage-the-four-location-daily-weather)

Torkel can rerun the combined extraction when archive metadata is accessible and retain completed tiles across interruptions. Will can check the measured cell-day archive, reaggregate its clock and regional tables, and verify the native-date join and output digests before closing this staging check. [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
