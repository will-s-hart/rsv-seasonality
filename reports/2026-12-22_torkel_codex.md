**Ready for review**

# Profile cold and warm Japan–US contrasts on shared weather

**The synthetic weekly counts distinguished the cold response more clearly than the warm response.** Requiring Japan and the US to have the same change from mild to cold weather cost 11.82 and 8.76 penalised log units across two draws. The corresponding warm-weather losses were 1.20 and 1.82. In the first draw the fitted warm gap was larger in absolute terms.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures and [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) profiles · Base `main` at `d9d9354a96fac0a599aba39864ebd96a67f5c7d0`. The [new Julia analysis](../scripts/pilot_neural_band_profile.jl) defines the contrasts from training weather before inspecting the fitted response. It uses 830 complete native training weeks in 2013–2016.

## Synthetic results

For each country curve, subtract the mean log weather multiplier at 10 to below 20 °C from its mean below 10 °C or at 20 °C and above. The gap is Japan’s change minus the US change. The [draft figures](../scripts/README.md#cold-and-warm-weather-relative-to-mild-weather-m6) keep the observed temperature–humidity pairs together. Each 2 °C by 1 g/kg cell needs at least ten location-days from each country. Countries count equally within cells and cells count equally within bands. The same 16 cold, 15 mild and 12 warm cells qualified in all four profiles.

| Draw and gap | Generating | Fitted | Loss at −0.15 | Loss at zero | Loss at +0.15 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 cold | −0.194 | −0.176 | 0.43 | 11.82 | 23.71 |
| 1 warm | +0.149 | +0.212 | 3.43 | 1.20 | 0.37 |
| 2 cold | −0.194 | −0.185 | 0.45 | 8.76† | 23.52 |
| 2 warm | +0.149 | +0.139 | 8.54 | 1.82 | 0.01† |

The first two numeric columns are in daily log multiplier units. The last three give the increase in penalised negative log likelihood relative to that draw’s unconstrained four-unit mixed network. In draw 1, fixing the warm gap at zero moved the cold gap from −0.176 to −0.322. The US warm response changed from −0.131 to +0.051, and Japan’s from +0.081 to +0.051. The training log likelihood fell by just 0.51 before penalties. Fixing the cold gap at zero moved the warm gap to +0.372 and cost 8.91 before penalties.

Draw 2’s warm equality fit moved the cold gap from −0.185 to −0.236. It cost 1.75 log units before penalties. The fit could shift some of the country difference between bands. Two draws on one constructed weather history cannot establish how often the fit recovers either sign or whether the pilot shows local adaptation.

**† Numerical follow-up.** Ten of twelve refits passed the `1e-4` gradient cutoff. The figures omit the two flagged points and retain the original gradient flags. For the table, [one separate Newton step](../test/neural_band_continuation.jl) from each original endpoint reduced the maximum absolute gradients from `4.93e-4` to `3.59e-8` and from `3.10e-4` to `9.91e-7`, in row order. Both Hessians were positive definite. Each objective changed by less than `6e-12`.

**Next action.** Run the [pilot command](../scripts/README.md#cold-and-warm-weather-relative-to-mild-weather-m6) alongside [#581](https://github.com/will-s-hart/rsv-seasonality/pull/581), which selected two cells by their fitted extremes. The saved mixed fit, isolated training counts with sentinel sites or PCR tests, flat daily demography and [pinned regional weather](../data/analysis-inputs.toml) were unavailable together. The four locations are Hokkaido, Okinawa and HHS Regions 1 and 5. Daily °C and g/kg and demography must cover the native December 2012 openings through 2016. No held outcomes entered this work.

<details>
<summary>Reproduction and checks</summary>

Use a fresh `RUN_ID` with Julia 1.13.5 and the [fitting manifest](../environments/pilot-profile/Manifest.toml) resolved under 1.12.6. Run each Julia command separately.

```sh
set -e
out=results/pilot_neural_band_profile/"$RUN_ID"
run_band_fixture() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_cell_fixture.jl "$@"
}
run_band_fixture "$out/fit1"
run_band_fixture --redraw "$out/fit1" "$out/fit2"
for draw in 1 2; do
  for band in cold warm; do
    run_band_fixture --bands "$out/fit$draw" "$band" "$out/$band$draw"
  done
done
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  test/neural_band_continuation.jl "$out/cold1" "$out/warm1" "$out/cold2" "$out/warm2"
```

The [existing fixture](../test/neural_cell_fixture.jl) uses constructed weather (seed 2026122101), demography and exposures. Only the counts change between draws (seeds 2026122102 and 2026122103). Japanese NB2 shape was 15 and US beta-binomial concentration 350. Each constrained fit re-estimated both dispersions, the local opening states, intercepts and reporting scales, all hidden features, the common readout and three free deviation coordinates. Lag was zero. L2 penalties were 0.1 for the common weights and 0.4 for deviations.

Each constrained fit used eight starts (seed 20261209), four from the original initialisation scheme and four based on the saved or equality fit. The spread of the three best objectives before refinement ranged from below `1e-8` to 4.59 log units across refits. The unconstrained spreads were 0.86 and 0.84.

`make check`, `make test-profile`, `make docs PYTHON="python3 -B"` and the Git whitespace check passed in a disposable Git copy. The [30 new assertions](../test/pilot_neural_band_profile.jl) check the weighting, invariance to reference weather, exact constraints and gradients against finite differences. I checked the four SVGs as XML and matched the support tables byte for byte. Only the synthetic path ran end to end.

</details>

Run: 2026-12-22 07:00

## Publication record

Starting commit `d9d9354a96fac0a599aba39864ebd96a67f5c7d0`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-22-m6-neural-weather-band-profiles` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-22-m6-neural-weather-band-profiles?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-22_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_neural_band_profile.jl`
- Added `test/neural_band_continuation.jl`
- Edited `test/neural_cell_fixture.jl`
- Added `test/pilot_neural_band_profile.jl`
- Edited `test/pilot_neural_cell_profile.jl`
