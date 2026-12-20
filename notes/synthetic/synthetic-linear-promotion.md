# Neural promotion under a known linear weather response

**Keep harmonics and zero-lag linear weather as the primary comparison.** The leading neural setting passed the positive-control recovery test but fell 2.56 log units short on the two-country tuning comparison. The [M3 promotion rule](../decisions.md#neural-promotion-and-setting), settled with the freeze, requires both tests.

[17 December handoff](../../reports/2026-12-17_torkel_codex.md) · [PR #436](https://github.com/will-s-hart/rsv-seasonality/pull/436) · [M3 #425](https://github.com/will-s-hart/rsv-seasonality/issues/425)

## Empirical prediction test

All six [baseline fits](../../reports/2026-12-14_will_pilot_comparator_scores.md) met the maximum absolute gradient limit of `1e-4`. At each location subtract the higher simple-model score on the same 52 complete 2017 weeks. Take the best location in each country and the smaller of those gains, keeping the **same setting** in both countries. This avoids pooling the observation streams. Linear led harmonics everywhere. The following differences use rounded published scores.

| Units | L2 | Best Japan gain | Best US gain | Two-country gain |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 0.1 | −5.51 | −12.54 | −12.54 |
| 2 | 1 | −21.60 | −7.25 | −21.60 |
| 4 | 0.1 | +62.61 | −2.56 | −2.56 |
| 4 | 1 | +14.43 | −2.62 | −2.62 |

For four units and L2 0.1, the Japanese gain comes from Hokkaido. Okinawa lost 67.75. Region 5 had the smaller US loss and Region 1 lost 11.04. The [24-start sensitivity](../../reports/2026-12-15_will_pilot_retained_fold_fits.md) leaves linear ahead of harmonics in every location, so the better simple comparator stays the same.

## Synthetic controls on pilot weather

The [null grids](../../reports/2026-12-15_will_pilot_neural_promotion.md) gave maxima of −1.305 for harmonics and −5.948 with the Japanese reporting shift. Seven of ten grids qualified in each scenario. Flooring the larger maximum at zero gives a **strictly positive** gain requirement. Even including the six flagged grids, none of the 20 cleared zero. This descriptive threshold gives no calibrated false-promotion probability.

The [four-unit neural positive control](../../reports/2026-12-15_will_pilot_four_unit_recovery.md) tests recovery separately. On nine draws where all three fits passed, the neural model had lower median within-location centred log-response RMSE than both simple fits at **all four** locations. In geographic order (Hokkaido, Okinawa, Regions 1 and 5), its medians were 0.0447, 0.0456, 0.0696 and 0.0598. The better simple medians were 0.2331, 0.2180, 0.2867 and 0.2484. The same fixed setting cleared zero on all nine draws. This check does not estimate power for selection across four settings.

### What happens when the generating response is linear?

In the [ten-draw fitted-linear control](https://github.com/will-s-hart/rsv-seasonality/blob/d369db379dceef64cc825bf26df477a20305d389/reports/2026-12-16_will_fitted_linear_promotion_extension.md), draws 4 and 6 failed the full-grid gradient check. Four of the eight qualifying grids cleared zero. The table pairs each winning setting with its own error ratios from the same draw. Ratios above one mean that linear recovered the response more closely.

| Draw | Winning units | L2 | Two-country gain | Neural / linear RMSE across locations |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 2 | 0.1 | +0.028 | 1.813–3.314 |
| 8 | 2 | 1 | +0.050 | 0.907–1.731 |
| 9 | 4 | 0.1 | +0.334 | 2.315–8.639 |
| 10 | 4 | 0.1 | +0.538 | 8.019–9.721 |

**Draws 9 and 10 show why both checks can pass under linear truth.** Each selected the four-unit setting that passed the separate neural positive control above. Yet its error exceeded linear’s in all eight location–draw comparisons. The recovery check asks whether a setting can recover a known neural response. It cannot tell us whether a particular tuning win came from nonlinear weather effects. The linear draws do not set the threshold or estimate a general false-promotion rate.

The converse also matters. In the [neural teacher grid](https://github.com/will-s-hart/rsv-seasonality/blob/5046861d5e90ac3c351281f60039cb69dd5e03bc/reports/2026-12-17_will_pilot_positive_grid.md), two of the first three grids qualified. Both winners beat the simple fits on response error in every location. On draw 1 the two-unit winner gained +1.957 against +1.598 for the four-unit teacher setting, yet had 4.21–7.95 times that setting’s error. The [training-only refinement of neural draw 9](https://github.com/will-s-hart/rsv-seasonality/blob/210ee0c8d953c5a76eccaa51f9059fbb7db37284/reports/2026-12-17_will_four_unit_draw9_convergence.md) brings the fixed setting to 40 recovery wins in 40 comparisons as a sensitivity. The primary medians above retain the nine originally qualifying draws.

## Can a truly linear response clear the prediction threshold?

**Yes.** The [constructed stress test](../../scripts/synthetic_linear_promotion.jl) uses synthetic weather, demography, exposures and weekly counts throughout. The generating log response is `−0.10 T − 0.05 q` in training-standardised units. All fits use 830 training weeks, followed by 52 complete tuning weeks per location. The table gives the original Julia 1.13.5 results from [the first experiment](https://github.com/will-s-hart/rsv-seasonality/commit/e3c72c2dd6e18d758da3254321905c23b892afcc).

| Draw | Fits passing out of six | Best two-country gain | Four units, L2 0.1 only | Largest best-three objective spread |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | −0.722 | flagged | 1.489 |
| 2 | 6 | +0.491 | +0.491 | 0.311 |
| 3 | 5 | +0.065 | −4.193 | 0.0000012 |
| 4 | 5 | −0.084 | −0.163 | 0.245 |
| 5 | 5 | +0.485 | +0.485 | 1.155 |

**Only draw 2 qualified for grid selection.** Its four-unit model gained 0.607 and 0.491 in the northern Japan and north-eastern US examples, and lost 0.833 and 0.314 at their partners. Its centred daily response RMSE was **6.4 to 17.6 times** the linear fit’s error. The two-country statistic rewards the best location in each country and can hide losses at the other two. The gain alone cannot establish nonlinearity. A positive control checks what the method can recover under a known neural response. It cannot rule out such wins under linear truth.

**Optimisation sensitivity.** Spread means the third-lowest minus the lowest of eight start objectives before final polish, maximised across six fits. The [independent Julia 1.12.6 replay](https://github.com/will-s-hart/rsv-seasonality/pull/430#issuecomment-7748416924) found **0.3513** for draw 2 (four units, L2 0.1), compared with **0.311** on Julia 1.13.5. It reproduced six passing fits, +0.4914 and the rounded RMSE ratio range. Treat the spread as version-specific. The comparison does not isolate a cause.

## Three additional synthetic weather histories

The first 16 December run varied the weather seed as well as the observation seed for draws 6–8. The [generator](../../scripts/synthetic_two_country.jl), linear coefficients, likelihoods, calendars and eight-start search stayed fixed. These are separate illustrations of sensitivity to the constructed histories. They do not isolate the effect of changing weather alone.

| Draw | Weather seed | Fits passing | Best two-country gain | Fixed four-unit gain | Largest best-three spread |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 6 | 202612161 | 6/6 | −0.166 | −2.817 | 0.260 |
| 7 | 202612162 | 6/6 | +0.056 | −2.116 | 0.835 |
| 8 | 202612163 | 5/6 | ineligible | +0.372 | 0.214 |

On draw 8 the two-unit fit with L2 0.1 had maximum absolute gradient `4.82e-4`. The fixed comparison with four units and L2 0.1 was eligible on all three draws because that fit and both simple fits passed. Linear had lower response RMSE in all 12 fixed comparisons. These constructed draws stay outside the pilot null calibration.

### Draw 7 replay

All six fits passed on Julia 1.13.5. The largest absolute gradient was `4.19e-6`. The two-unit model with L2 1 won the grid with a two-country gain of +0.0557, while the fixed four-unit model with L2 0.1 scored −2.1164 on the same measure. Each row below uses 52 tuning weeks for the score and 1,461 training days for the centred log-response error. The location names refer to illustrative climates.

| Synthetic location | Winning setting’s gain over better simple fit | Linear RMSE | Winning neural RMSE | Neural / linear RMSE |
| --- | ---: | ---: | ---: | ---: |
| Northern Japan | −0.7903 | 0.00181 | 0.00863 | 4.76 |
| Southern Japan | +0.0557 | 0.00356 | 0.01483 | 4.16 |
| North-eastern US | +1.2377 | 0.00168 | 0.01214 | 7.24 |
| Midwestern US | −0.4025 | 0.00194 | 0.01042 | 5.36 |

The two positive gains determine the result even though the other two locations lose. The neural fit has higher response error in every location. Selection across settings can therefore clear zero when the fixed four-unit comparison fails. With only two eligible new grids, this result supports no estimate of a false-promotion rate.

**Checks.** The original Julia 1.13.5 run replayed all 30 penalised training objectives within `1e-6` and checked population balance. It passed setup, the root suite, the training profile, both recovery suites and 53 fixture assertions. The 1.12.6 check above is the reviewer’s targeted replay. The first 16 December run replayed draw 2 on the new base, then used the optional weather seed for draws 6–8. It recorded successful objective and population balance checks for all 24 fits. No held outcomes were used. The [M4 approval](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) retains both criteria.

## Reproducing the constructed comparisons

<details>
<summary>Julia commands and summary</summary>

From the repository root, instantiate the [pilot profile](../../environments/pilot-profile/README.md). Set `OUT` to a fresh output directory. For a snapshot without Git metadata, set `RSV_SOURCE_COMMIT` to its source commit. The default weather seed is 202612150. Observation seeds start at 202612151, and each fit uses optimiser seed 20261209 with eight starts. Run the first loop for the original series and the second for the additional histories. For the [17 December replay](../../reports/2026-12-17_torkel_codex.md), run the two fit commands in that report instead of the loops and replace `1 2 3 4 5 6 7 8` after `"$OUT"` in the summary command with `2 7`.

```sh
for i in 1 2 3 4 5; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_linear_promotion.jl "$OUT" "$i" "$i" || exit 1
done
for i in 6 7 8; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_linear_promotion.jl "$OUT" "$i" "$i" "$((202612155+i))" || exit 1
done
julia --startup-file=no --project=environments/pilot-profile - "$OUT" 1 2 3 4 5 6 7 8 <<'JULIA'
using TOML
for i in parse.(Int, ARGS[2:end])
    d = joinpath(ARGS[1], "replicate-$i")
    run = TOML.parsefile(joinpath(d, "run.toml"))
    fits = run["fit_diagnostics"]
    rows = split.(readlines(joinpath(d, "locations.csv"))[2:end], ',')
    scores = reshape([parse(Float64, r[8]) for r in rows], 4, :)
    errors = reshape([parse(Float64, r[10]) for r in rows], 4, :)
    gains = scores[:, 3:end] .- maximum(scores[:, 1:2]; dims=2)
    joint = vec(minimum(vcat(maximum(gains[1:2, :]; dims=1),
                              maximum(gains[3:4, :]; dims=1)); dims=1))
    @assert maximum(joint) == run["same_setting_both_countries_gain"]
    pass = [f["converged"] for f in fits]
    spreads = map(fits) do f
        v = sort([s["objective"] for s in f["starts"]])
        v[3] - v[1]
    end
    println(i, " pass ", pass, " joint ", joint, " spread ", findmax(spreads))
    if all(pass)
        k = 2 + argmax(joint)
        println("  winner ", (fits[k]["hidden_units"], fits[k]["l2_penalty"]),
                " gains ", gains[:, k-2], " RMSE ratios ", errors[:, k] ./ errors[:, 2])
        println("  linear and winning RMSE ", errors[:, [2, k]],
                " largest gradient ", maximum(f["gradient_maximum"] for f in fits))
    end
    if all(pass[[1, 2, end]])
        println("  fixed gains ", gains[:, end], " RMSE ratios ", errors[:, end] ./ errors[:, 2])
    end
end
JULIA
```

The columns are harmonics, linear, then shared neural in [grid order](../../scripts/pilot_recovery_grid_summary.jl). The last column has four units and L2 0.1. The output shows the convergence flags, four two-country gains and largest start spread with its column index. The winner line gives local gains and neural-to-linear RMSE ratios when all six fits pass. The fixed line requires both simple fits and the four-unit L2 0.1 fit to pass.

</details>
