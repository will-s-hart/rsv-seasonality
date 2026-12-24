**Ready for review**

# Resolve the weather figure conflicts on PR #570

**The rebased figure reproduced all 28 table rows and the SVG byte for byte.** [#624](https://github.com/will-s-hart/rsv-seasonality/pull/624) replaces [#570](https://github.com/will-s-hart/rsv-seasonality/pull/570) and carries this figure. The original handoff started from `main` at `2510a6a01d48c8452e878f55350faeec4fbb5827`. See the [24 December revision](2026-12-24_3_torkel_codex.md) for the citation update.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures. To address the [22 December review](https://github.com/will-s-hart/rsv-seasonality/pull/570#issuecomment-7936808814), I put the [partition guide](../scripts/README.md#how-weather-coverage-divides-response-disagreement-m6) after recurrence, kept both [tests](../test/runtests.jl) and added the [#570 citation](../notes/results.md#m6-interpretation). The calculation and its test file match `caa1a42`. Moving the existing sections on the base instead caused conflicts with #583, #586, #587 and #588.

**Empirical replay.** In Okinawa, the difference in mean neural minus linear weather response between 911 shared days and 550 Japan-only days accounted for **35.9–39.7%** of the daily variance in that response gap. The upper bound was below 6% elsewhere. These are rounding bounds from [#552](https://github.com/will-s-hart/rsv-seasonality/pull/552) on 2013–2016 training weather. The [reviewer’s daily estimate](https://github.com/will-s-hart/rsv-seasonality/pull/570#issuecomment-7913200075) was 37.39%. I tested the daily path on synthetic data only. No refit or held outcomes entered this replay.

## Reproduce and check

Choose a fresh `RUN_ID` for each checkout.

```sh
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"
make check
make -j2 test-profile
make docs PYTHON="python3 -B"
```

I used disposable Git copies built from the supplied snapshot and public diffs. The original, rebased and integrated figure outputs matched. The integrated revision passed all three checks on Julia 1.13.5 with the fitting manifest for 1.12.6, including 83 partition assertions. Separate test merges with #582–#591 and [the band profile](https://github.com/will-s-hart/rsv-seasonality/commit/7526935) were clean. [The separate fix for #568](https://github.com/will-s-hart/rsv-seasonality/blob/1f817a3/reports/2026-12-22_2_torkel_codex.md) gave the same tree in both merge orders.

Run: 2026-12-22 12:16

## Publication record

Starting commit `2510a6a01d48c8452e878f55350faeec4fbb5827`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-22-m6-weather-partition-rebase` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-22-m6-weather-partition-rebase?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-22_3_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_response_partition.jl`
- Added `scripts/pilot_response_partition_svg.jl`
- Edited `scripts/pilot_shared_response_agreement.jl`
- Added `test/pilot_response_partition.jl`
- Edited `test/runtests.jl`
