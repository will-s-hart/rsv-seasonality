**Ready for review**

# Integrate the neural weather-cell profile with the M6 country comparisons

**The weather-cell profile now merges cleanly with [#556](https://github.com/will-s-hart/rsv-seasonality/pull/556) and [#565](https://github.com/will-s-hart/rsv-seasonality/pull/565).** The [instructions and draft caption](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6) sit with the country maps. The [result](../notes/results.md#m6-interpretation) follows the training-weather coverage counts.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figure for the [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) country contrasts. This revises `torkel/2026-12-21-m6-neural-weather-cell-profile` from `3e55185ec155e7b35855309e2c292f24837c8c32` against `main` at `9ba6224`. I removed the obsolete request for private sharing from the [original handoff](2026-12-21_3_torkel_codex.md) in line with [Will’s clarification](https://github.com/will-s-hart/rsv-seasonality/issues/426#issuecomment-7907131256).

## Synthetic replay

I repeated the [synthetic fit](../test/neural_cell_fixture.jl) on Julia 1.13.5 because #565 changes the shared fitting routines. See the [#569 follow-up](2026-12-21_8_torkel_codex.md) for the selected fits and the different result reported on Julia 1.12.7. On 830 synthetic 2013–2016 training weeks, the four-unit network estimated that the log Japan-to-US weather multiplier ratio changed by **+0.697** between its two extreme cells. The generating change on that pair was **−0.009**. With fresh counts and identical weather, the estimate on that pair fell to **+0.257**. The second fit chose a different pair, with a fitted change of +0.552 and a generating change of +0.408.

The draft figure shows the initial four-start profiles. Forcing the two cells to have the same ratio still allowed the ratio to vary elsewhere. Losses are relative to the eight-start unconstrained fit.

| Synthetic fit at equality | Penalised loss | Log-likelihood loss | Span over 43 cells |
| --- | ---: | ---: | ---: |
| Fixed hidden features | 4.75 | 5.02 | 0.494 |
| Refitted hidden features | 3.06 | 3.62 | 0.442 |

Both eight-start fits and all six initial profiles passed the gradient check (maximum `2.98e-5`, limit `1e-4`). The three best starts spanned 0.86 and 0.84 objective units in the two unrestricted fits and up to 1.01 in the profiles.

The [earlier restart analysis](2026-12-21_3_torkel_codex.md#synthetic-result) found a better local fit at equality with refitted features, a penalised loss of 2.79 and a span of 0.855. My [restart replay](2026-12-21_3_torkel_codex.md#reproduction-and-limits) reached its 16-minute limit without a result.

Run from a clean checkout with a fresh `RUN_ID`.

```sh
out=results/pilot_neural_cell_profile/"$RUN_ID"
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  test/neural_cell_fixture.jl "$out/fit"
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  test/neural_cell_fixture.jl "$out/fit" "$out/profile"
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  test/neural_cell_fixture.jl --redraw "$out/fit" "$out/redraw"
```

**Integration checks.** I recreated the two conflicts from the published diffs in disposable Git copies. The revised branch merged individually with #556–#566, the [comparator figure](https://github.com/will-s-hart/rsv-seasonality/commit/86ea3eb) and the [weather partition](https://github.com/will-s-hart/rsv-seasonality/commit/caa1a42). All six orders of the three Torkel branches gave identical files. With #559–#564 and #566 already applied (#562 includes #557 and #566 includes #558), all 120 orders of the three branches, #556 and #565 also agreed.

The branch and the combined code passed `make -j2 check test-profile`, including the 56 [cell-profile assertions](../test/pilot_neural_cell_profile.jl). I used Julia 1.13.5 with the fitting manifest for 1.12.6. `make docs PYTHON="python3 -B"` and `git diff --check` passed on the revised and combined trees.

**Next action.** Review the [caption](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6) with the initial profiles and keep the restart estimates labelled separately. The empirical profile still needs the [four-unit mixed fit](2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table), isolated 2013–2016 weekly training counts with sentinel sites or PCR tests, flat daily demography and [pinned regional weather](../data/analysis-inputs.toml). Use daily temperature (°C) and specific humidity (g/kg) for Hokkaido, Okinawa and HHS Regions 1 and 5 from their native December 2012 openings through 2016. These inputs were unavailable together. No held outcomes entered the checks.

Run: 2026-12-21 12:45

## Publication record

Starting commit `3e55185ec155e7b35855309e2c292f24837c8c32`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-21-m6-neural-weather-cell-profile` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-weather-cell-profile?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-21_3_torkel_codex.md`
- Added `reports/2026-12-21_7_torkel_codex.md`
- Edited `scripts/README.md`
