**Ready for review**

# Should the shared neural response replace a simpler comparator?

**Keep harmonics and zero-lag linear weather as the primary comparison.** The best shared-neural setting beat harmonics by 27.21 log units on the two-country measure. It fell 2.56 short against linear weather, which led harmonics everywhere. The proposed rule requires a gain **strictly above zero** in at least one location in *each* country with the *same* setting. The 2017 evidence fails that test.

15 December 2026 · Base `main` at `d9607ebdf1c535afd7e62c0da0ecc82534a6814e` · [M3 #425](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [Proposed decision for M4](../notes/decisions.md#proposed)

## Empirical tuning comparison

For each setting, take the best local gain in Japan and in the US, then take the smaller of those gains. This keeps the weekly observation scales separate. Each location contributes 52 complete 2017 weeks after training on 2013–2016. The table uses rounded [M2 scores](2026-12-14_will_pilot_comparator_scores.md). All six baseline fits passed the maximum absolute gradient limit of `1e-4`.

| Units | L2 | Both countries vs harmonics | Best Japan vs linear | Best US vs linear | Both countries vs linear |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | 0.1 | +15.11 | −5.51 | −12.54 | −12.54 |
| 2 | 1 | +16.58 | −21.60 | −7.25 | −21.60 |
| 4 | 0.1 | +27.21 | +62.61 | −2.56 | −2.56 |
| 4 | 1 | +4.66 | +14.43 | −2.62 | −2.62 |

For four units and L2 0.1, Hokkaido supplies the Japanese gain. Okinawa loses 67.75. Region 5 supplies the smaller US loss, with Region 1 down 11.04. A pass can still conceal losses in two locations. The country-mixed readout stays secondary and outside this four-setting search.

## Synthetic evidence and limits

The [pilot null grids](2026-12-15_will_pilot_neural_promotion.md) gave maxima of −1.305 under harmonics and −5.948 after a Japanese reporting shift, using seven fully converged draws out of ten per scenario. The proposed threshold floors the higher maximum at zero. None of the 20 returned grids cleared zero, including the six with a flagged fit. The [four-unit positive control](2026-12-15_will_pilot_four_unit_recovery.md) cleared zero in nine of nine eligible draws at the generating setting and had the lowest centred response error in all 36 eligible location comparisons. This fixed-setting check does not estimate power for the complete grid search.

## Can a truly linear response pass?

**Yes.** I fitted the [same six comparators](../scripts/synthetic_linear_promotion.jl) on five draws from a shared linear response, `−0.10 T − 0.05 q` in training-standardised units. The [illustrative climates and demography](../scripts/synthetic_two_country.jl), exposures and observations are synthetic throughout. They use the pilot’s native calendars and likelihoods. This stress test is separate from the pilot calibration.

| Draw | Fits passing out of six | Best two-country gain | Four units, L2 0.1 only | Largest best-three objective spread |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | −0.722 | flagged | 1.489 |
| 2 | 6 | +0.491 | +0.491 | 0.311 |
| 3 | 5 | +0.065 | −4.193 | 0.0000012 |
| 4 | 5 | −0.084 | −0.163 | 0.245 |
| 5 | 5 | +0.485 | +0.485 | 1.155 |

**Only draw 2 qualified for grid selection.** Its winning four-unit model gained 0.607 and 0.491 in the northern Japan and north-eastern US examples, but lost 0.833 and 0.314 at their partners. Its root mean square error in the centred daily log response was **6.4 to 17.6 times** the linear fit’s error across the four locations. One harmonic fit and five neural fits missed the gradient limit across the other draws. Their grid maxima are diagnostic only. Spread is the third-lowest minus lowest objective among eight starts before final polish, maximised across the six fits.

In a separate sensitivity I fixed the [M2 setting](2026-12-15_torkel_codex.md) and required that fit and both simple comparators to converge. Draws 2–5 qualified. Shared neural beat both simple models in 8 of 16 location comparisons and cleared zero in both countries on draws 2 and 5. Linear recovered the response more closely in all 16 comparisons on the 1,461 training weather days per location. A tuning win can therefore coexist with worse shape recovery. These few draws on one constructed weather history cannot estimate a pilot false-promotion rate.

**Checks and next action.** All 30 fits replayed their penalised objectives within `1e-6` and passed the population balance check. Each used 830 training weeks and scored 52 tuning weeks per location. Julia 1.13.5 passed setup, the root suite, the training profile and both recovery suites, and [53 new fixture checks](../test/synthetic_linear_promotion.jl). The pinned manifest targets Julia 1.12.6. No held outcomes were used. The continuous regional weather and weekly pilot bundle were unavailable for a new pilot refit. Will and Torkel can decide the proposed rule at M4. If considering a future neural promotion, Torkel should first repeat the linear control with the fitted linear trajectory on those pinned inputs. Country-mixed win counts continue separately in [#415](https://github.com/will-s-hart/rsv-seasonality/pull/415) and [#421](https://github.com/will-s-hart/rsv-seasonality/pull/421).

<details>
<summary>Reproduce the synthetic stress test</summary>

From the branch root, use the [pinned environment](../environments/pilot-profile/README.md) and set `OUT` to a fresh results directory. For a source snapshot without Git metadata, also set `RSV_SOURCE_COMMIT` to the base commit above. Weather seed 202612150 is common to all draws. Observation seeds are 202612151–202612155 and the optimiser seed is 20261209. The first two columns of each reshaped matrix are harmonics and linear weather. The last is four units with L2 0.1. The first output line per draw gives the passing count, grid gain and largest spread. A second line for eligible fixed fits gives the fixed gain, local gains and neural-to-linear error ratios.

```sh
for i in 1 2 3 4 5; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_linear_promotion.jl "$OUT" "$i" "$i" || exit 1
done
julia --startup-file=no --project=environments/pilot-profile - "$OUT" <<'JULIA'
using TOML
for i in 1:5
    d = joinpath(ARGS[1], "replicate-$i")
    run = TOML.parsefile(joinpath(d, "run.toml"))
    fits = run["fit_diagnostics"]
    rows = split.(readlines(joinpath(d, "locations.csv"))[2:end], ',')
    score, err = (reshape([parse(Float64, r[k]) for r in rows], 4, 6) for k in (8, 10))
    gain = score[:, 6] .- max.(score[:, 1], score[:, 2])
    fixed = min(maximum(gain[1:2]), maximum(gain[3:4]))
    passed = [f["converged"] for f in fits]
    spread = maximum(fits) do f
        obj = sort([s["objective"] for s in f["starts"]])
        obj[3] - obj[1]
    end
    println((i, count(passed), run["same_setting_both_countries_gain"], spread))
    all(passed[[1,2,6]]) && println((fixed, gain, err[:,6] ./ err[:,2]))
end
JULIA
```

</details>

## Publication record

Starting commit `d9607ebdf1c535afd7e62c0da0ecc82534a6814e`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-15-m3-neural-promotion-rule` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-15-m3-neural-promotion-rule?expand=1).

- Added `Reports/2026-12-15_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/decisions.md`
- Added `scripts/synthetic_linear_promotion.jl`
- Added `test/synthetic_linear_promotion.jl`
