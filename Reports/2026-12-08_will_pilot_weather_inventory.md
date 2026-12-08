# Verified weather delivery in the pilot input inventory

8 December 2026 · Branch base `601a7da583803d4cd6318d30c8e340f12a2897d4` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The analysis input manifest now identifies the received four-location continuous weather delivery. It records the exact ERA5 snapshot and group, the staging merge, the native weekly panel hash, and the SHA-256 for the three delivered data tables and three receipts. The record replaces the earlier status that left the Japan allocation and continuous values pending. [Analysis input manifest](../data/analysis-inputs.toml) · [Verified delivery in issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7496047159)

I verified all six manifest hashes against the receiving files and independently counted 6,038,634 cell-days, 12,810 clock-days and 10,248 region-days. The staging receipt identifies 41 completed tiles. The native-join command reproduced the delivered JSON byte for byte at SHA-256 `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b`. The native weekly panel matched its existing digest, and the join covers 1,460 intervals, eight unassigned crossing weeks, seven preceding local dates per location, and both Region 5 clock histories. [Staging PR #127](https://github.com/will-s-hart/rsv-seasonality/pull/127) · [Staging commands](../notes/data-sources.md#stage-the-four-location-daily-weather)

```sh
python3 -B scripts/check_analysis_inputs.py inventory
python3 -B scripts/check_pilot_weather_join.py \
  "$PILOT_BUNDLE/weekly.csv" "$WEATHER_BUNDLE/weather_daily.csv" \
  --clock-daily "$WEATHER_BUNDLE/clock_daily.csv"
```

The inventory still lists 29 surveillance, 30 natality and 20 population originals. All 190 Python fixtures passed, including the eight input-verification tests and their pending-freeze check. The weather replay verified the delivered files and their native join using the staged panel. The two prior acquisition runs supply the independent archive and cell rollup evidence. [Source verification scope](../data/README.md#audited-analysis-inputs-20132019)

Torkel owns the retained-training weather support check. Will and Torkel own the remaining observation, opening, transfer and scoring decisions before the analysis freeze. [Support tracker #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
