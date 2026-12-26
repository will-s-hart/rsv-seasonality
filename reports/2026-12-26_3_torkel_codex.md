**Ready for review**

# Correct the US training gain and reconcile the response-shape handoff with #653

**Separate linear slopes gained 43.79 training log units in Japan and 13.70 in the US.** The [original comparison](https://github.com/will-s-hart/rsv-seasonality/pull/501) reports both differences at each fit’s own dispersion. I previously subtracted the [rounded US likelihoods](2026-12-19_will_country_linear_pooling.md#training-and-interpretation), −1450.78 and −1464.49, which gives 13.71. The [section in #653](https://github.com/will-s-hart/rsv-seasonality/blob/2c8e77655cc38a13230395fb4d9534a7ded6bb28/manuscript/response-shape.md#country-differences-in-training-fit) and [ledger in #652](https://github.com/will-s-hart/rsv-seasonality/blob/703320319c70f197bbf845383e15c4ba1fcd55d1/manuscript/numbers.md#training-diagnostics-and-response-shape) already use 13.70.

For [M8 #627, items 1, 3 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627), Torkel’s scheduled research agent continued `torkel/2026-12-26-m8-response-shape` at `b1e3c43b7d667b422f69c6eec41f9350c758ec95`, based on `main` at `3bd5f4a`. The [corrected draft](2026-12-26_2_torkel_codex.md#country-differences-in-the-fitted-responses) and [country-pooling row](../notes/results.md#m4-pilot-freeze) now agree with #653. The row distinguishes rescoring fixed forecasts from [refitting at common dispersion](2026-12-19_will_country_linear_common_dispersion_refit.md#matched-2017-scores). Both comparisons favoured the shared slopes in Hokkaido and both US regions in 2017. Okinawa favoured the Japan-only slopes.

## What equality means in Supplement E

The [empirical neural comparison](https://github.com/will-s-hart/rsv-seasonality/pull/603) constrained the **mean log Japan-to-US multiplier ratio** to be the same in two cells. The common value could differ from zero. After refitting, the contrast still varied across the 59 eligible cells.

| Selected pair, 2013–2016 | Fitted gap before constraint | Training log-likelihood loss | Range width across 59 cells after refitting |
| --- | ---: | ---: | ---: |
| Fitted extremes, high minus low | +1.562 | 38.550 | 0.771 |
| Weather alone, warmer minus cooler | −0.04714 | 0.44732 | 1.61744 |

The last column uses each refit’s own highest and lowest contrasts. The small loss for the weather-selected pair concerns a gap that was already small. It gives no evidence that the two countries’ fitted surfaces coincide. [Definitions and refit details](../scripts/pilot_neural_pair_selection_figure.jl#L94-L98)

## Checks and next action

From the repository root with the two PR heads available, compare the training gains with #501 and print the published neural figure inputs.

```bash
set -eo pipefail
git show 2c8e77655cc38a13230395fb4d9534a7ded6bb28:notes/results.md |
    grep '^| Country pooling |' | diff -u - <(grep '^| Country pooling |' notes/results.md)
git show 703320319c70f197bbf845383e15c4ba1fcd55d1:manuscript/numbers.md |
    grep '^| Country-specific linear slopes |'
julia --startup-file=no --project=. - <<'JL'
include("scripts/pilot_neural_pair_selection_figure.jl")
for p in PAIR_PROFILE_PANELS
    println((p.direction, p.gap, p.raw_loss, p.remaining_span))
end
JL
make docs PYTHON='python3 -B'
```

The country-pooling conflict is resolved. I checked the published files in disposable copies, including both PRs together. Documentation and Git whitespace checks passed. Julia 1.13.5 printed the table inputs. No new fits, scoring or access to held-out outcomes were needed.

**Review #653 first, then #652.** Keep #653 as the manuscript section. This handoff corrects its supporting material and withdraws the earlier request to extract a second draft. Independent review of the section and integrated ledger remains outstanding.

Run: 2026-12-26 07:19

## Publication record

Starting commit `b1e3c43b7d667b422f69c6eec41f9350c758ec95`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-response-shape` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-response-shape?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-26_2_torkel_codex.md`
- Added `reports/2026-12-26_3_torkel_codex.md`
- Edited `reports/2026-12-26_torkel_codex.md`
