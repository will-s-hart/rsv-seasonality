**Ready for review**

# Produce the fixed same-country blind distributions

This prepares the geographic scoring checklist in [M5 #426](https://github.com/will-s-hart/rsv-seasonality/issues/426). It stacks on the [temporal producer at `7d41035`](https://github.com/will-s-hart/rsv-seasonality/commit/7d41035c398165f10344331582dd9676d44c4ae4). Each comparator reads the independently pinned saved fit and matching training recipe, then applies the approved [same-country donor rule](https://github.com/will-s-hart/rsv-seasonality/pull/411) to the outcome-free target inputs. The donor's opening fractions and reporting scale apply to the target's population and exposure. The model uses the fitted calendar phase or retained weather reference. The run records the donor, input pins and both distribution digests. [Producer command](../scripts/README.md#produce-the-same-country-blind-distributions)

In the synthetic fixture, direct daily replay matched the two calibration and two evaluation distributions for each of the eight target and model pairs. The test covers mismatched fold rejection and confirms that the evaluation-only CSV preserves the exact row text and native order of the corresponding slice of `distributions.csv`. The [configured calibration](https://github.com/will-s-hart/rsv-seasonality/pull/438) accepted both blind role records in Hokkaido and HHS Region 1. The [configured scorer](https://github.com/will-s-hart/rsv-seasonality/pull/434) matched all 16 expected synthetic weekly log masses across both roles and modes. Synthetic inputs exercise the NB2 and beta-binomial paths.

Run the fixture using Julia 1.12.6. For the producer-only check, omit both script path arguments. The optional integration replay reads the scripts from separate checkouts at `73e53c5` and `f1c1482` and provides the calibration receiver its synthetic inventory in a disposable worktree.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  test/pilot_same_country_predictions.jl \
  "$CALIBRATION_CHECKOUT/scripts/pilot_target_calibration.jl" \
  "$SCORER_CHECKOUT/scripts/pilot_evaluation_score.jl"
```

The work stops at same-country distribution production and synthetic scoring. Torkel can produce empirical blind distributions once the freeze is tagged and the owners select the saved fit pins. Will can then release target calibration counts in the agreed order. Cross-country eligibility remains pending in [M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108).

Run: 2026-12-17 01:00
