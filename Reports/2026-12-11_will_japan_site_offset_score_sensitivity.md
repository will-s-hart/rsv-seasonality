# Recheck the country-equality penalty with the Japan sentinel-site offset

11 December 2026 · [Starting main `4be67303ac96ddd9cfb625b0058de4d15eaeaaa0`](https://github.com/will-s-hart/rsv-seasonality/commit/4be67303ac96ddd9cfb625b0058de4d15eaeaaa0) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The designated-site offset increases the country-equality penalty by **0.57–0.98 training log units** across the two PCR laws and opening ceilings when the saved trajectories are fixed and Japan’s reporting levels are refitted. The best grid point stays at index 4 in all four comparisons. The difference between the binomial and beta-binomial penalties increases by 0.41 log units at both ceilings. Hokkaido adds 0.58–1.00 log units to the penalty, while Okinawa offsets 0.01–0.02. [Published Japan site-offset construction](2026-12-09_will_japan_training_site_offsets.md) · [Receiving score totals](2026-12-10_will_pilot_joint_training_scores.md)

| Daily opening history ceiling | US PCR law | Equality penalty with constant exposure | Equality penalty with designated-site exposure | Change |
| --- | --- | ---: | ---: | ---: |
| 0.020 | Binomial | 278.049 | 279.027 | +0.978 |
| 0.020 | Beta-binomial | 128.064 | 128.635 | +0.571 |
| 0.005 | Binomial | 279.972 | 280.952 | +0.980 |
| 0.005 | Beta-binomial | 122.763 | 123.330 | +0.568 |

In each prefecture and week, multiply the saved expected reports by its designated-site count divided by the prefecture’s mean designated-site count on the 207 complete training weeks. Keep shape 15 and refit one reporting level per prefecture under the saved natural-log reporting bounds. Refit that level for constant exposure as well. The level fit uses the derivative `shape × (count − mean) / (shape + mean)` with respect to the log multiplier. Both Japan scores use the same observed counts. The US contributions, climate weights, susceptibility trajectories, opening parameters and other nuisance values come from each saved fit. The table compares the best of the same six country coordinates with exact equality. [Input and reporting choices](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#specification)

## Verify and reproduce

The command checks the run, profile table, fitted parameters, training keys and saved weekly member hashes. It reconciles all 9,936 Japan rows and the saved total of each profile point. The largest difference between an emitted Japan mass and the replay was `1.06e-12`. A separate SciPy NB2 and bounded-optimizer calculation used the pinned site counts and matched all 48 prefecture-level score changes within `2.3e-13` log units. Refitting the constant-exposure reporting levels changed no location score by more than `2.3e-13` log units. All 268 Python fixtures passed, including checks for the score maximum, the reporting bounds, and equivalence after a constant offset. [Input receipt and run pins](2026-12-10_will_training_profile_input_receipt.md#receiving-evidence)

```sh
python3 -B scripts/audit_pilot_japan_site_offset_scores.py \
  "$PILOT_BUNDLE" "$PROFILE_DIR" --run-sha256 "$INDEPENDENT_RUN_SHA256"
```

The wide JSON SHA-256 is `faac2504d2c001f6a49dc3108117ed907e0976ea1847a46b3bad217ed64238c4`. The narrow SHA-256 is `400b8f51b60dc763edff7d9f35f3c95ae01ed33c3e176188a62054e293b457f5`. The saved gradients and convergence flags are included at every point. The wide binomial equality point and narrow beta-binomial maximum remain flagged in the receiving fits. The sensitivity applies to the saved trajectories; the joint refit, original producing artifacts, and evaluation remain pending. [Optimizer receipt](2026-12-10_will_pilot_profile_start_receipt.md)

Will can replay the comparison against the two original producing bundles when Torkel supplies them. Will and Torkel can then decide whether to carry the designated-site offset into one paired full refit. The site counts measure designated capacity. Weekly submission, testing, and catchment histories are still needed for a participation adjustment. [Producing handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
