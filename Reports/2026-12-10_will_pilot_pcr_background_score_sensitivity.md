# PCR background sensitivity at saved training predictions

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Replacing reported PCR tests with the training-derived seasonal background lowered the normalized training log score in both regions at every saved reference compared here. The difference remained after refitting one constant reporting level per region. At the two reference points in the wide receiving run, the reduction after level adjustment was 70.66 to 86.48 log units under the binomial and 3.81 to 17.12 under the beta-binomial. The same test counts remained the trial denominators. [Candidate background export #205](https://github.com/will-s-hart/rsv-seasonality/pull/205) · [Receiving training replays](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

| Opening-history bound | Reference point | PCR law | Seasonal minus reported-test score at saved level | Seasonal minus reported-test score after refitting levels |
| --- | --- | --- | ---: | ---: |
| Wide | Weak-axis origin | Binomial | −237.70 | −70.66 |
| Wide | Weak-axis origin | Beta-binomial | −10.84 | −3.81 |
| Wide | Direct country equality | Binomial | −254.88 | −86.48 |
| Wide | Direct country equality | Beta-binomial | −25.63 | −17.12 |
| Narrow | Weak-axis origin | Binomial | −240.62 | −73.46 |
| Narrow | Weak-axis origin | Beta-binomial | −11.76 | −4.73 |
| Narrow | Direct country equality | Binomial | −257.78 | −89.25 |
| Narrow | Direct country equality | Beta-binomial | −25.80 | −17.33 |

The sums use 208 complete training weeks in each of HHS Regions 1 and 5, with 53,365 and 344,733 reported tests respectively. Replacing background `N` with the seasonal candidate `B` adds `log(N/B)` to the saved log odds. For each column, the checker examines an evenly spaced grid of 101 log-level values on [−2, 2] and refines within the neighbours of its best point. The fitted finite concentration stays at the saved value. The table compares candidate columns on fixed weekly prediction trajectories, with each trajectory originating from a fit using the reported-test background. The result documents the local score sensitivity around those fits. Selecting a background would require refitting the full model under both candidates and evaluating the agreed scoring protocol. [Reporting comparison plan](../notes/pilot/pilot-donor-pcr-background.md)

## Reproduction and checks

Use the [baseline export command at #205’s exact head](https://github.com/will-s-hart/rsv-seasonality/blob/1337e4ea723fbce0172dcda299578dded929189d/Reports/2026-12-09_will_pcr_background_offsets.md#reproduction), the pinned four-location panel and the original receiving profile artifacts from the [9 December replay](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles). The [score checker](../scripts/audit_pilot_pcr_background_scores.py) verifies the run and member hashes, the test and positive counts on the exact native training keys, and the normalized weekly log masses at the saved reported-test background. Run separately for each receiving run.

```sh
python -B scripts/audit_pilot_pcr_background_scores.py \
  "$PROFILE_DIRECTORY" "$PILOT_BUNDLE" "$PCR_BACKGROUND_CSV" \
  --run-sha256 "$RUN_SHA256" \
  --offset-sha256 7fad06b771405e76b674b029fcd33957f93d8de162c9ae5cfc88b59b313a6948
```

The replay verified 3,328 weekly masses. Their maximum absolute difference from the emitter was `2.31e-11` log units. A separate bounded fit reproduced the 16 regional score differences to six decimals. An illustrative constant log-odds shift was absorbed by the reporting level in both laws, and a mismatched offset SHA-256 failed before emitting a receipt. Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0 reproduced both JSON receipts byte for byte. The wide SHA-256 is `20b46a7838a3bc487ec26f52a98d5b9d64b976660bc6d8b0b8cb3d732a83d3b6` and the narrow SHA-256 is `5485dcc41018271caae57a55d632e3f0ed74d527b208148913c1cdb2b6c3dcda`.

The original producing files remain pending. The receiving wide binomial equality point remains above the strict gradient criterion. Both runs were used only for this training diagnostic. Torkel can use both offset columns in separate refits on the same native weeks and record the background-column digest and convergence flags. Will can reconcile the resulting regional scores and limit interpretation to the agreed observation assumptions. [Artifact handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7571353175)
