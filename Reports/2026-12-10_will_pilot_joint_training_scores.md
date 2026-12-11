# Verify the four-location totals in the first training profiles

10 December 2026 · Starting GitHub main `dbbfaec5bcad0674848e51a7b34867bc1444405f` · [Training profile issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

A single receiving check now reconciles the selected Japanese NB2 and US PCR contributions to the exact four-location log score in each fit's profile row. It reproduces all **9,960 weekly log masses** in the two preserved receiving runs across 12 selected fits. The largest weekly discrepancy is `7.68e-12` log units and the largest total discrepancy is `2.78e-11`. The two gradient flags remain in the receipt. [Published receiving run and panel pins](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

The verifier accepts an independently supplied `run.toml` digest and pins the profile table, native keys and both score members for each selected fit. The same released panel supplies all 830 native weeks per fit. Each selected fit includes 414 Japan intervals and 416 US intervals. For the 4,992 US weeks across the selected fits, the PCR projection must agree with the all-location report on counts, reported tests and stored log mass. The conditional positive-test probability must agree with the saved expected positive tests under the declared reported-test background. The score sum uses recomputed full weekly log masses.

| Receiving run | Weak-axis origin, binomial / beta-binomial | Country equality, binomial / beta-binomial | Country-axis maxima, binomial / beta-binomial |
| --- | ---: | ---: | ---: |
| Wide opening-history bound | −5,290.55 / −3,370.83 | −5,568.60 / −3,499.18 | −5,290.55 / −3,371.12 |
| Narrow opening-history bound | −5,316.47 / −3,380.47 | −5,596.44 / −3,503.67 | −5,316.47 / −3,380.91 |

The wide country-equality binomial fit has maximum gradient `3.62e-3`. The narrow country-maximum beta-binomial fit has `1.36e-4`. The receipt retains both flags alongside the regional scores. The run files are the receiving replays, whose optimizer flags differ from the producing report. The check uses saved predictions, the baseline training screen and reported tests as the PCR background. The original producing bundles, nuisance-setting decision and joint freeze remain open. [Producing draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Independent disposition](https://github.com/will-s-hart/rsv-seasonality/pull/212#issuecomment-7578293886)

## Reproduce

```sh
python -B scripts/verify_pilot_joint_profile_scores.py PANEL RUN_DIRECTORY \
  --run-sha256 INDEPENDENT_RUN_TOML_SHA256
```

| Receiving run | Independently supplied run SHA-256 | JSON receipt SHA-256 |
| --- | --- | --- |
| Wide | `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` | `ff044a5950ec7b6c786193a104f0ee6c464ac88c636acd9a7cf0dfca5e4f7aef` |
| Narrow | `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872` | `2acce5e0ee9965b187f770c9f00a966731f456e61ba58706b45071bdad5de2d9` |

The fixtures reject changes to a profile total, US all-location counts, US reported log masses and the saved mean after rehashing the affected members and run record. An alternate background declaration also fails this command. All 265 Python fixtures and Julia 1.11.2 setup passed. Validation covered the receiving score files and the release panel digests. Daily propagation and parameter fitting remain with the producing replay, and the held outcomes were unused.

Torkel can supply the original files and published run digests requested in #65, including both score-member types. Will can run this reconciliation on the original selected fits and attach the separate input preflight and convergence checks. Will and Torkel own the joint scoring freeze. [Producing handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7566380304) · [Input preflight](2026-12-10_will_training_profile_input_receipt.md) · [Release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
