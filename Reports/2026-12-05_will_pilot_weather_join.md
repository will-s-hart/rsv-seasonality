# First panel daily weather join check

5 December 2026 · Built from main `2898369fc417e960492edd96ebab1b1d28b9ead0` after the ERA5 request decision.

The new checker validated all 1,460 native weeks from the rebuilt [first panel staging PR](https://github.com/will-s-hart/rsv-seasonality/pull/60) against 10,248 synthetic daily weather rows. It matched the one-based model-day indices, kept the eight unassigned weeks and required seven weather-only dates per location. The Japan locations each had 207 training, 52 tuning and 104 holdout weeks. The US locations each had 208 training, 52 tuning and 103 holdout weeks. [Replay command and daily fields](../notes/data-sources.md#check-the-first-daily-weather-join)

Deleting the first weather-only date for HHS Region 5 produced an error naming that date. The fixtures also reject a duplicate day, nonfinite weather, incorrect model indices and a crossing week assigned to training. Both input digests are reported for readback. This verifies the calendar join on synthetic weather. Continuous weighted weather remains pending.

Torkel can publish daily aggregates after reconciling the Japan footprints, checking every required cell and UTC hour, and deriving specific humidity. Will can then run the checker on the actual daily file before comparing climate fits. [Merged extraction decision](https://github.com/will-s-hart/rsv-seasonality/pull/78) · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)
