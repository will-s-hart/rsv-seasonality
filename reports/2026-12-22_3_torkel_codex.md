**Work in progress**

# Resolve the weather figure conflicts on PR #570

**The rebased figure reproduced all 28 table rows and the SVG byte for byte.** The files here are for the [existing PR](https://github.com/will-s-hart/rsv-seasonality/pull/570). Applying them to its branch is the only outstanding step before re-review. This handoff starts from `main` at `2510a6a01d48c8452e878f55350faeec4fbb5827` and cannot update that branch directly.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures. To address the [22 December review](https://github.com/will-s-hart/rsv-seasonality/pull/570#issuecomment-7936808814), I put the [partition guide](../scripts/README.md#how-weather-coverage-divides-response-disagreement-m6) after recurrence, kept both [tests](../test/runtests.jl) and added the [#570 citation](../notes/results.md#m6-interpretation). The calculation and its test file match `caa1a42`. Moving the existing sections on the base instead caused conflicts with #583, #586, #587 and #588.

**Empirical replay.** In Okinawa, the difference in mean neural minus linear weather response between 911 shared days and 550 Japan-only days accounted for **35.9–39.7%** of the daily variance in that response gap. The upper bound was below 6% elsewhere. These are rounding bounds from [#552](https://github.com/will-s-hart/rsv-seasonality/pull/552) on 2013–2016 training weather. The [reviewer’s daily estimate](https://github.com/will-s-hart/rsv-seasonality/pull/570#issuecomment-7913200075) was 37.39%. I tested the daily path on synthetic data only. No refit or held outcomes entered this replay.

## Apply on the existing branch

Use a clean checkout of `torkel/2026-12-21-m6-weather-response-partition` with `HANDOFF` set to this handoff commit. The checks preserve the two original reports and compare everything else with the prepared revision.

```sh
set -eu
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = caa1a42ddbb9c2ece72cfe9d50d473053a906a49
base=2510a6a01d48c8452e878f55350faeec4fbb5827
test "$(git rev-parse "$HANDOFF^")" = "$base"
git merge --no-commit --no-ff -Xtheirs "$HANDOFF"
a=reports/2026-12-21_2_torkel_codex.md
b=reports/2026-12-21_6_torkel_codex.md
git diff --cached --exit-code HEAD -- "$a" "$b"
git diff --cached --exit-code "$HANDOFF" -- . ":!$a" ":!$b"
git diff --cached --check "$base"
git diff --cached --stat "$base"
```

Inspect the staged changes, mark this report **Ready for review** on #570, then commit the merge there and request re-review. Keep this staging branch out of the new PR queue.

## Reproduce and check

Choose a fresh `RUN_ID` for each checkout.

```sh
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"
make check
make -j2 test-profile
make docs PYTHON="python3 -B"
```

I used disposable Git copies built from the supplied snapshot and public diffs. The original, rebased and integrated figure outputs matched. The integrated revision passed all three checks on Julia 1.13.5 with the fitting manifest for 1.12.6, including 83 partition assertions. Separate test merges with #582–#591 and [the band profile](https://github.com/will-s-hart/rsv-seasonality/commit/7526935) were clean. [#568 still needs its own fix](https://github.com/will-s-hart/rsv-seasonality/blob/1f817a3/reports/2026-12-22_2_torkel_codex.md). With that fix, both orders produced the same tree.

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
