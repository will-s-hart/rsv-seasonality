# Regional PCR concentration at saved training predictions

13 December 2026 · [Starting main `346d04c43007ba02c06d4363ef3f5d4e5057f7f2`](https://github.com/will-s-hart/rsv-seasonality/commit/346d04c43007ba02c06d4363ef3f5d4e5057f7f2) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Fitting a separate beta-binomial concentration for each HHS region changes the saved country-equality gap by at most **0.301 training log units** across four fixed-prediction comparisons. Index 4 is the maximum of the same six country points in all four comparisons, with a common concentration and with two regional concentrations. At the saved beta-binomial-fit probabilities, the changes are −0.071 and +0.046 at the wide and narrow opening ceilings. [Saved score comparison](2026-12-13_will_pilot_opening_score_comparison.md) · [Calendar comparator #364](https://github.com/will-s-hart/rsv-seasonality/pull/364)

## Conditional training comparison

Each point uses 208 complete 2013–2016 PCR weeks in each of HHS Regions 1 and 5, with their pinned positive counts and test totals. For each opening ceiling and country point, use each archived PCR probability set in turn. Fit beta-binomial concentration twice at the same weekly probabilities. The common rule maximises the sum over both regions. The regional rule maximises each region’s score separately. Both search the original positive bounds, 0.05 to 1,000,000. Japan keeps the matching saved NB2 means, shape and scores under either rule. The observations, predictions and opening parameters stay fixed in each comparison. [Released input and joint score verification](2026-12-10_will_pilot_joint_training_scores.md)

The equality gap is the maximum joint training log score over the six saved points minus the score at exact country equality, index 1. Both columns use beta-binomial PCR scores. The prediction fit identifies which archived weekly predictions were scored. [Score-law comparison #361](https://github.com/will-s-hart/rsv-seasonality/pull/361)

| Opening ceiling | Saved prediction fit | Common concentration gap | Regional concentration gap | Regional minus common gap |
| --- | --- | ---: | ---: | ---: |
| 0.020 | Beta-binomial | 128.064 | 127.993 | −0.071 |
| 0.005 | Beta-binomial | 122.763 | 122.809 | +0.046 |
| 0.020 | Binomial | 219.843 | 220.144 | +0.301 |
| 0.005 | Binomial | 219.187 | 219.304 | +0.117 |

At equality and index 4 on the wide beta-binomial-fit grid, the fitted common concentrations are 83.454 and 85.604. The regional pairs are 79.610 and 85.408 at equality, then 83.727 and 86.497 at index 4, in Region 1 and 5 order. The regional fits gain 0.087 log units at equality and 0.016 at index 4. Their difference lowers the joint gap by 0.071. Across all 24 saved points and prediction fits, the two regional concentrations gain at most 0.744 log units over the common concentration. All 72 concentration fits are interior to the recorded bounds.

The result puts a scale on regional concentration freedom for these saved predictions. Torkel can supply the original producing records before matched renewal refits. Will and Torkel can then compare common and regional nuisance freedom on common native keys with the same observation and opening rules. The narrow saved beta-binomial maximum still has its recorded gradient flag. The analysis freeze and final evaluation remain pending. [Fit diagnostics](2026-12-13_will_pilot_opening_score_comparison.md) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Supply the released staged panel and regional weather file and the two archived receiving directories. The command verifies the run records, matched settings, release input bytes, native intervals and both score members at every point before estimating the conditional concentrations. It searches 129 log-spaced values, refines each bracketed peak and compares the result with both endpoints. The receipt includes fit diagnostics, per-region scores, concentrations and the joint gaps. [Receiving directories and published run pins](2026-12-10_will_pilot_joint_training_scores.md#reproduce)

```sh
python3 -B scripts/compare_pilot_receiving_pcr_concentration.py \
    "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$WIDE_PROFILE_DIR" "$NARROW_PROFILE_DIR" \
    --wide-run-sha256 948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94 \
    --narrow-run-sha256 fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872
```

Both replays produced SHA-256 `9d575d47e9d46d204f4b74953aa211a0ccaa7e58d1b16fe9a92bdfd56f204e31` with NumPy 2.3.5 and SciPy 1.17.0. An independent native-key join and bracketed derivative calculation reproduced 72 concentration fits and 19,968 weekly PCR score instances, with maximum differences of `1.55e-10` log units in a regional or joint total and `1.34e-6` on the log-concentration scale. The independently recomputed common concentrations from the beta-binomial-fit predictions agree with the archived values within `8.59e-7`. [PCR and Japan score verifier](../scripts/verify_pilot_joint_profile_scores.py)
