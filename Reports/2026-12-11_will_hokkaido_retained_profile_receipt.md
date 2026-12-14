# Receiving checks for the country profile with Hokkaido held out

11 December 2026 · [Starting main `50b69589de74d9ca2143550a1480ca4233565767`](https://github.com/will-s-hart/rsv-seasonality/commit/50b69589de74d9ca2143550a1480ca4233565767) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The proposed direct country profile retains 623 complete 2013–2016 weeks after Hokkaido is held out. Both PCR laws can now be checked against that exact three-location training export. This is the receiving path for Torkel’s proposed refit after the four-location replay attributed most of the reduction in the equality penalty to Hokkaido’s score. [Proposed refit](https://github.com/will-s-hart/rsv-seasonality/blob/a9d3a08014f7cb43e283d2dd7aaa9e0fbc1610f3/Reports/2026-12-11_2_torkel_codex.md) · [Four-location score receipt](2026-12-10_will_pilot_joint_training_scores.md)

| Retained location | Native training weeks | Recorded exposure |
| --- | ---: | ---: |
| Okinawa | 207 | 7,035 designated paediatric sentinel site-weeks |
| HHS Region 1 | 208 | 53,365 reported PCR tests |
| HHS Region 5 | 208 | 344,733 reported PCR tests |

The baseline observation export has SHA-256 `e1b7f2e1fd06bdf0e9fc825d23655bfea8f38ad3222bd114b9dd6551995ec152`. The key file with the same row order has SHA-256 `31650a812857bb20585ed4d13b3dc2a1a3c8eadb45f621cbf3f35acda30c1544`. The input verifier checks the key set independently of ordering and binds the emitted file to its own digest. It also checks the exact observation counts, exposures and native day indices, the three retained flat demographic pins and the full released weather file identity. [Pinned release](../data/analysis-inputs.toml) · [Training key format](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile)

## Reproduce the receiving checks

Build the pinned panel and export the baseline training observations with the existing exporter.

```sh
python -B scripts/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
  --target JP-01 --purpose training --screen baseline > training-observations.csv
```

For the actual fit, supply `run.toml` with its independently published digest, `training-keys.csv`, `training-observations.csv`, `profiles.csv` and both score members for each selected law and grid index. The score members are `country-<index>-<law>-reports.csv` and `country-<index>-<law>-weekly.csv`. Set the run target and row target to `JP-01`, with `reported_tests` as the shared PCR background. The score check validates the equality point and any saved maxima for both laws. Its three location totals include only the retained training keys and it carries the recorded convergence flags. [Fold support](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support)

```sh
python -B scripts/check_pilot_training_profile_inputs.py \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$PROFILE_DIR" \
  --target JP-01 --run-sha256 "$INDEPENDENT_RUN_SHA256"
python -B scripts/verify_pilot_joint_profile_scores.py \
  "$PILOT_BUNDLE" "$PROFILE_DIR" --target JP-01 --profile-path country \
  --run-sha256 "$INDEPENDENT_RUN_SHA256"
```

## Validation and next action

An independent date comparison matched the 623 exported native intervals to the pinned panel. I exercised both receiving commands with recorded training counts and denominators, illustrative predictions, and independent SciPy log probabilities. The selected paired fits replayed 1,246 weekly masses with at most `9.33e-12` weekly and `9.37e-11` summed log-unit discrepancy. The fixture used fixed probabilities and means. The wide and narrow four-location score receipts reproduced their published JSON hashes. Julia setup, all 23 Julia test sets and all 267 Python fixtures passed. The focused fixtures reject an unexpected fold, an extra held demography pin, a held observation added to a rehashed member and an unrequested direct-only submission. [Published four-location receipt hashes](2026-12-10_will_pilot_joint_training_scores.md#reproduction)

Torkel can run the paired direct profiles using the 623 intervals and training scaling computed on the three retained locations. Supply the run records and their digests, exact inputs, report and score files, scaling and grid settings, and convergence evidence. Will can verify the selected three-location sums and compare the two reporting-law penalties across the two opening ceilings. Producer evidence for daily propagation and exclusion of Hokkaido from scaling remains pending. The original four-location run records and the joint observation, opening, transfer and scoring decisions remain pending. [Original bundle request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890) · [Joint release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
