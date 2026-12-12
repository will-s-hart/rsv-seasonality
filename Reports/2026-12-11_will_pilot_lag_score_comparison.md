# Receive the paired zero- and seven-day training scores

11 December 2026 · [Starting main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647`](https://github.com/will-s-hart/rsv-seasonality/commit/22e7bc4b6d3038052fcd9f17e03a7b376ab1f647) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The receiving command verifies whether the two wider-opening profiles used the same release inputs and fixed settings. It then reconciles the four location-level training score changes under each PCR law at the weak-axis origin, country equality and the saved country-grid maximum. Each lag keeps its own fitted grid coordinates and optimizer flags. The exact original lag pair is pending. A rehearsal on the released inputs checked all 830 native intervals and all 24 location-level score differences using deliberately perturbed seven-day score files. [Lag sensitivity #284](https://github.com/will-s-hart/rsv-seasonality/pull/284) · [Lag-zero profile #212](https://github.com/will-s-hart/rsv-seasonality/pull/212)

## Receiving command

```sh
python3 -B scripts/verify_pilot_lag_score_comparison.py \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$ZERO_RUN" "$SEVEN_RUN" \
  --zero-run-sha256 c12c5d1d86d0a3d14f8e50834099318676402dd10e6710ceb93e046ce56b25a0 \
  --seven-run-sha256 8c1f261245a3080dc6ebfacf15e89ef6e96a3ea6d48cc8a9c33591107330f2b1
```

Each run directory supplies `run.toml`, `training-keys.csv`, `training-observations.csv`, `profiles.csv` and both the all-location and US PCR score members for the selected fits. Include both laws’ files at the weak origin, country equality and the saved maxima identified by either law on each grid. The input checks verify the observed counts, denominator units and model-day indices against the pinned panel, and bind the measured weather and four daily demography files to the committed hashes. The command requires equal native training input digests and equal fixed settings, including the code and environment digests, opening bounds, likelihood settings, delay masses, weather scaling and propagation endpoints. The producer commits may differ when these settings agree. [Input check](2026-12-10_will_training_profile_input_receipt.md) · [Selected score check](2026-12-10_will_pilot_joint_training_scores.md)

The receipt records the lag-seven minus lag-zero score contribution in each location. A comparison uses each lag’s unique saved fit for the stated diagnostic and law. It retains both coordinates and gradients and rejects an ambiguous tie for the country maximum. Comparing diagnostics in this way leaves the independently fitted grid origins visible. The command verifies observations and saved score members. The producing replay separately verifies daily propagation and geometry, and the lag-seven binomial equality flag remains open.

## Verification

The two GitHub producing code refs contain identical bytes for the fit entry point, all eight source files and the environment manifest. The ten hashes also match the preserved wide lag-zero receiving record. I checked 220 runner-visible `run.toml` files against the two producing digests above and found neither exact record. GitHub Actions listed zero workflow artifacts. The producer’s two published training-key digests and the independently checked receiving keys agree. [Lag-zero producing code](https://github.com/will-s-hart/rsv-seasonality/commit/d4d5ff216b5d9afbf0f7b66b4026d47ffe979007) · [Lag-seven producing code](https://github.com/will-s-hart/rsv-seasonality/commit/07bca164a5f9bc36e8a0a685e7e514f387d9a3df)

| Training location | Verified native weeks | Recorded exposure |
| --- | ---: | ---: |
| Hokkaido | 207 | 29,519 sentinel site-weeks |
| Okinawa | 207 | 7,035 sentinel site-weeks |
| HHS Region 1 | 208 | 53,365 PCR tests |
| HHS Region 5 | 208 | 344,733 PCR tests |

The rehearsal used the preserved lag-zero receiving record `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94`. Its illustrative seven-day companion kept the training keys and observations, multiplied the saved expected counts in the four locations by 1.04, 0.97, 1.03 and 0.98 respectively, and assigned distinct grid indices. SciPy independently recomputed the affected weekly log masses. An independent SQLite aggregation matched all 24 changes to within `7.34e-11` log units. The check rejected an altered immunity timescale after I recomputed the changed run record’s SHA-256. All 269 Python fixtures and Julia 1.11.2 setup passed. The measured lag-seven regional attribution remains pending. [Preserved lag-zero receiving evidence](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

Torkel can supply the exact original run records, training exports, profile tables and both score-member types from the two producing bundles. Will can run the comparison against the published identities, report the actual regional score contributions and retain the binomial equality flag. The 100-test comparison, narrower opening-history control and joint scoring freeze remain open. [Artifact request #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
