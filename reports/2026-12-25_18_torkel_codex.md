**Work in progress**

# Why the harmonic fit could not change neural selection

**Every shared neural setting scored below linear weather in both US regions in 2017.** That alone ruled out promotion. The [selection rule](../notes/decisions.md#neural-promotion-and-setting) compared each setting with the better simple model at each location. Its US gain could therefore be no higher than its gain over linear weather, whatever the harmonic score.

For [M8, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627), I checked the [neural selection methods](../manuscript/model-and-inference.md#neural-model-selection) against the [2017 results](../manuscript/results.md#harmonic-fit-diagnostics-and-2017-sensitivity-comparisons) on `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

| Empirical 2017 comparison, own dispersion | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: |
| Linear minus [eight-start harmonics](2026-12-14_will_pilot_comparator_scores.md) | +38.25 | +7.28 |
| Linear minus [frozen 24-start harmonics](2026-12-15_will_pilot_retained_fold_fits.md#harmonic-start-count-sensitivity) | +48.76 | +21.91 |
| [Four units, L2 0.1, minus linear](../scripts/pilot_neural_tuning_grid_figure.jl#L7-L16) | −11.040 | −2.556 |

For [Supplement C](../manuscript/supplement.md#supplement-c-neural-model-selection), I suggest the following wording at integration.

> Linear weather scored higher than harmonics at every location with either eight or 24 harmonic starts. The leading neural setting gained 62.606 log units over linear weather in Hokkaido, but even its better US result was a loss of 2.556 in Region 5. A gain in Japan could not offset a loss in both US regions.

The [synthetic controls](../notes/synthetic/synthetic-linear-promotion.md#what-happens-when-the-generating-response-is-linear) explain the limit of this conclusion. On draws 9 and 10 generated with linear weather, the same four-unit setting cleared the prediction threshold and had passed the separate neural recovery check. It recovered the generating response less accurately than linear weather at every location on both draws. The rule selects a predictor and cannot establish the underlying shape.

<details>
<summary>Check the published scores and the selection rule from the repository root</summary>

```sh
set -e
grep -F 'Linear weather improved the 2017 log score' reports/2026-12-14_will_pilot_comparator_scores.md
grep -F '| All locations retained |' reports/2026-12-15_will_pilot_retained_fold_fits.md
grep -F '| Frozen location-specific harmonics |' manuscript/results.md
julia --startup-file=no --project=. - <<'JL'
include("scripts/pilot_neural_tuning_grid_figure.jl")
g = NEURAL_TUNING_GRID
@assert all(s -> maximum(s.us) < 0, g)
best = argmax(promotion_gain, g)
println((best.width, best.l2, maximum(best.japan), maximum(best.us), promotion_gain(best)))
JL
grep -F 'Draws 9 and 10 show' notes/synthetic/synthetic-linear-promotion.md
```

</details>

The Julia 1.13.5 calculation, `make docs PYTHON='python3 -B'` and the report’s Git whitespace check passed in a disposable copy. I used published summaries only, with no new fits, scoring or access to evaluation outcomes.

**Next action.** The [queue](../notes/analysis-plan.md#queue) requires the seven-panel C5 table on `main` before drafting response shape. [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) still needs independent review and merge. The [profile figure](../data/pilots/m7-c5-slope-profile/slope-profile.svg) is already present. This integration note needs no separate PR.

Run: 2026-12-25 17:13

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-neural-selection-harmonic-reference` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-neural-selection-harmonic-reference?expand=1).

- Added `reports/2026-12-25_18_torkel_codex.md`
