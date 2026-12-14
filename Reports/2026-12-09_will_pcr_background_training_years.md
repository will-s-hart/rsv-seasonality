# PCR background shape across pilot training years

9 December 2026 · Starting main `cc793aa23854900812343f364c732eb87a81f95e` · [Likelihood profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Both seasonal-share proxies reduced median absolute log-background error relative to total tests in all 16 region, training-year and screen comparisons. Both also reduced the pooled 90th-percentile error for each region and screen after a separate background level was fitted on the other training years. On the baseline weeks, that upper-tail error fell from 0.1034 to 0.0415 in HHS Region 1 and from 0.1286 to 0.0368 in Region 5 under the same-region share. The partner share produced 0.0454 and 0.0376, respectively. [Earlier donor analysis](../notes/pilot/pilot-donor-pcr-background.md)

| Screen | HHS region | Weeks | PCR tests | Total tests | Same-region share | Partner share |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Baseline | 1 | 208 | 53,365 | 0.0181 / 0.1034 | 0.0079 / 0.0415 | 0.0085 / 0.0454 |
| Baseline | 5 | 208 | 344,733 | 0.0230 / 0.1286 | 0.0060 / 0.0368 | 0.0067 / 0.0376 |
| 100 tests | 1 | 172 | 51,774 | 0.0233 / 0.0996 | 0.0083 / 0.0408 | 0.0106 / 0.0416 |
| 100 tests | 5 | 208 | 344,733 | 0.0230 / 0.1286 | 0.0060 / 0.0368 | 0.0067 / 0.0375 |

The last three columns give the median and 90th percentile of the absolute, level-adjusted log errors pooled over the four separately predicted years. The same-region share gave a lower adjusted median than the partner share in 12 of 16 comparisons. The two screens reuse many weeks. The 100-test floor removes 36 Region 1 weeks and keeps every Region 5 week, so it changes the Region 1 fit used as the Region 5 partner proxy. Region 5's own reference and comparison weeks stay identical. [Training denominator receipt](2026-12-09_will_pilot_training_denominators.md)

## Comparison

In turn, omit the weeks with midpoints in each year from 2013 through 2016 from both regions. On the remaining complete native weeks, fit the intercept and annual sine–cosine pair for each region's PCR-positive share by binomial likelihood. For each comparison week use the reported test total `N` as the first background proxy. The two share proxies multiply `N` by the fitted negative shares from the same region and its partner. Apply the 100-test floor independently to each region when making the screened comparison. Compare all three methods on the same weeks for that region and screen. [Fitting export](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

For each proxy `B`, fit one local log-level adjustment as the median of `log((N-Y)/B)` on the same region's reference years, where `Y` is reported positives. Hold the adjustment fixed when comparing the adjusted background to reported negatives `N-Y` in the omitted year. This isolates week-to-week background shape from a constant offset. The conditional positivity model can absorb such an offset with the same multiplier on the positive scale. All count calculations use the 2013–2016 training intervals, and each comparison can use reference years on either side of the omitted year. [Conditional positivity link](../notes/modelling-methodology.md#daily-renewal-implementation)

The seasonal correction is a candidate sensitivity for the proposed all-location training profile. Will and Torkel can choose the background rule and keep it fixed across the paired binomial and beta-binomial fits, with one local odds scale refit under each family. A secondary comparison can repeat the paired fit with the alternative background to see whether weak-direction results depend on the offset shape. The seasonal fit uses reporting data and could absorb genuine seasonal variation in positivity, so the smaller negative-volume error alone cannot decide the renewal observation model. The partner correction requires a retained PCR stream, and the Japan-to-US direction still needs a separate rule. [Torkel's proposed profile](https://github.com/will-s-hart/rsv-seasonality/blob/481c6aaa43373f5cff2c2686b0340533c8a28af3/Reports/2026-12-09_torkel_codex.md) · [Joint freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Replay

Use the pinned [pilot bundle](../data/README.md#receiving-check-for-the-four-location-pilot) and Python 3.12.14 with NumPy 2.3.5 and SciPy 1.17.0.

```sh
python -B scripts/audit_pilot_pcr_background_years.py "$PILOT_BUNDLE" > results/pcr-background-years.json
```

The staged weekly SHA-256 was `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` and the JSON receipt reproduced byte for byte at `49884b7a3f589cfebb8464eaa5ae06ab0dfb188f4539428d19cb951f5e6c5677`. A direct read of the CDC release pinned at `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc` matched all 416 baseline and 380 screened date and count pairs. An independent Newton solver reproduced each fitted coefficient within 8.8e-8 and the level adjustments and error summaries within 4.7e-9. Changing both regions' counts in the omitted year left the fitted coefficients and levels identical and changed the diagnostic errors in all 48 combinations of region, year, screen and proxy.

The command rejected an altered weekly file before emitting a receipt. All 223 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed.
