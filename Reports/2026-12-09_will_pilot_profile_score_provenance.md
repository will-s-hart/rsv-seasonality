# Verify provenance for paired pilot profile scores

9 December 2026 · Starting GitHub main `ee2875d950921e05af75dc4ef6894bddb791ac33` · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The [receiving check](../scripts/check_pilot_profile_score_provenance.py) uses the published run digest to verify `profiles.csv`, `training-keys.csv` and the weekly PCR files selected for comparison. The files retain their original producer names and bytes. The receipt carries the declared panel and weather pins, run settings, each selected fit’s convergence flag and maximum gradient, and the beta-binomial concentration to use for independent score reconciliation. [Producing draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Published run digests](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#verification-and-artifacts)

Run the following command separately for the wide and narrow opening-history runs. Use the corresponding `run.toml` digest from the producing report.

```sh
python -B scripts/check_pilot_profile_score_provenance.py "$PROFILE_DIRECTORY" \
  --run-sha256 "$PUBLISHED_RUN_SHA256"
```

For each run, supply `run.toml`, `profiles.csv`, `training-keys.csv` and both weekly files at every selected grid index. The selection includes weak-axis zero in **signed RMS from the binomial origin** and country equality at **coordinate zero**. It also includes both laws’ weekly files at every saved grid maximum of either law on each path, with ties retained. The two maxima can occur at different indices. The receiving check validates both laws at each selected index and records convergence flags with their scores.

After verifying provenance, use the [paired PCR verifier](https://github.com/will-s-hart/rsv-seasonality/blob/0776b7398ec18b412725f6cebfe4d2f4b0f6f381/notes/pilot-geographic-holdouts.md#verify-paired-pcr-log-probabilities) to reconcile the regional score sums on the pinned panel. The run record declares the background shape. A full independent replay of the background and daily recurrence requires the producing bundle and parameters. [Producer’s full replay command](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/environments/pilot-profile/README.md)

## Receiving verification

The exact #212 Julia writer emitted unchanged score files using fixed illustrative parameters and the pinned training observations. The #201 verifier accepted the writer’s original header and rows at finite concentration 350 and at the binomial limit. It also accepted separately generated files from different coordinates when they shared the same native weeks. The new receipt catches an accidental cross-index substitution using the run’s member digest. The tests also reject an altered run record and two laws with different coordinates at one index, and verify that the two laws can reach their maxima at different indices.

The provenance command selected four pairs on each illustrative screen and the separate PCR verifier reconciled all 6,368 selected weekly scores. Substituting an unchanged beta-binomial CSV from another index failed the member check on both screens. All 227 Python fixtures passed and Julia 1.12.6 loaded the root package successfully.

| Screen | Region 1 weeks and tests | Region 5 weeks and tests | Largest score difference against Julia |
| --- | --- | --- | ---: |
| Baseline | 208 and 53,365 | 208 and 344,733 | `5.57e-12` |
| 100-test floor | 172 and 51,774 | 208 and 344,733 | `5.57e-12` |

The original wide and narrow results remain pending. Neither exact-head GitHub Actions run exposes artifacts. None of the 193 accessible `run.toml` and `profiles.csv` candidates matched the four published digests. Torkel can supply the file subset above for each producing run. Will can verify the digests and regional contributions before the joint scoring freeze. No tuning or holdout outcomes were used in this check. [Original handoff request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7559364747) · [Julia workflow run](https://github.com/will-s-hart/rsv-seasonality/actions/runs/48340456719) · [Python workflow run](https://github.com/will-s-hart/rsv-seasonality/actions/runs/48340456994)
