**Work in progress**

# Reconcile the equality fits in the #594 neural weather review

**None of the 12 distinct cold-weather starts in the initial run reproduced the reviewer’s loss of 12.59570.** With the unconstrained fit that matched the reviewer’s gaps, seven starts cost 12.80392 penalised log units and one cost 11.72322. All eight passed the gradient check. The [nine regression examples](../test/neural_band_examples.jl) let the reviewer check the objectives on the same synthetic draw without running the optimiser.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · [Review of #594](https://github.com/will-s-hart/rsv-seasonality/pull/594#issuecomment-7953687772) · Base `main` at `28e99587ac6f9644ed80416081df0ffd893bfeca`. This supplements the [22 December revision](https://github.com/will-s-hart/rsv-seasonality/blob/1739f5d7721dc4807f25cf9f68ac55389165514a/reports/2026-12-22_4_torkel_codex.md) for the existing PR. It stops at draw 1’s two equality constraints. No empirical data or held outcomes entered the calculation.

## Synthetic results

The initial run refined each start separately on Julia 1.13.5. The original rule still selects the lowest penalised negative log likelihood **before** refinement. Loss is the increase from the unconstrained reference. Each constraint sets Japan’s change in the log weather multiplier from mild weather (10 to below 20 °C) equal to the US change. The same 16 cold, 15 mild and 12 warm cells each had at least ten location-days per country.

| Reference | Equality | Selected start | Final objective | Loss | Max. absolute gradient | Passed |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Cold | 8 | 2941.70580 | 11.81594 | 2.51e−8 | 8/8 |
| 6 | Cold | 8 | 2941.70580 | 11.72322 | 2.51e−8 | 8/8 |
| 1 | Warm | 4 | 2931.08635 | 1.19649 | 3.40e−7 | 7/8 |
| 6 | Warm | 4 | 2931.32281 | 1.34023 | 7.22e−6 | 7/8 |

Starts 1–4 depended on the reference. Within each band, fresh starts 5–8 gave identical coordinates, objectives and gradients across references. This leaves 24 distinct fits, 23 passing. Cold starts 1–4 from reference 1 all cost 13.29926, and starts 5–7 cost 12.89664. Both references selected the same cold solution.

With reference 6, warm start 4 led start 3 by just `5.38e-9` before refinement. Both qualified afterwards. Warm starts 5 and 8 finished within `1.1e-11` objective units. Their maximum absolute gradients were `1.52e-3` and `2.05e-7`. Only start 8 passed the `1e-4` cutoff. Neither was the winner. The reviewer’s unqualified warm endpoint stays excluded and its start is unknown.

The original reference had objective 2929.88986 and cold and warm gaps of −0.17571 and +0.21198. Continued start 6 had objective 2929.98259 and gaps of −0.24291 and +0.14240. Both qualified. The larger absolute gap therefore depends on the local fit. If the reviewer used the second objective, their cold loss implies **2942.57829**, between the two solutions reached from that reference. The review gives neither absolute objective nor the input digests. The difference remains unexplained.

## Reproduce the comparison

The [quick replay](../test/neural_band_replay.jl) uses eight distinct parameter vectors stored as Julia test inputs. It compares the weather and weekly input digests, then evaluates each point in the full model. The shared cold winner is listed against both references. Output columns give the example ID, penalised objective, loss from the named reference, cold and warm gaps and maximum absolute gradient. The gradient reads `missing` on main. For example, `warm6_5` denotes warm equality from reference 6 at start 5. With #594 integrated, it also recomputes the gradients in the free coordinates and checks the original pass or fail classifications.

```sh
julia --startup-file=no --project=environments/pilot-profile test/neural_band_replay.jl
```

<details>
<summary>Integrate and repeat the 32 fits on #594</summary>

Apply this supplement to the existing PR. This branch starts from `main` and cannot update #594 directly. Use a clean checkout of the existing PR at `752693595c298ca4b0d173c84a84782594595c8b`. Set `HANDOFF` to the commit carrying this report. The first merge takes the 22 December conflict resolutions and checks that only the original report differs from that revision. The second brings in current main and the replay.

```sh
set -eu
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 752693595c298ca4b0d173c84a84782594595c8b
review=1739f5d7721dc4807f25cf9f68ac55389165514a
test "$(git rev-parse "$HANDOFF^")" = 28e99587ac6f9644ed80416081df0ffd893bfeca
git merge --no-ff --no-commit -Xtheirs "$review"
old=reports/2026-12-22_torkel_codex.md
git diff --cached --exit-code HEAD -- "$old"
git diff --cached --exit-code "$review" -- . ":!$old"
git commit -m 'Integrate the #594 review fixes'
git merge --no-ff --no-commit "$HANDOFF"
git diff --cached --check "$HANDOFF^"
```

Inspect the staged changes and commit the second merge on #594. For the refits use a fresh `RUN_ID` after integration. The two [reference examples](../test/neural_band_examples.jl) replace the version-dependent search for the unconstrained fits. The original [22 December commands](https://github.com/will-s-hart/rsv-seasonality/blob/1739f5d7721dc4807f25cf9f68ac55389165514a/reports/2026-12-22_4_torkel_codex.md) describe their construction. Each call writes a separate `run.toml`.

```sh
out=results/pilot_neural_band_profile/"$RUN_ID"
for band in cold warm; do
  for ref in 1 6; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
      test/neural_band_replay.jl --refit "$ref" "$out/$band-$ref" "$band"
  done
done
```

The [fitting manifest](../environments/pilot-profile/Manifest.toml) targets Julia 1.12.6. Weather, count and search seeds were 2026122101, 2026122102 and 20261209. Each fit used the same 830 complete native training weeks in 2013–2016, zero lag, four hidden units and penalties 0.1 and 0.4. The network, local intercepts, opening states, reporting scales, Japanese NB2 shape and US beta-binomial concentration were free subject to the one equality. The original gradient flags stand. Compare `selected_start`, `reference` and each entry in `fits`, including its initial coordinate digest, objective and gradient.

</details>

**Checks and limits.** The initial run reported matching results on repeating the 32 fits, and passed `make -j2 check test-profile` and `make docs PYTHON="python3 -B"` with its original table. The temporary search records from that run are unavailable. The retry restored the original Git attributes and replaced the table with Julia regression examples. I checked all eight 38-element vectors and all nine expected objectives against the original table. The complete search command above regenerates the per-start evidence. I checked that all relative links in this handoff resolve. I started the cold refit from reference 6 and requested the revised replay, `make check` and the documentation check. No completion record was available for those retry commands at handoff. The earlier checks cover the original version only.

**Next action.** Run the quick replay on this branch and after integrating it on #594. Repeat under Julia 1.12.7 and run `make check`, `make test-profile` and `make docs PYTHON="python3 -B"` before re-review. If the input digests and fixed objectives agree, compare the reviewer’s unconstrained and cold equality objectives, selected starts and gradients with the recorded searches. Julia 1.12.7 was unavailable for this run.

Run: 2026-12-23 07:00

## Publication record

Starting commit `28e99587ac6f9644ed80416081df0ffd893bfeca`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-23-m6-neural-band-replay` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-band-replay?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-23_torkel_codex.md`
- Added `test/neural_band_examples.jl`
- Added `test/neural_band_replay.jl`
