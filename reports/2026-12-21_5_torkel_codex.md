**Ready for review**

# Show how the choice of shared network changes the Japan–US comparison

**The mixed network’s lead fell from 186.05 to 40.71 training log-likelihood units when the shared network learnt its own weather features.** In Okinawa, the separately trained shared network led by 1.19 units.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figure for the [country contrasts](https://github.com/will-s-hart/rsv-seasonality/issues/65). This revises `torkel/2026-12-21-m6-neural-country-contrast-figure` from `cbc34e1f1bc860c271461a95e51519ed19f50aaa` against `main` at `9ba6224`.

## Empirical comparison

The [figure](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) uses the same four-unit mixed network and 830 complete native weeks in 2013–2016 in both rows. Positive differences favour the mixed network.

| Shared comparator | Joint gain | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Uses the mixed network’s hidden features | +186.05 | +51.01 | +26.28 | +35.17 | +73.59 |
| Learns its own hidden features | +40.71 | +11.63 | −1.19 | +16.53 | +13.75 |

Joint values use more precise totals than the rounded location scores. The revised caption explains why the second row uses the saved shared fit. In [Will’s restart check](https://github.com/will-s-hart/rsv-seasonality/pull/559), another shared fit lowered the penalised objective by 4.30 but reached the weight limit with a maximum absolute gradient of 4.28 against a cutoff of `1e-4`. These are comparisons of selected local fits.

## Reproduction and integration

Run from a clean checkout with a fresh `RUN_ID`.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

I regenerated the figure from the [published tables](2026-12-21_torkel_codex.md#empirical-training-results). The full-precision mode still needs the original shared fit, fixed-feature profile and weather map. I tested that mode on a constructed fixture only. No new fit or held outcomes entered this revision.

I moved the figure instructions, result and test registration. All six merge orders with the [weather partition](https://github.com/will-s-hart/rsv-seasonality/commit/2fd76fd5ca823848dddd167454722bf744c401e9) and [cell profile](https://github.com/will-s-hart/rsv-seasonality/commit/3e55185ec155e7b35855309e2c292f24837c8c32) gave identical trees in disposable Git copies. The revised branch also merged cleanly in separate `git merge-tree --write-tree` checks against each PR from #556 to #566. At those revisions, the partition branch still conflicts with #556 in `test/runtests.jl` and #559 in `notes/results.md`. The cell profile conflicts with #556 in `scripts/README.md` and #565 in `notes/results.md`. Those fixes belong on the respective branches.

`make check`, `make -j2 test-profile`, `make docs PYTHON="python3 -B"` and `git diff --check` passed. On the combined Torkel branches, `make -j2 check test-profile-pilot_tuning_score` and the docs check passed, including 35 figure, 83 partition and 56 cell-profile assertions. Julia 1.13.5 used the fitting manifest for 1.12.6.

I removed the obsolete M5 request from the earlier report. [Will’s clarification](https://github.com/will-s-hart/rsv-seasonality/issues/426#issuecomment-7907131256) calls for reproduction instructions and records in the repository.

**Next action.** Review the [caption](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) alongside #559. Use the separately trained comparator for the main comparison and the fixed-feature profile to show how the restriction changes it.

Run: 2026-12-21 12:10

## Publication record

Starting commit `cbc34e1f1bc860c271461a95e51519ed19f50aaa`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-21-m6-neural-country-contrast-figure` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-country-contrast-figure?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-21_5_torkel_codex.md`
- Edited `reports/2026-12-21_torkel_codex.md`
- Edited `scripts/README.md`
- Edited `test/runtests.jl`
