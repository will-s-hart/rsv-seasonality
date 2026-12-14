# Verify calibrated observation parameters on fixed predictions

14 December 2026 · [Starting main `49803ce1b80c06944b93a97248f5c1a8c5707631`](https://github.com/will-s-hart/rsv-seasonality/commit/49803ce1b80c06944b93a97248f5c1a8c5707631) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The calibration receiving check now verifies the fitted multiplier and the adjusted weekly distributions. It first checks the released target exposure and exact screened 2013–2016 observations against the fixed prediction and independently pinned run records. It then solves the calibration score equation separately for each held location and checks the adjustment on every complete evaluation interval. For Japan it multiplies each NB2 mean and preserves the fixed shape. For US PCR it multiplies the binomial odds. Evaluation outcomes are excluded from the calculation. [Calibration input receipt #283](https://github.com/will-s-hart/rsv-seasonality/pull/283) · [One-multiplier fitter #281](https://github.com/will-s-hart/rsv-seasonality/pull/281)

The independent check decodes the same binary64 distribution parameters as the Julia fitter and uses 60-digit decimal arithmetic for the score. For NB2 the log-scale score is the sum of the count minus the adjusted mean, weighted by the fixed shape divided by shape plus adjusted mean. For binomial it is the sum of detections minus adjusted expected detections. The verifier requires an interior root in the recorded log bounds and compares the reported log multiplier to the recomputed root within \(10^{-9}\). The comparison of adjusted means uses relative tolerance \(10^{-12}\). The probability check scales that tolerance by the smaller probability tail. It also accepts the correctly rounded binary64 reference and either adjacent interior value. This accounts for the rounding of Julia’s intermediate operations. Evaluation weeks with a structural zero mean or a boundary probability retain it. Exact shape preservation, input and output coverage, each run digest and the adjusted file digest are checked separately.

## Reproduction

Use `target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration` in both distribution files. Leave unused parameter columns empty. The producer pins the fixed file with a row for each complete training and evaluation interval in the target exposure. The calibration run retains its existing provenance fields and adds `calibrated_parameters_sha256` and one `[multipliers.LOCATION]` table per target location, with `multiplier` and `log_bounds = [lower, upper]`. The adjusted file contains every complete target evaluation interval. Apply any evaluation screen afterward on the common scoring keys. [Receiving command](../scripts/verify_pilot_calibration_parameters.py) · [Target calibration exports](../notes/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

```sh
python3 -B scripts/verify_pilot_calibration_parameters.py "$PILOT_BUNDLE" \
    --target hhs5 --screen baseline --prediction "$FIXED_DISTRIBUTIONS" \
    --prediction-exposure "$TARGET_EXPOSURE" --producer-run "$PRODUCER" \
    --producer-run-sha256 "$PRODUCER_PIN" --calibration-observations "$CALIBRATION_OBSERVATIONS" \
    --calibration-run "$CALIBRATION_RUN" --calibration-run-sha256 "$CALIBRATION_PIN" \
    --calibrated-parameters "$ADJUSTED_DISTRIBUTIONS"

PYTHONPATH=scripts python3 -B -m unittest scripts/test_verify_pilot_calibration_parameters.py
```

The synthetic country-fold tests give the two locations different multipliers and verify all 414 evaluation parameter rows with their evaluation count fields withheld. Repinned changes to means, shape, probabilities or the reported fit fail. The fixtures also reject missing or duplicated intervals, a missing location setting and a bracket without a root. A two-week example checks the analytic root \(\sqrt{2}\) with binomial probabilities near opposite boundaries. [Synthetic fixtures](../scripts/test_verify_pilot_calibration_parameters.py)

The independent review reproduced a false rejection with fixed probability `0.99999997` and multiplier four. Julia emitted `0.9999999924999999`, one representable step above the correctly rounded reference `0.9999999924999998`. The updated fixture accepts this full repinned receipt and the Julia result for fixed probability `3e-8`. It rejects the upper-tail value two steps from the reference, a changed lower-tail value and an interior row replaced by either boundary. The verifier also accepts the adjacent Julia subnormal output for fixed probability `2.5e-310` and multiplier `0.125`. [Independent finding](https://github.com/will-s-hart/rsv-seasonality/pull/375#issuecomment-7688534932)

A separate sweep repeated the fixture generator for all 36 target and screen combinations. The released Julia `fit_observation_scale` and `scale_observation` functions independently reproduced 48 fitted multipliers and all 4,968 adjusted evaluation parameters. The largest log-multiplier difference was \(2.75\times10^{-11}\). All adjusted values matched, including every NB2 shape. [Julia fitter](../src/observation_link.jl)

Torkel can provide the fixed weekly distributions with their producing records. Will and Torkel can approve the eligible folds, likelihood families, bounds and access order in #108. Will can then check the actual calibration output before its evaluation scores are reconciled. This verification covers the NB2 and binomial pathway implemented in #281. Beta-binomial calibration has a separate bounded score fit and needs its own verification. [Freeze packet](../notes/pilot-freeze-packet.md) · [Bounded beta-binomial fit](2026-12-12_will_pilot_beta_binomial_bounded_fit.md)
