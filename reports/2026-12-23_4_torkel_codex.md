**Work in progress**

# Reproduce the cold-equality loss in the #594 review

**Moving each coordinate of start 8 to the next floating-point value raised the synthetic cold-equality loss from 11.72322 to 12.59570, matching the review.** The largest change was `1.11e-16`. Start 8 won both searches. Each of the other seven starts gave the same result in both. This reproduces the discrepancy on identical data. The reviewer’s starting vectors and final coordinates are unknown, so we cannot tell whether their optimiser followed the same path.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft figures · [#594 review](https://github.com/will-s-hart/rsv-seasonality/pull/594#issuecomment-7953687772) · Base `main` at `ec68a958d5931738795ff2d5da80da354da6735b`. Apply this cumulative revision to the existing PR. It includes the [earlier fixes](https://github.com/will-s-hart/rsv-seasonality/commit/8b90dc46f3d2598f619b37db8ea7e5f430f74ba2) and keeps #585’s weather-only tests. The status keeps it out of the new PR queue. The scope ends at draw 1’s equality fits.

## Synthetic results

The [gap](../scripts/README.md#cold-and-warm-weather-relative-to-mild-weather-m6) is Japan’s change in mean log weather multiplier from mild conditions minus the US change. Each refit sets one gap to zero and leaves the other free. The 16 cold (<10 °C), 15 mild (10 to below 20 °C) and 12 warm (≥20 °C) cells each had at least ten location-days per country.

[Continued start 6](https://github.com/will-s-hart/rsv-seasonality/blob/1739f5d7721dc4807f25cf9f68ac55389165514a/reports/2026-12-22_4_torkel_codex.md) gave cold and warm gaps of −0.24291 and +0.14240 at objective 2929.98259, matching the review’s gaps. Start 1 gave −0.17571 and +0.21198 at 2929.88986. Both passed the gradient check. Which gap is larger in absolute value depends on the local fit.

| Cold equality search | Winner | Spread | Final objective | Loss | Max. absolute gradient | Passed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original | 8 | 1.081 | 2941.70580 | 11.72322 | 2.51e−8 | 8/8 |
| Start 8 up | 8 | 0.208 | 2942.57829 | 12.59570 | 4.62e−9 | 8/8 |
| All up | 6 | 0.872 | 2941.70580 | 11.72322 | 1.28e−7 | 8/8 |
| All down | 2 | 2.722 | 2940.06446 | 10.08188 | 7.00e−6 | 6/8 |

I first moved all eight starts to the adjacent floating-point values above or below each coordinate. After seeing the match at start 8 in the upward search, I isolated that change. Selection uses the lowest penalised negative log likelihood before final refinement. Spread is the range of the best three at that stage. Loss is the increase from reference 6 after refinement.

The matching endpoint lost 9.81212 training log-likelihood units and added 2.78358 in penalty. Its warm gap was +0.36155. HHS Region 5’s daily prehistory fraction reached the lower bound of `1e-8`. Multiplying it by 1.01, 1.1, 2 or 10 with the remaining fitted coordinates fixed increased the objective each time. The gradient check applies in transformed coordinates. The lower loss from start 2 shows why none of the local results establishes the minimum.

**Warm equality.** Moving all starts up or down selected starts 1 and 4 respectively. Both cost 1.34023 at objective 2931.32281, matching the [original warm loss](https://github.com/will-s-hart/rsv-seasonality/blob/8b90dc46f3d2598f619b37db8ea7e5f430f74ba2/reports/2026-12-23_2_torkel_codex.md). Their maximum absolute gradients were `8.70e-6` and `7.24e-6`. The best three spanned 0.10745 and `7.17e-9`. Of these 16 fits, only start 5 in the upward search failed. Neither search reproduced the reviewer’s unqualified winner, which remains excluded. These synthetic examples cannot establish a country difference in observed RSV seasonality.

<details>
<summary>Reproduction and checks</summary>

Use Julia 1.13.5 and the [pinned environment](../environments/pilot-profile/README.md) resolved under 1.12.6. The first command checks the [fixed endpoints](../test/neural_band_examples.jl) without optimisation. Use a fresh `RUN_ID` for refits.

```sh
set -eu
replay() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_band_replay.jl "$@"
}
replay
replay --starts
out=results/neural_band_replay/"$RUN_ID"
for mode in original next8 next prev; do
  replay --refit 6 "$out/cold-$mode" cold "$mode"
done
for mode in next prev; do
  replay --refit 6 "$out/warm-$mode" warm "$mode"
done
```

The [replay](../test/neural_band_replay.jl) uses 830 native 2013–2016 weeks and a four-unit country-mixed network. Weather, observation and start seeds are 2026122101, 2026122102 and 20261209. Each zero-lag refit frees the hidden features, common readout, three deviation coordinates, local intercepts, openings and reporting scales, site-offset NB2 shape and PCR beta-binomial concentration. Weight penalties are 0.1 and 0.4. The gradient cut-off is `1e-4`. The diagnostic leaves production starts unchanged.

Compare `fits[i].original_sha256` and `initial_sha256` in each `run.toml`. For the two start 8 winners the initial objective changed by just `1.46e-11`. The replay matched all 16 exploratory cold fits when repeated. It passed 129 checks on the inputs, starts and fixed examples. If input digests differ, stop before comparing endpoints. Julia 1.12.7 was unavailable. No pilot outcomes, signed targets or draw 2 entered this check.

I matched the Git trees for main, #594 and their common base in a disposable copy and tested the merge below. `make -j2 check test-profile`, `make docs PYTHON="python3 -B"` and the Git whitespace check passed, including 58 band assertions and eight common-support checks.

</details>

**Next action.** Apply this handoff to [#594](https://github.com/will-s-hart/rsv-seasonality/pull/594) and compare the fixed examples on Julia 1.12.7. This branch starts from main and cannot update the PR directly. In a clean checkout of the existing PR, set `HANDOFF` to this revision’s commit. Preserve the original report and require every other file to match the revision.

```sh
set -eu
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 752693595c298ca4b0d173c84a84782594595c8b
base=ec68a958d5931738795ff2d5da80da354da6735b
test "$(git rev-parse "$HANDOFF^")" = "$base"
git merge --no-commit --no-ff -Xtheirs "$HANDOFF"
old=reports/2026-12-22_torkel_codex.md
git diff --cached --exit-code HEAD -- "$old"
git diff --cached --exit-code "$HANDOFF" -- . ":!$old"
git diff --cached --check "$base"
```

Inspect the staged changes, mark this report **Ready for review** there, commit the merge and request another review.

Run: 2026-12-23 17:13

## Publication record

Starting commit `ec68a958d5931738795ff2d5da80da354da6735b`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-23-m6-neural-band-roundoff` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-band-roundoff?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-23_4_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_neural_band_profile.jl`
- Added `test/neural_band_continuation.jl`
- Added `test/neural_band_examples.jl`
- Added `test/neural_band_replay.jl`
- Edited `test/neural_cell_fixture.jl`
- Added `test/pilot_neural_band_profile.jl`
- Edited `test/pilot_neural_cell_profile.jl`
