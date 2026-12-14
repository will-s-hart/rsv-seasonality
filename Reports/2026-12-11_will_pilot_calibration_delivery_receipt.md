# Verify the held-location calibration delivery

11 December 2026 · [Starting main `4be67303ac96ddd9cfb625b0058de4d15eaeaaa0`](https://github.com/will-s-hart/rsv-seasonality/commit/4be67303ac96ddd9cfb625b0058de4d15eaeaaa0) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The calibration receipt binds one fixed prediction and its independently pinned producing record to the exact screened observations supplied for a geographic holdout’s one-multiplier fit. It checks that the record names the requested fold, screen and calibration role. It then regenerates the calibration CSV from the released panel and compares its bytes, including the reported counts, exposures and inclusive native model-day indices. The output records the digests and per-location exposure totals. [Fitting exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Prediction receipt](2026-12-10_will_pilot_pinned_prediction_exposure.md)

| Held location | Baseline calibration weeks | Baseline exposure | Weeks at the 100-PCR-test screen | Exposure at the 100-PCR-test screen |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | 29,519 site-weeks | 207 | 29,519 site-weeks |
| Okinawa | 207 | 7,035 site-weeks | 207 | 7,035 site-weeks |
| HHS Region 1 | 208 | 53,365 tests | 172 | 51,774 tests |
| HHS Region 5 | 208 | 344,733 tests | 208 | 344,733 tests |

The country folds retain both constituent rows for calibration, with a separate multiplier per location. The 100-test floor changes only the Region 1 support. All four single-location and both country folds passed the receipt at all six screens, using illustrative fixed predictions and the pinned surveillance panel and outcome-free prediction exposures. SQLite independently reproduced all 48 location-and-screen totals. Four focused fixtures reject a changed count or date even with a rewritten run hash, retained-location training rows, an unrelated fixed prediction, or a blind role. All 269 Python fixtures passed. [Source and exposure pins](../data/analysis-inputs.toml)

## Run the receiving check

Supply the exact screened calibration export used for fitting and both independently published run record digests. The calibration TOML names its full `commit`, `role = "calibration"`, `target`, `screen`, `weekly_sha256`, `prediction_exposure_sha256`, `prediction_sha256`, `prediction_run_sha256`, and `calibration_observations_sha256`. Use the [existing prediction producer record](../notes/pilot/pilot-geographic-holdouts.md#verify-the-prediction-exposure-receipt) for the fixed prediction.

```sh
python3 -B scripts/verify_pilot_calibration_delivery.py "$PILOT_BUNDLE" \
  --target hhs5 --screen baseline --prediction "$FIXED_PREDICTION" \
  --prediction-exposure "$PREDICTION_EXPOSURE" --producer-run "$PRODUCER_RUN" \
  --producer-run-sha256 "$PRODUCER_RUN_SHA" --calibration-observations "$CALIBRATION_CSV" \
  --calibration-run "$CALIBRATION_RUN" --calibration-run-sha256 "$CALIBRATION_RUN_SHA"
```

Keep the receipt with the separately designated calibrated score. It establishes the recorded inputs. Checking the fitted multiplier and comparing scores still require the selected likelihood and frozen prediction. Will can run the receiving check after Torkel provides the fixed prediction and Will and Torkel choose the calibration settings. [Multiplier fit rehearsal](https://github.com/will-s-hart/rsv-seasonality/pull/281) · [Paired scoring receipt](2026-12-10_will_pilot_score_delivery_chain.md)
