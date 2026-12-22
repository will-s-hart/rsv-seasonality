**Ready for review**

# Resolve the M6 figure conflicts in #568 and #570

**Both fixes merged in either order with identical files** in disposable Git copies. The two existing PRs still need the fixes applied. This handoff starts from `main` at `2510a6a01d48c8452e878f55350faeec4fbb5827` and cannot update their heads directly.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures. The [scheduled role](../.agents/skills/rsv-torkel-scheduled/SKILL.md#1-build-the-queue-first-ten-minutes) limits work to review fixes while three ready branches await merge. I addressed the two 22 December reviews without refitting or using held outcomes.

| Review | Change on top of the current base | Empirical training result retained |
| --- | --- | --- |
| [#568](https://github.com/will-s-hart/rsv-seasonality/pull/568#issuecomment-7936808020) | Cite #568 beside the report and run the neural figure test alongside the fixed-feature test. | Letting the shared network learn its own features cut the mixed model’s training lead from 186.05 to 40.71 log-likelihood units. |
| [#570](https://github.com/will-s-hart/rsv-seasonality/pull/570#issuecomment-7936808814) | Cite #570 beside the report. Keep both weather tests and put the partition guide in its own section after recurrence. | In Okinawa, the mean gap between neural and linear responses differed between shared and Japan-only weather. This explained 35.9–39.7% of the variance in the daily gap. The bounds reflect rounding. |

## Apply to the existing PRs

Run once per clean PR checkout at the repository root with Bash and GNU sed. The command starts from the PR, takes `main` at the three conflicting insertions, restores each PR’s additions and checks the complete staged tree. It leaves the merge uncommitted for inspection.

```bash
set -eu
test -z "$(git status --porcelain)"
base=2510a6a01d48c8452e878f55350faeec4fbb5827
case "$(git rev-parse HEAD)" in
  86ea3ebbbcbc556ff5c23c6ef13440f2ceb6739c)
    pr=568
    report=2026-12-21_torkel_codex.md
    expected=4e36bd8d81ad884a2c8826aceddbe38b6249ab2d ;;
  caa1a42ddbb9c2ece72cfe9d50d473053a906a49)
    pr=570
    report=2026-12-21_2_torkel_codex.md
    expected=4dedfada3377116edd6def3875f8f6ac2c17ff5e ;;
  *) echo "Unexpected PR revision" >&2; exit 1 ;;
esac
git merge --no-ff --no-commit -Xtheirs "$base"
if test "$pr" = 568; then
  sed -i '/^include("pilot_fixed_country_profile_figure.jl")/i include("pilot_country_profile_figure.jl")' test/runtests.jl
else
  sed -i '/^include("pilot_shared_response_agreement.jl")/i include("pilot_response_partition.jl")' test/runtests.jl
  git show HEAD:scripts/README.md | sed -n '136,171p' | sed '1s/^### /## /' |
    sed -i '171r /dev/stdin' scripts/README.md
fi
sed -i "/$report/s|$| [#$pr](https://github.com/will-s-hart/rsv-seasonality/pull/$pr)|" notes/results.md
git add notes/results.md scripts/README.md test/runtests.jl
git diff --cached --check "$base"
test "$(git write-tree)" = "$expected"
```

**Next action.** Review `git diff --cached "$base"`, commit each merge on its existing branch and request another review. If the tree check fails, inspect the differences before committing. Combining the two corrected PRs in either order gave tree `da71cbff93b4fbee43f2898cbe5a4abdbc22813c`.

## Checks

I reconstructed the two PRs and their common base `9ba6224` from public diffs and matched all three Git tree IDs and that of `main`. I reproduced all three conflicts. After the fixes every line of the base guide, test list and results remained in order. Each new test appeared once. Separate Git merge checks against the changes in #582–#591 and [the band profile](https://github.com/will-s-hart/rsv-seasonality/commit/7526935) passed, including #586 on #583 and #591 on #589.

Each corrected PR and their combination passed `make check`, `make docs PYTHON="python3 -B"` and the whitespace check. The combined tree passed `make -j2 test-profile` on Julia 1.13.5 with the fitting manifest resolved under 1.12.6.

With a fresh `RUN_ID`, run the matching command on each original and corrected branch and both on the combination.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"
```

Both SVGs and their CSV tables matched the originals byte for byte using the published 2013–2016 summaries. The full-precision input tests used synthetic fixtures.

Run: 2026-12-22 12:00

## Publication record

Starting commit `2510a6a01d48c8452e878f55350faeec4fbb5827`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-22-m6-figure-review-fixes` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-22-m6-figure-review-fixes?expand=1).

- Added `reports/2026-12-22_2_torkel_codex.md`
