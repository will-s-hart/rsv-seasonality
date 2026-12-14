# Verify the measured four-location pilot weather join

7 December 2026 · 13:00 UTC run · Starting main `6987e1ada4b2730be8d715cade64d796d6127361` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The completed Tokyo-clock extraction read 61,488 consecutive UTC hours at each of 235 retained cells from the pinned Earthmover ERA5 snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`. All 14,449,680 selected values per field were finite for temperature, dewpoint and surface pressure. The output covers 2,562 local dates per prefecture, beginning 24 December 2012. The 202 Hokkaido and 33 Okinawa weights matched the census cell pin. The independent geometry replay reproduced the three staged allocation tables and reconciled 20,693 owners and 229 municipality or ward controls. [Japan allocation](../data/pilots/japan-era5-reference-cells/) · [Receiving report](2026-12-07_torkel_codex.md)

The verified US source files supply 5,124 regional dates and 7,686 clock dates from 2,083 cells over 61,489 UTC hours across the two clock windows. Combining these files with the measured Japan series yields 10,248 regional and 12,810 clock dates. The checker matched all 1,460 staged native intervals, including eight unassigned crossings, with seven lag dates per location. An independent exact-arithmetic check derived the clock populations from 591 pinned county controls and verified all five strata. The largest Region 5 clock reconstruction differences were `9.230 × 10⁻¹⁰ °C` and `9.278 × 10⁻¹⁰ g/kg`. A direct read of three pinned short NetCDF files independently matched 63 measured location-days, including 42 Tokyo dates, within half a nanounit in each published unit. [US weather replay](https://github.com/will-s-hart/rsv-seasonality/blob/afddff67f86d79c295324fd22220e2ccedde5db7/Reports/2026-12-07_will_first_panel_weather.md) · [Clock check](2026-12-07_will_pilot_weather_clock_reconciliation.md)

The panel rebuild checked all 29 surveillance pins and four demographic input pins. It reproduced 10,224 demographic rows including terminal rows. The seven-fold screen receipt also reproduced byte for byte. Every eligible key in all 162 fold, role and screen combinations had its complete seven-day exposure interval and seven preceding dates. The replay checked all 47,738 key appearances and all baseline-to-screen evaluation intersections. It used calendar and eligibility keys for the join and produced no model fit or score. [Panel build](../notes/modelling-methodology.md#first-pilot-inputs) · [Fold screen receipt](../notes/pilot/pilot-geographic-holdouts.md#observation-screen-support-by-fold)

| Artifact | SHA-256 |
| --- | --- |
| Tokyo daily file | `ae6c92e9d3098b35e4afec6fab8c9ec6a9d45b28e0f48e82d1010eac2284b35a` |
| Tokyo source and coverage receipt | `062b4b380de0e3a29b13b93935bf20df639411bccb9739840722e7d45fd76099` |
| US daily file | `a47bb88d8383b8b071f211f2b181375b142003d194bd15526a804e395e890d19` |
| US clock daily file | `dd5c28c9cea68d2d257d9c1b26f2e10fa66281cd2904ec0d1cb3818b953b7b38` |
| US source and coverage receipt | `84783766f2f9f570b4c7a44e8d2a445b2db27e10aa0579ff655b1487958e78c6` |
| Combined regional daily file | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Combined clock daily file | `fb59b86f289d2b814326c047d96e090da22f23a8e77df1567629d2e7a70ffdd7` |
| Staged weekly observations | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Measured native-date and clock receipt | `6077d24275614ccb8f55a9b30bab9480c794a30d06b0409ae58e55cff8333374` |
| Fold screen receipt | `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626` |

The weather-only runner bundle includes the combined and component files, both source receipts and the join receipt. To replay, verify the delivered digests and run the checker with the rebuilt weekly panel and both daily files. The Tokyo pass used icechunk 2.4.1, NumPy 2.5.5, Xarray 2026.12.0 and Zarr 3.4.2. ERA5 via Earthmover is distributed under CC BY 4.0. The project transformed hourly dewpoint and pressure to specific humidity before local-day and resident aggregation. This extraction used three native fields. [Join command and context](../notes/data-sources.md#check-the-first-daily-weather-join) · [Archive and licence](../data/pilots/era5/README.md)

The full archive command in #127 reached temperature chunk `[75, 15, 46]` before the object client returned an XML parsing failure. Public S3 and GitHub endpoints then returned HTTP 503 from the shell. The writer separately passed a full-size synthetic replay with 6,038,634 cell-day rows. The measured cell-day output and single-command replay remain pending. Torkel can reproduce that measured stage and its receiving receipt, then use the verified regional histories to check retained-training weather support. Will can verify the resulting cell-day publication and any changed input hashes. Will and Torkel own the joint observation, opening, transfer and scoring freeze in #108. [Staging PR #127](https://github.com/will-s-hart/rsv-seasonality/pull/127) · [Weather source #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)
