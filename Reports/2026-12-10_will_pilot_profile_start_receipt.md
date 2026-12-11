# Reconcile the saved optimizer starts for the first training profiles

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The receiving runs distinguish the optimizer’s stop flag from the `1e-4` maximum-gradient criterion. All 188 recorded initial starts across the two runs report optimizer convergence. Four meet the gradient criterion at that stage. After the writer’s selected-fit refinement, 21 of 22 saved profile fits meet the criterion in each run. The receipts retain both flags with the scores. [Receiving replay](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles) · [Exact producer code](https://github.com/will-s-hart/rsv-seasonality/blob/d4d5ff216b5d9afbf0f7b66b4026d47ffe979007/scripts/pilot_training_profile.jl)

| Receiving run | Initial starts judged converged | Initial starts meeting gradient limit | Flagged selected profile | Best initial score minus second best | Selected score minus best initial score | Selected maximum gradient |
| --- | ---: | ---: | --- | ---: | ---: | ---: |
| Wide history bound | 94 / 94 | 1 / 94 | Direct country equality, binomial | `8.80e-7` | `1.29e-6` | `3.62e-3` |
| Narrow history bound | 94 / 94 | 3 / 94 | Direct country index 4, beta-binomial | `4.03e-8` | `3.05e-6` | `1.36e-4` |

All four initial starts at each flagged point reported an optimizer stop and remained above the gradient limit. The two leading starts there are separated by less than `1e-6` log units. The archived tables record the selected fit and all initial scores. Refinement applies to the selected start. The origin start IDs represent score rank after sorting. Keep the scores and gradients together when comparing the originals. [Artifact handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7566380304)

## Verification

The [receiving checker](../scripts/check_pilot_profile_starts.py) uses the recorded SHA-256 of `run.toml` and checks its exact `origin.toml`, `profiles.csv` and `multistarts.csv` members. It verifies that the full set of start records agrees with the saved fit indices and the producing script’s rules for reusing the previous finite-concentration fit. The score checks account for up to two accepted refinement steps and the beta-binomial's binomial-limit fallback. The checker reads artifacts and writes a JSON receipt to standard output.

```sh
python -B scripts/check_pilot_profile_starts.py "$PROFILE_DIRECTORY" \
  --run-sha256 "$RUN_SHA256"
```

The receiving wide and narrow `run.toml` hashes are `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` and `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872`. Their JSON receipt hashes are `0106e7aa13a7f5f4d74f20be01535025ad6a526d7cb24acd75960ad5931f1dc4` and `c3f269e68804f96831ffbb1e40b8b8a6f9f0c8b7a0809fe925ad706cede87e88`. The checker reconciled 23 fit groups per run, including each origin. A separate column tally reproduced the stop and gradient counts. Fixtures cover incorrect digests, an incomplete start group, an unexplained decrease in selected score, and an inconsistent binomial-limit selection. All 228 Python fixtures, Julia 1.11.2 setup and the 23 Julia test sets passed.

The originals remain pending. No fitting was rerun and no tuning or holdout outcomes were scored. Torkel can add the original `origin.toml` to each bundle already requested in #65. Will can compare original and receiving start gaps and selected gradients using the matching publisher-recorded hashes. Will and Torkel own the scoring freeze. [Original producing hashes](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#verification-and-artifacts)
