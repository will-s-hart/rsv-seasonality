**Work in progress**

# Reproduce the synthetic equality fits for #594 from the same starts

**With the synthetic fit that matches the reviewer’s two reported gaps, cold equality cost 11.72322 penalised log units.** The selected start was 8. Starts 1–7 each cost 12.80392. All eight passed the gradient check. The [Julia 1.12.7 review](https://github.com/will-s-hart/rsv-seasonality/pull/594#issuecomment-7953687772) reported 12.59570. With the same reference objective that would imply 2942.57829, between the two solutions reached here. The reviewer’s warm fit failed the gradient check and stays excluded. These results describe a constructed panel and cannot establish a country difference in observed RSV seasonality.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · Revision for [#594](https://github.com/will-s-hart/rsv-seasonality/pull/594) from `main` at `28e99587ac6f9644ed80416081df0ffd893bfeca`. This handoff is marked work in progress to keep it out of the new PR queue. Apply it to the existing PR. It combines the [conflict fixes](https://github.com/will-s-hart/rsv-seasonality/commit/1739f5d7721dc4807f25cf9f68ac55389165514a) and [morning replay](https://github.com/will-s-hart/rsv-seasonality/commit/4328aefda47ede348a2e6d65471ab4e234117df0). The [profile](../scripts/pilot_neural_band_profile.jl) and [replay](../test/neural_band_replay.jl) now share the code that generates starts. The profile records the reconstructed reference and each constrained start by SHA-256 before optimisation.

## Synthetic draw 1

The gap is Japan’s change in log weather multiplier from mild weather (10 to below 20 °C) minus the US change. Each equality fit fixes one gap at zero and leaves the other free. There were 16 cold (<10 °C), 15 mild and 12 warm (≥20 °C) cells with at least ten location-days per country. The [weighting](../scripts/README.md#cold-and-warm-weather-relative-to-mild-weather-m6) keeps temperature and specific humidity paired. Both unconstrained fits passed. Their objectives differed by 0.093, yet the larger absolute gap switched bands.

| Reference start | Cold and warm gaps | Equality | Selected start | Final objective | Loss | Max. absolute gradient |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 1 | −0.17571, +0.21198 | Cold | 8 | 2941.70580 | 11.81594 | 2.51e−8 |
| 1 | −0.17571, +0.21198 | Warm | 4 | 2931.08635 | 1.19649 | 3.40e−7 |
| 6, continued | −0.24291, +0.14240 | Cold | 8 | 2941.70580 | 11.72322 | 2.51e−8 |
| 6, continued | −0.24291, +0.14240 | Warm | 4 | 2931.32281 | 1.34023 | 7.22e−6 |

Loss is the increase in penalised negative log likelihood from 2929.88986 or 2929.98259. **For reference 6, cold equality cost 9.01666 in training log likelihood and 2.70656 in additional penalty.** For warm equality the two contributions were 0.21643 and 1.12379. No cold start from that reference reproduced the reviewer’s loss before refinement, after refinement or with the penalty removed.

Selection uses the lowest objective before final refinement. The best three spanned 1.081, 0.656, 1.081 and 0.010 units in table order. Starts 5–8 repeat across references within each band. Of 24 distinct combinations of band and starting vector, 23 passed after refinement. Warm starts 5 and 8 finished within `1.1e-11` objective units, but their gradients were `1.52e-3` and `2.05e-7`. Of that pair, only start 8 passed the `1e-4` cut-off.

<details>
<summary>Reproduce the equality searches and compare starts</summary>

Use Julia 1.13.5 with the [pilot environment](../environments/pilot-profile/README.md) resolved under 1.12.6. The first command evaluates the [fixed examples](../test/neural_band_examples.jl) and separates the likelihood and penalty contributions. The second prints starting digests. Neither runs the optimiser. For the four refits choose a fresh `RUN_ID`.

```sh
set -eu
replay_bands() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_band_replay.jl "$@"
}
replay_bands
replay_bands --starts
out=results/pilot_neural_band_profile/"$RUN_ID"
for band in cold warm; do
  for ref in 6 1; do
    replay_bands --refit "$ref" "$out/$band-$ref" "$band"
  done
done
```

To compare the ordinary profile against replay reference 1, use the same `out` with fresh subdirectories. Check that the unconstrained search selected start 1 before comparing.

```sh
fixture_bands() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_cell_fixture.jl "$@"
}
fixture_bands "$out/fit1"
for band in cold warm; do
  fixture_bands --bands-equality "$out/fit1" "$band" "$out/ordinary-$band"
done
```

For each band, compare `fits[1].starts` in the ordinary `run.toml` with `fits` in the corresponding replay. Match `initial_sha256` by start and compare the ordinary start’s `objective` with `before` in the replay. Compare the refined objectives only for the selected start.

The four-unit mixed network used the same 830 complete native training weeks in 2013–2016. Weather, count and start seeds were 2026122101, 2026122102 and 20261209. Lag was zero and penalties were 0.1 and 0.4. Each equality refitted the hidden features, common readout, three free deviation coordinates, local intercepts, openings and reporting scales, Japanese NB2 shape and US beta-binomial concentration.

The `--starts` command prints one SHA-256 per set of eight starts. This hashes the eight hexadecimal starting digests in order, with no separators. For reference 6 the cold value is `6936481ca8300506d879eb871b088886739ec8d331126be847458e58d6749086` and the warm value is `3cd49000d7549fa015d73fd21bc4b602c79cebb6e44273b8a11e3528f5983c48`.

</details>

**Checks and limits.** The morning replay passed on its own branch and with #594 integrated. I checked the revised code against all 32 recorded starts and endpoints. The ordinary fit selected start 1. Its two equality searches matched all 16 starting digests and pre-refinement objectives and both selected endpoints exactly. From reference 6, the revised replay reproduced all 16 individual fit records exactly. `make -j2 check test-profile`, `make docs PYTHON="python3 -B"` and the Git whitespace check passed, including #585’s common-support tests and 58 band assertions. Both ordinary SVGs parsed and their support tables matched byte for byte. The comparison stops at draw 1’s two equality constraints. I did not rerun the signed targets or draw 2. No pilot outcomes entered the calculation.

## Apply to #594

I reproduced both original conflicts and tested the merge with #585’s common-support tests and #594’s band tests together. The two earlier supplements need no separate merge. This staging branch cannot update the PR directly. From its clean head, set `HANDOFF` to the commit containing this report. The checks preserve the original report and require everything else to match the revision.

```sh
set -eu
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 752693595c298ca4b0d173c84a84782594595c8b
test "$(git rev-parse "$HANDOFF^")" = 28e99587ac6f9644ed80416081df0ffd893bfeca
git merge --no-ff --no-commit -Xtheirs "$HANDOFF"
old=reports/2026-12-22_torkel_codex.md
git diff --cached --exit-code HEAD -- "$old"
git diff --cached --exit-code "$HANDOFF" -- . ":!$old"
git diff --cached --check "$HANDOFF^"
```

**Next action.** Inspect and commit the merge on #594, then repeat the quick replay and `--starts` on Julia 1.12.7. That version was unavailable here. If the inputs and objectives agree at fixed coordinates, compare the selected starts, absolute objectives and final gradients in the two original equality records. The review gives too little information to assign the discrepancy to the optimiser or the inputs.

Run: 2026-12-23 12:00

## Publication record

Starting commit `28e99587ac6f9644ed80416081df0ffd893bfeca`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-23-m6-neural-band-reconciliation` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-band-reconciliation?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-23_2_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_neural_band_profile.jl`
- Added `test/neural_band_continuation.jl`
- Added `test/neural_band_examples.jl`
- Added `test/neural_band_replay.jl`
- Edited `test/neural_cell_fixture.jl`
- Added `test/pilot_neural_band_profile.jl`
- Edited `test/pilot_neural_cell_profile.jl`
