**Work in progress**

# Reconcile the two synthetic weather-band fits in #594

**The larger fitted gap switched from warm to cold between two converged solutions only 0.093 penalised log units apart.** On Julia 1.13.5, continuing start 6 reproduced both unconstrained gaps from the [Julia 1.12.7 review](https://github.com/will-s-hart/rsv-seasonality/pull/594#issuecomment-7953687772) to five decimal places. The two runs agree on the signs. The ranking by absolute size belongs to the selected solution.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · Revision for [#594](https://github.com/will-s-hart/rsv-seasonality/pull/594) at `752693595c298ca4b0d173c84a84782594595c8b`, prepared on `main` at `cff26afbf363250262de4656190e2c45709f59b0`. This handoff addresses the review of draw 1 only. The [original report](https://github.com/will-s-hart/rsv-seasonality/blob/752693595c298ca4b0d173c84a84782594595c8b/reports/2026-12-22_torkel_codex.md) gives the signed targets and second draw. No empirical fit or held outcomes entered this work.

## Synthetic results

I kept the 830 native training weeks in 2013–2016, generated counts, exposures, weather and eight initial vectors fixed. The gap is Japan’s change in the daily log weather multiplier minus the US change, relative to 10 to below 20 °C. The [43 shared cells](../scripts/README.md#cold-and-warm-weather-relative-to-mild-weather-m6) comprised 16 cold, 15 mild and 12 warm cells. The generating gaps were −0.19385 and +0.14911.

| Unconstrained fit | Cold gap | Warm gap | Penalised objective | Max. absolute gradient |
| --- | ---: | ---: | ---: | ---: |
| Selected start 1 | −0.17571 | +0.21198 | 2929.88986 | 6.85e−10 |
| Continued start 6 | −0.24291 | +0.14240 | 2929.98259 | 1.36e−7 |

The search selects the lowest penalised negative log likelihood before refinement. Start 1 won and remains the reference for the original figures. Start 6 missed the `1e-4` gradient cutoff at 67.28 and again at 9.37 after 200 extra Newton trust-region steps. It passed after a further 110. Compared with start 1, its training log likelihood was 0.110 higher but its penalty was 0.203 larger.

The [equality replay](../test/neural_cell_fixture.jl) refits the same model with the named gap fixed at zero. Loss is the increase in penalised objective from the reference in that row. Each search used eight starts. Spread is the range of the best three objectives before refinement, 0.861 in the unconstrained search.

| Reference | Gap set to zero | Winning start | Spread | Final objective | Loss | Max. absolute gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Start 1 | Cold | 8 | 1.081 | 2941.70580 | 11.81594 | 2.51e−8 |
| Start 1 | Warm | 4 | 0.656 | 2931.08635 | 1.19649 | 3.40e−7 |
| Start 6 | Cold | 8 | 1.081 | 2941.70580 | 11.72322 | 2.51e−8 |
| Start 6 | Warm | 4 | 0.010 | 2931.32281 | 1.34023 | 7.22e−6 |

**What remains unresolved.** Both cold searches selected the same fresh start and reached the same objective. Changing the reference alone reduced the loss by 0.093. It cannot explain the reviewer’s **12.59570**, which exceeds the start 6 replay by 0.87248. Both warm searches selected a perturbation of their own reference. Both passed here. The reviewer’s warm fit missed the gradient cutoff and stays excluded. The review omits the input digests, selected starts and absolute objectives needed to distinguish changes in the inputs from changes in optimisation. I ran Julia 1.13.5 only.

Cold equality cost more than warm equality in both comparisons here. This is a check on one synthetic draw. It cannot establish a difference in observed RSV seasonality.

<details>
<summary>Reproduce draw 1 on Julia 1.13.5</summary>

Use a fresh `RUN_ID` in Bash with the [fitting manifest](../environments/pilot-profile/Manifest.toml) resolved under 1.12.6. The four-unit country-mixed network used zero lag, penalties 0.1 and 0.4, offset NB2 for Japan and beta-binomial PCR counts for the US. Each equality fit re-estimated both dispersions, local intercepts, openings and reporting scales, the hidden features, common readout and three free deviation coordinates. Weather, count and start seeds were 2026122101, 2026122102 and 20261209. The [weather and count digests](2026-12-21_8_torkel_codex.md) and [initial coordinates digest](2026-12-21_9_torkel_codex.md) matched.

```sh
set -eu
out=results/pilot_neural_band_profile/"$RUN_ID"
run_fit() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_cell_fixture.jl "$@"
}
run_fit --by-start "$out/replay"
run_fit "$out/fit1"
run_fit --redraw "$out/fit1" "$out/fit2"
cmp "$out/replay/parameters.toml" "$out/fit1/parameters.toml"
for band in cold warm; do
  run_fit --bands-equality "$out/fit1" "$band" "$out/${band}1"
done
```

Run the [two continuation commands](2026-12-21_9_torkel_codex.md) in the second expandable section with the same `out`. They write `continued` and `extra`. The following block requires a qualified start 6 in `extra`. It writes a separate diagnostic fit and leaves the original selection intact.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile - "$out" <<'JL'
include("test/neural_cell_fixture.jl")
BLAS.set_num_threads(1)
out = only(ARGS)
src = joinpath(out, "extra", "run.toml")
dest = joinpath(out, "fit6")
ispath(dest) && error("choose a new directory")
r = TOML.parsefile(src)
s = only(x for x in r["extra"] if x["start"] == 6 && x["qualified"])
panel, grid = cell_fixture()
@assert all(r[k] == v for (k,v) in cell_input_digests(panel, grid))
z = s["coordinates"]
decode = training_decoder(20, 4, true, true)
loss(x) = cell_loss(panel, decode(x))
g = maximum(abs, ForwardDiff.gradient(loss, z))
@assert g <= 1e-4 && isapprox(loss(z), s["objective"]; atol=1e-7, rtol=0)
fit = (; decode(z)..., score=-loss(z), gradient_maximum=g, iterations=s["iterations"])
runs = [(; score=-a["objective"], gradient_maximum=a["gradient_maximum"],
          iterations=a["iterations"]) for a in r["start_diagnostics"]]
r["original_selected_start"] = r["selected_start"]
r["selected_start"] = 6
r["selection"] = cell_selection(grid, fit.weights)
r["continuation_sha256"] = digest(src)
r["selection_rule"] = "Diagnostic only, continued start 6. Iterations refer to final continuation."
write_training_fit(mkpath(dest), panel, fit, runs, r)
println(band_estimates(grid, weather_bands(grid), fit.weights))
JL
for band in cold warm; do
  run_fit --bands-equality "$out/fit6" "$band" "$out/${band}6"
done
```

In each `profile.csv`, subtract the saved objective from the equality objective. In `run.toml`, compare `fits[1].selected_start`, `best_three_spread`, `gradient_maximum` and `qualified`. For the full profile, run `run_fit --bands "$out/fit1" cold "$out/fullcold1"` and repeat with `warm` and a fresh output name.

</details>

## Apply to the existing PR

I kept [#585’s common-support test](../test/pilot_neural_cell_profile.jl), the [band tests](../test/pilot_neural_band_profile.jl) and both [results](../notes/results.md#m6-interpretation), added the #594 citation and recorded each constrained fit’s winning start. The new `--bands-equality` option stops the synthetic replay after the first target. The default search is unchanged.

**Next action.** This run started from main and cannot update the PR head directly. Apply this handoff to the existing branch, keeping it out of the new PR queue. In a clean checkout of `torkel/2026-12-22-m6-neural-weather-band-profiles`, set `HANDOFF` to this handoff commit.

```sh
set -eu
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 752693595c298ca4b0d173c84a84782594595c8b
base=cff26afbf363250262de4656190e2c45709f59b0
test "$(git rev-parse "$HANDOFF^")" = "$base"
git merge --no-ff --no-commit -Xtheirs "$HANDOFF"
old=reports/2026-12-22_torkel_codex.md
git diff --cached --exit-code HEAD -- "$old"
git diff --cached --exit-code "$HANDOFF" -- . ":!$old"
git diff --cached --check "$base"
git diff --cached --stat "$base"
```

Inspect the changes, mark this report **Ready for review** on #594, commit the merge and request re-review. Compare the three input digests and both selected objectives before attributing any remaining discrepancy to a Julia version.

**Checks.** I reproduced the two conflicts in a disposable Git copy using the four changed base files and all eight verified PR blobs. The merge retained the original report and otherwise matched the handoff. `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed with and without the original report. `make -j2 check test-profile` passed, including 8 weather-only, 30 band and 65 cell-profile assertions with finite-difference checks. All four equality figures parsed as SVG, the support tables matched byte for byte and each recorded winning start had the lowest objective before refinement. The standard draw 1 and draw 2 parameter files matched the [published digests](2026-12-21_8_torkel_codex.md). I did not repeat the constrained second draw.

The full draw 1 cold profile returned the same equality row byte for byte. At −0.15 and +0.15, losses were 0.43253 and 23.71462 (starts 1 and 2, gradients `1.17e-7` and `1.81e-7`, best-three spreads 1.487 and 4.593). The full warm replay reached its 17-minute limit after equality and −0.15, before writing the completed profile. I did not verify +0.15 in that run. Both warm equality rows above come from completed equality-only runs.

Run: 2026-12-22 17:00

## Publication record

Starting commit `cff26afbf363250262de4656190e2c45709f59b0`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-22-m6-neural-band-review` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-22-m6-neural-band-review?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-22_4_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_neural_band_profile.jl`
- Added `test/neural_band_continuation.jl`
- Edited `test/neural_cell_fixture.jl`
- Added `test/pilot_neural_band_profile.jl`
- Edited `test/pilot_neural_cell_profile.jl`
