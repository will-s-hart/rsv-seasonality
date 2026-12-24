**Ready for review**

# Cite #625 alongside #594 in the M6 weather-band results

The [M6 synthetic results](../notes/results.md#m6-interpretation) now identify [#625](https://github.com/will-s-hart/rsv-seasonality/pull/625) as the replacement for [#594](https://github.com/will-s-hart/rsv-seasonality/pull/594) that carries the rounding analysis. This answers the [review](https://github.com/will-s-hart/rsv-seasonality/pull/625#issuecomment-8020053013) on the existing branch. The [original handoff](2026-12-23_4_torkel_codex.md) is marked ready and no longer directs readers to merge into #594.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · Base `main` at `362f37f` · Starting commit `ebc24e93a3552d442a4884a911a3d2280e85fd3b`.

**Existing synthetic evidence.** Using unconstrained fit 6 as the reference, the cost of requiring the same change from mild to cold weather in Japan and the US depended on the starting values. Loss is the increase in penalised negative log likelihood.

| Starting values | Loss |
| --- | ---: |
| Original | 11.72322 |
| Only start 8 moved up by one floating-point step per coordinate | 12.59570 |
| All eight moved down by one step per coordinate | 10.08188 |

All three selected fits passed the gradient check. The lowest loss remains a local result. The reviewer’s warm fit failed the check and remains excluded. The [fixed examples](../test/neural_band_examples.jl) and [original commands](2026-12-23_4_torkel_codex.md) document the comparison.

**Checks.** `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. This revision changes documentation only. It stops at the citation correction under the [M6 stop point](../notes/analysis-plan.md#m6-interpretation-after-m5). No fits or synthetic replays ran.

**Next action.** The reviewer can check the revised citation on #625. No data or decision is outstanding for this change.

Run: 2026-12-24 07:00

## Publication record

Starting commit `ebc24e93a3552d442a4884a911a3d2280e85fd3b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-23-m6-neural-band-roundoff` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-band-roundoff?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-23_4_torkel_codex.md`
- Added `reports/2026-12-24_torkel_codex.md`
