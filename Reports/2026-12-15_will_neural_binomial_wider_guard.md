# Converged neural binomial sensitivity

**Ready for review.** An eight-start search with an absolute weight guard of 12 found a converged four-unit neural binomial fit. Its maximum absolute gradient was `4.18e-8`, and its largest absolute fitted weight was 9.470. Both US locations still scored substantially better under the matched beta-binomial law in 2017.

This empirical M2 follow-up supplies the training likelihoods, matched 2017 scores and convergence for the binomial sensitivity of the provisional shared neural comparator. It stops at the refit and tuning comparison. The standard fitter uses a guard of 10. The explicit experimental setting of 12 changes the search and is written to the training record. [Shared comparator and original sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Fixed-weight diagnostic](2026-12-14_will_neural_binomial_guard_diagnostic.md)

## Training and tuning results

Each fit uses four hidden units, L2 coefficient 0.1, zero weather lag, Japan NB2 with the sentinel-site offset and eight seeded starts. The best-three spread measures the objective range among the best three starts before the selected-fit polish. The gradient criterion is `1e-4` on the full optimizer vector with the existing nuisance parameter transforms.

| Binomial search guard | Penalized objective | L2 penalty | Maximum absolute gradient | Passing initial starts | Best-three spread |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 4320.269 | 21.013 | `1.27` | 0/8 | 144.292 |
| 12 | 4317.175 | 25.047 | `4.18e-8` | 0/8 | 82.518 |

The guard-12 solution's largest absolute weight was 9.470, on the first unit's temperature input. Reconstructing the optimizer coordinates from the saved parameters gave the same objective (`4317.175424799982`) and identical ForwardDiff gradient vectors under both guards, with maximum absolute gradient `4.1824084e-8`. The Okinawa transmission intercept reached its existing transformed upper bound `log(6)`.

| Location | Training weeks | 2017 weeks | Guard-12 binomial training log likelihood | Guard-10 binomial 2017 | Guard-12 binomial 2017 | Guard-10 beta-binomial 2017 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | 52 | −1067.653 | −319.173 | −330.968 | −333.722 |
| Okinawa | 207 | 52 | −841.547 | −316.896 | −310.484 | −284.270 |
| HHS Region 1 | 208 | 52 | −566.522 | −1630.618 | −1562.966 | −226.393 |
| HHS Region 5 | 208 | 52 | −1816.407 | −4118.053 | −4921.166 | −271.837 |

The fixed-fit scorer replayed all three training likelihoods and matched 52 complete native tuning weeks at every location. The converged binomial fit trails beta-binomial by 1,336.57 tuning log units in Region 1 and 4,649.33 in Region 5. This is one seeded search comparison. Torkel can use the converged fit for the M2 observation-law sensitivity and decide whether a wider search is useful for other neural candidates.

## Reproduce

Run at [the fitting commit](https://github.com/will-s-hart/rsv-seasonality/commit/f78dfaaea54a194d2a4fe7f7b3bcaf3d0241495c) with the pinned Julia 1.12.6 environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the staged pilot panel and daily regional weather. Set `BINOMIAL_10` and `BETA_BINOMIAL` to the saved eight-start binomial and four-unit L2 0.1 beta-binomial runs from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408). The two output directories must be fresh.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  - "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$BINOMIAL_12" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_training_fit.jl"))
BLAS.set_num_threads(1)
run_training_fit(ARGS...; variant="shared_neural", japan_law="nb2_offset", pcr_law="binomial",
                 lag=0, locations=collect(IDS), starts=8, iterations=1000, hidden_units=4,
                 l2_penalty=0.1, climate_guard=12.0)
JULIA
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$SCORE_OUTPUT" \
  "$BINOMIAL_10" "$BINOMIAL_12" "$BETA_BINOMIAL"
```

Julia 1.11.2 passed the package setup and root tests. Julia 1.12.6 passed 337 fitting and 14 scorer checks. The fixtures compare the objectives inside the standard guard and check ForwardDiff against central differences when the new guard admits a weight beyond 10.
