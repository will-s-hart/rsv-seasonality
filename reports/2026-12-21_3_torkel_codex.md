**Ready for review**

# Profile the neural Japan–US contrast between two shared weather cells

**In simulation, the neural fit estimated a 0.697 log-unit change in the Japan–US contrast between two weather cells where the true change was −0.009.** With fresh weekly counts, it chose a different pair that captured nearly the full underlying variation.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft figure and [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) profile for the four-unit country-mixed response · Base `main` at `9ba62243c41acd8dab73e5fac7d69579f6f91a25`. All fits use only 2013–2016 training weeks.

## What the empirical map tells us

Across the 59 cells with at least ten location-days per country, [#544](https://github.com/will-s-hart/rsv-seasonality/pull/544) reports fitted Japan-to-US weather multiplier ratios from 0.40 to 1.89. Changing the reference weather divides every ratio by the same constant. Even allowing ±0.005 for rounding, the larger endpoint divided by the smaller exceeds 4.65. So **one or more cells must show at least a 2.15-fold difference** in one direction or the other, whatever the reference. How strongly the weekly data support this fitted difference remains open.

The [new profile and draft figure](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6) keep the highest and lowest cells from the saved fit. Within each 2 °C by 1 g/kg cell, both curves see the same weather pairs and each country supplies half the weight. Subtract the low cell’s Japan-minus-US log multiplier from the high cell’s. This gives about 1.55 log units in the pilot. The [earlier profile](https://github.com/will-s-hart/rsv-seasonality/pull/551) scaled all four country deviations together. In this profile, setting the difference to zero requires the same country ratio in both cells while leaving three directions free.

## Synthetic result

**Changing only the weekly counts changed which pair looked most different.** Both fits saw the same weather and the same underlying country responses. Each row evaluates both networks on a single pair of cells, in the order selected by the fit named in the first column.

| Pair selected by | Generating difference | Draw 1 fit | Draw 2 fit |
| --- | ---: | ---: | ---: |
| Draw 1 | −0.009 | +0.697 | +0.257 |
| Draw 2 | +0.408 | +0.427 | +0.552 |

The generating span over 43 eligible cells was 0.409. Draw 1 selected two warm cells. Its high cell (24–26 °C, 13–14 g/kg) had 13 Japanese and 45 US location-days. Its low cell (28–30 °C, 18–19 g/kg) had just ten each. All Japanese days in this pair came from the southern location. Draw 2 instead selected cells starting at 26 °C and 15 g/kg, and −10 °C and 1 g/kg.

**How much did it cost to change draw 1’s contrast?** I kept the original pair fixed and refitted the model with either fixed or adjustable hidden features. The table uses the best gradient-qualified penalised fit found at each target, including the restarts below. Losses are relative to the original fit. The final column measures the largest minus smallest log ratio anywhere on the 43-cell grid after refitting.

| High minus low, log units | Penalised loss, fixed / refitted | Log-likelihood loss, fixed / refitted | Remaining span, fixed / refitted |
| ---: | ---: | ---: | ---: |
| +0.349 | 1.40 / 0.95 | 1.63 / 0.81 | 0.567 / 0.631 |
| 0 | 4.75 / 2.79 | 5.02 / 0.64 | 0.494 / 0.855 |
| −0.009 (truth) | — / 2.87 | — / 0.68 | — / 0.859 |
| −0.349 | 9.41 / 5.38 | 9.49 / 2.61 | 0.728 / 1.097 |

**The largest difference moved elsewhere.** Matching the true contrast cost just 0.68 log-likelihood units, yet the fitted span across the grid grew to more than twice its true value. Only the flexible model was fitted at the exact generating difference.

**Optimisation matters.** The draft figure shows the initial four-start profiles. Restarting from the three flexible solutions lowered the penalised loss at +0.349 from 1.12 to 0.95 (maximum gradient `3.11e-5`). At the generating difference the gradient fell from 2.74 to `4.55e-10` after 100 additional Newton trust-region iterations. At zero it fell from 19.0 to `2.27e-4` after 800 iterations, still above the `1e-4` threshold. One Newton step with a positive-definite Hessian brought it to `1.27e-8`, changing the objective by less than `2e-10`. This reduced the initial loss of 3.06 to 2.79 overall. These are local solutions.

## Reproduction and limits

For the empirical calculation from rounded endpoints, run `julia --startup-file=no --project=. -e 'println((log(1.89/0.40), sqrt(1.885/0.405)))'`. To reproduce the synthetic example, choose a fresh `RUN_ID`.

```sh
out=results/pilot_neural_cell_profile/"$RUN_ID"
run_cell_example() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_cell_fixture.jl "$@"
}
run_cell_example "$out/fit"
run_cell_example "$out/fit" "$out/profile"
run_cell_example "$out/fit" "$out/profile" "$out/restarts"
run_cell_example --polish "$out/fit" "$out/restarts" "$out/polish"
run_cell_example --polish "$out/fit" "$out/polish" "$out/polish2"
run_cell_example --polish "$out/fit" "$out/polish2" "$out/polish3"
run_cell_example --polish "$out/fit" "$out/polish3" "$out/polish4"
run_cell_example --newton "$out/fit" "$out/polish4" "$out/newton"
run_cell_example --redraw "$out/fit" "$out/redraw"
```

The [fixture](../test/neural_cell_fixture.jl) uses constructed weather, demography and exposures. The same four-unit network with non-zero country deviations generated both draws. The fits use 414 site-offset NB2 and 416 beta-binomial PCR weeks, zero lag and L2 penalties 0.1 and 0.4. They refit openings, local intercepts, reporting scales and both dispersions. Seeds were 2026122101 for weather, 2026122102 and 2026122103 for counts, and 20261209 for fitting. The two eight-start fits passed (maximum gradients `6.85e-10` and `1.48e-6`), as did the six original four-start profiles (maximum `2.98e-5`). The three leading objectives within a profile point spanned up to 1.01 units before polish. The restart check used three starts per point and continued flagged solutions in blocks of up to 200 Newton trust-region steps.

**Checks.** The 56 [focused assertions](../test/pilot_neural_cell_profile.jl) include finite differences and direct comparisons with the weather map. I inspected the rendered synthetic SVG. In a disposable Git copy, `make check`, `make -j2 test-profile`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed. Julia was 1.13.5 with the 1.12.6 manifest.

**Empirical profile.** Anyone with the [saved mixed fit](2026-12-14_will_pilot_comparator_scores.md), isolated training export, flat demography and [pinned regional weather](../data/analysis-inputs.toml) can run the [empirical command](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6). Those inputs were unavailable together. Two constructed draws cannot estimate how often this happens in the pilot.

**M5 access.** For [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426), please run the [blind producers](../scripts/README.md#produce-the-temporal-distributions) with the [ten pinned fits](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions), daily temperature (°C), specific humidity (g/kg) and flat demography from the native December 2012 openings through 2019 for Hokkaido, Okinawa and HHS Regions 1 and 5, plus five outcome-free weekly sentinel-site or PCR test exports. Share distributions privately and publish dated producer records and digests. The temporal pair enables common dispersion. Each geographic role needs both full and evaluation-only files before calibration release.

Run: 2026-12-21 07:36

## Publication record

Starting commit `9ba62243c41acd8dab73e5fac7d69579f6f91a25`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-21-m6-neural-weather-cell-profile` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-weather-cell-profile?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-21_3_torkel_codex.md`
- Edited `scripts/README.md`
- Edited `scripts/pilot_fixed_hidden_country_profile.jl`
- Added `scripts/pilot_mixed_weather_cells.jl`
- Edited `scripts/pilot_mixed_weather_map.jl`
- Added `scripts/pilot_neural_cell_profile.jl`
- Added `scripts/pilot_neural_cell_svg.jl`
- Added `test/neural_cell_fixture.jl`
- Added `test/pilot_neural_cell_profile.jl`
- Edited `test/pilot_tuning_score.jl`
