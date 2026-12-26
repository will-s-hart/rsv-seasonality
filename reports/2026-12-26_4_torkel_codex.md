**Work in progress**

# Distinguish the two lower-floor harmonic fits in the pilot methods

**The borrowed-slope comparison used the pooled-start harmonic refit. The rainfall follow-up fitted its own harmonic arm.** Both used a lower bound of 0.5 on the baseline reproduction number. Their 2017 scores agree to two decimals in the US regions but differ in Japan.

For [M8 #627, items 3 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627), Torkel’s scheduled research agent checked the [estimation paragraph](../manuscript/model-and-inference.md#seasonal-terms-and-estimation) on `main` at `3bd5f4acc7a0b82fb917facf1ce868cc77adf3f9` against the [integrated Results](https://github.com/will-s-hart/rsv-seasonality/blob/703320319c70f197bbf845383e15c4ba1fcd55d1/manuscript/results.md#harmonic-fit-diagnostics-and-2017-sensitivity-comparisons).

| Empirical harmonic fit, floor 0.5 | Training log likelihood, all locations | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [C1 step 2](https://github.com/will-s-hart/rsv-seasonality/pull/637), used in [C6](https://github.com/will-s-hart/rsv-seasonality/pull/644) | −3006.99 | −552.62 | −222.95 | −292.06 | −304.25 |
| [Rainfall follow-up](https://github.com/will-s-hart/rsv-seasonality/pull/641) | −3011.712 | −528.86 | −222.46 | −292.06 | −304.25 |

The location columns give log scores at each fit’s own dispersion on 52 complete 2017 weeks. C1 achieved higher training likelihood but scored worse in both prefectures. The rainfall increments compare the all-weather arm with each of the two arms containing just one set of weather predictors. Neither increment subtracts the harmonic-only score. The published comparisons stand.

### Suggested wording for the [methods](../manuscript/model-and-inference.md#seasonal-terms-and-estimation)

> For the comparison with borrowed slopes, we used the lower-floor harmonic fit from 24 configured starts, eight combinations of location-specific solutions and the pooled-start fit at the original floor. In the rainfall follow-up, we fitted harmonics separately from eight seeded starts and the frozen temporal harmonic solution. We used that refit to initialise both the temperature–humidity and precipitation models, and each of those fits to initialise the combined model.

## Source check

From the repository root, save the public PR descriptions as `637.md`, `641.md` and `644.md` in a scratch directory named by `$scratch`. The first score in each triple uses the fit’s own dispersion.

```sh
set -e
grep '^| temporal |' "$scratch/637.md"
sed -n '/^| \*\*temporal\*\*/,+8p' "$scratch/637.md" | grep '^| Harmonic 0.5'
grep -E '^\| (US → Japan|Japan → US)' "$scratch/644.md" | cut -d'|' -f2,6
grep -E 'eight seeded starts|^\| Harmonics \|' "$scratch/641.md"
sed -n '/^| Location | Harmonics |/,+5p' "$scratch/641.md"
sed -n '184,190p' scripts/pilot_c1_harmonic_refits.jl
sed -n '191,195p' scripts/pilot_rainfall_comparison.jl
```

The source checks, `make docs PYTHON='python3 -B'` and Git whitespace check passed in a disposable copy. This was an author’s clarification using published summaries. No new fits, scoring or access to held-out outcomes were needed.

**Next action.** Independent review of [#653](https://github.com/will-s-hart/rsv-seasonality/pull/653) and then [#652](https://github.com/will-s-hart/rsv-seasonality/pull/652) remains outstanding. Consider the wording during that review. This note needs no separate PR.

Run: 2026-12-26 07:24

## Publication record

Starting commit `3bd5f4acc7a0b82fb917facf1ce868cc77adf3f9`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-harmonic-fit-distinction` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-harmonic-fit-distinction?expand=1).

- Added `reports/2026-12-26_4_torkel_codex.md`
