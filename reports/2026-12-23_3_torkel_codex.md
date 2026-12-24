**Ready for review**

# Rebase the neural comparator figure for #568

**The mixed network’s training advantage fell from 186.05 to 40.71 log-likelihood units when the shared network learnt its own weather features.** In Okinawa the separately trained shared network led by 1.19 units.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · [Review of #568](https://github.com/will-s-hart/rsv-seasonality/pull/568#issuecomment-7936808020) at `86ea3ebbbcbc556ff5c23c6ef13440f2ceb6739c` · Base `main` at `ec68a958d5931738795ff2d5da80da354da6735b`.

[PR #623](https://github.com/will-s-hart/rsv-seasonality/pull/623) replaces [#568](https://github.com/will-s-hart/rsv-seasonality/pull/568) and carries its [figure code](../scripts/pilot_country_profile_figure.jl) and [tests](../test/pilot_country_profile_figure.jl) unchanged. The [test list](../test/runtests.jl) runs the neural figure beside the fixed-feature and weekly gain figures. The [M6 result](../notes/results.md#m6-interpretation) cites both PRs.

## Empirical replay

The [figure and caption](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) compare two shared networks with the same four-unit country-mixed fit on 830 complete native weeks in 2013–2016. Positive gains favour the mixed fit.

| Shared network | Joint | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Uses the mixed network’s features | +186.05 | +51.01 | +26.28 | +35.17 | +73.59 |
| Learns its own features | +40.71 | +11.63 | −1.19 | +16.53 | +13.75 |

Joint gains use more precise totals than the rounded location entries. These are unpenalised comparisons of selected local fits. The [alternative shared fit](https://github.com/will-s-hart/rsv-seasonality/pull/559) reached the weight limit and missed the gradient cut-off. No refit or held outcomes entered this figure.

Run from the repository root with a fresh `RUN_ID`.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

**Checks and limits.** I reproduced the test-list conflict in a disposable Git copy. The original and revised Julia 1.13.5 commands gave byte-identical SVGs and eight-row CSVs from the published tables. The SVG parsed as XML. `make -j2 check test-profile` passed, including 35 neural figure assertions, with the fitting manifest resolved under Julia 1.12.6. The original shared fit, fixed-feature profile and weather map exports were unavailable together. Only a synthetic fixture exercised the unrounded input reader here.

**Integration.** I matched the Git trees for main, #568 and their common base, then tested the merge into the original branch. The [#570 revision](https://github.com/will-s-hart/rsv-seasonality/commit/36957e6081b10574bc101c15b91128350af23244), [#594 revision](https://github.com/will-s-hart/rsv-seasonality/commit/8b90dc46f3d2598f619b37db8ea7e5f430f74ba2) and figure changes from #604 and #613–615 gave the same combined tree in forward and reverse order. That tree passed `make check` and reproduced both output files. `make docs PYTHON="python3 -B"` and Git whitespace checks passed on the revision, the merge and the combination.

**Next action.** The [24 December revision](2026-12-24_2_torkel_codex.md) addresses the citation request on #623. The next step is re-review there.

Run: 2026-12-23 17:00

## Publication record

Starting commit `ec68a958d5931738795ff2d5da80da354da6735b`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-23-m6-neural-comparator-rebase` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-comparator-rebase?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-23_3_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_country_profile_figure.jl`
- Added `test/pilot_country_profile_figure.jl`
- Edited `test/runtests.jl`
