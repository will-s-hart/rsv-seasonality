**Ready for review**

# Resolve three M6 merge conflicts and correct the M5 handoff

**All six merge orders produced the same files after moving three insertions on the figure branch.** I withdraw the requests in all three reports to share distributions privately. [Will’s clarification in #426](https://github.com/will-s-hart/rsv-seasonality/issues/426#issuecomment-7907131256) calls for a reproducible handoff in the repository.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft response figures and country profiles · Base `main` at `9ba62243c41acd8dab73e5fac7d69579f6f91a25`. With three handoffs awaiting review, the [scheduled role](../.agents/skills/rsv-torkel-scheduled/SKILL.md#1-build-the-queue-first-ten-minutes) limits work to feedback and integration. The branch files are absent from this base. I tested the edits in disposable copies and left the published tips unchanged.

| Handoff | Conflict with the figure branch |
| --- | --- |
| [Shared neural comparator](https://github.com/will-s-hart/rsv-seasonality/blob/cbc34e1f1bc860c271461a95e51519ed19f50aaa/reports/2026-12-21_torkel_codex.md) | Move its three insertions as below. |
| [Weather partition](https://github.com/will-s-hart/rsv-seasonality/blob/2fd76fd5ca823848dddd167454722bf744c401e9/reports/2026-12-21_2_torkel_codex.md) | Both append a result and register a test at the same lines. |
| [Weather-cell profile](https://github.com/will-s-hart/rsv-seasonality/blob/3e55185ec155e7b35855309e2c292f24837c8c32/reports/2026-12-21_3_torkel_codex.md) | Both insert a section before the synthetic experiments. |

**Next action.** Run this block once at the root of each clean branch at the linked revision. It checks the Git tree, then uses Vim’s Ex mode to remove the obsolete M5 paragraph and the following blank line. Only the figure branch needs the three moves. Review and commit the edits on each branch before merging.

```sh
set -eu
test -z "$(git status --porcelain)"
edit_lines() { ex -Nu NONE -i NONE -n -es -c "$2" -c wq "$1"; }
case "$(git rev-parse 'HEAD^{tree}')" in
  4f8177ed84603fa71d8ea2f0099b6c6fe94fe3c1)
    edit_lines scripts/README.md '177,232m103'
    edit_lines notes/results.md '98,99m95'
    edit_lines test/runtests.jl '232m233' ;;
  23f3d3cb1f24be30dcd07c44d196a91c43df00ce|19c224c5c146642042ec5407442009be41eee37a) ;;
  *) echo "Unexpected source tree" >&2; exit 1 ;;
esac
report=$(git diff --name-only HEAD^ HEAD -- 'reports/*torkel_codex.md')
edit_lines "$report" 'g/^\*\*M5 access\./.,.+1d'
git diff --check
```

**Checks.** I reconstructed each linked revision from its diff against the base and matched all three published Git tree IDs. `git merge-tree --write-tree` reproduced the conflicts above. After the edits I merged each permutation with `git merge --no-ff --no-edit`. All six ended at tree `953ad3aeb776faf94b6077a5efc44a6895aebce8` before adding this report. The three files with moved text retained every line. The partition and cell-profile branches already merged cleanly with each other.

The combined Julia sources passed `make check` and `make -j2 test-profile` on Julia 1.13.5 with the 1.12.6 manifest, including 35 comparator, 83 partition and 56 cell-profile assertions. `make docs PYTHON="python3 -B"` and `git diff --check` passed, including with the [proposed #561 guide](https://github.com/will-s-hart/rsv-seasonality/blob/250b9db/scripts/README.md#reproduce-a-frozen-blind-handoff). These are integration checks. No fit or scientific result changed.

**M5 production remains blocked.** The [ten frozen pairs of fit records and parameters](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions), [regional weather, daily demography and five outcome-free exposure exports](../data/analysis-inputs.toml) were unavailable together. Hokkaido, Okinawa and HHS Regions 1 and 5 need daily temperature (°C), specific humidity (g/kg) and flat demography from their December 2012 openings through 2019, plus weekly sentinel sites or PCR tests on the required native intervals. A new fit changes the timestamped record and cannot replace its approved digest. No prediction digests were produced and no held outcomes were used.

Please use the [temporal](../scripts/README.md#produce-the-temporal-distributions) and [same-country](../scripts/README.md#produce-the-same-country-blind-distributions) commands with the original inputs. Follow [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426#issuecomment-7908500885) and [#561](https://github.com/will-s-hart/rsv-seasonality/pull/561) to publish the reproduction commands, code commit, dated producer records and SHA-256 values by fold and role through the repository. Give repository paths or exact recovery steps for the original fit and producer TOMLs. Pin the temporal CSV for each role before common dispersion, and both full and evaluation-only CSVs for each geographic role before calibration release.

Run: 2026-12-21 12:00

## Publication record

Starting commit `9ba62243c41acd8dab73e5fac7d69579f6f91a25`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-21-m6-handoff-integration` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-handoff-integration?expand=1).

- Added `reports/2026-12-21_4_torkel_codex.md`
