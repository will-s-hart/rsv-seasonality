# Verify the paired PCR reporting scores on common training weeks

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The verifier reconciled 416 baseline PCR scores per law on the SHA-pinned panel. It also reconciled 380 scores per law under the 100-test floor. Both files must contain the exact selected native weeks with the same reported positives and tests as the panel. The command independently recomputes the full log probabilities and reports separate Region 1 and Region 5 sums and their differences. [Score files and replay command](../notes/pilot/pilot-geographic-holdouts.md#verify-paired-pcr-log-probabilities)

| Training screen | Region 1 weeks | Region 1 tests | Region 5 weeks | Region 5 tests |
| --- | ---: | ---: | ---: | ---: |
| Baseline | 208 | 53,365 | 208 | 344,733 |
| 100-test floor | 172 | 51,774 | 208 | 344,733 |

The verification uses the [existing training export](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) and the weekly panel pin `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. It rejects missing, duplicate or unexpected weeks, changed counts, and disagreement between the emitted and recomputed log mass. The binomial calculation uses the exact integer binomial coefficient. The beta-binomial adds the logarithms of the corresponding rising-factorial corrections, allowing the same calculation to cover finite concentration and the explicitly supplied binomial limit. The tolerance is `1e-7` absolute or `1e-12` relative per weekly log probability.

### Verification

Julia 1.11.2 supplied reference log probabilities on the verified training counts, with illustrative binomial probabilities 0.08 and 0.12 in Regions 1 and 5. The finite-concentration reference used 0.09 and 0.13 and shared concentration 350. The largest disagreement across both screens was `1.37e-12` log units for binomial and `4.10e-12` for beta-binomial. The baseline receipt SHA-256 is `b06e32bc7aa3c043760175a03b099421c665bf8d77659d531dead148486d1e08`. The 100-test receipt SHA-256 is `dda15d83025095315c8c4c8293d3db98e5d0a5a151d1e84c22bdb59e30b0be9b`. A separately calculated 576-case check against SciPy covered both laws, zero and all positives, probabilities from 0.0001 to 0.9999, test volumes up to 5,000 and finite concentrations from `1e-6` to `1e5`. The maximum log probability difference was `6.03e-10`.

Fixtures exercise a telescoping beta-binomial mass, ordinary and degenerate binomial probabilities, the binomial limit, row-order independence and rejection of incorrect scores, keys, counts and input pins. A pair mixing baseline and screened files failed before publishing a receipt and reported the 36 missing Region 1 intervals. The baseline receipt reproduced byte for byte. All 227 Python fixtures passed, and Julia 1.10.14 and 1.11.2 passed setup and all 23 Julia test sets. The reference probabilities were chosen to check the score interface. Estimation of the empirical probabilities, concentration and climate contrast remains with the actual profile.

### Profile handoff

Torkel can emit the two CSVs directly from the observed likelihood summation at the common zero coordinate and at the two per-law optima. Keep the screen, lag, opening and background settings, coordinates and shared fitted concentration with those files. Will can reconcile each pair against the pinned panel and attach the separate Japan–US native key and exposure receipt. The actual fits and the joint freeze remain pending. The receipt covers PCR training scores. Evaluation outcomes remain reserved. [Proposed profile #199](https://github.com/will-s-hart/rsv-seasonality/pull/199) · [Release protocol #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
