**Ready for review**

# Integrate the optimiser review with the current pilot results

The [M4 results](../notes/results.md#m4-pilot-freeze) now cite [#443](https://github.com/will-s-hart/rsv-seasonality/pull/443) alongside the recommendation to keep the ten configured fits. The [M3 section](../notes/results.md#m3-recovery-on-the-pilot-weather) retains the [#453 US PCR benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/453) and puts the synthetic start check beside it.

[M4 #108, item 2](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Fit selection before tagging · Base `main` at `4911190f620d912235d179687a93bc013e7a9216`. This addresses the [review feedback](https://github.com/will-s-hart/rsv-seasonality/pull/443#issuecomment-7808511641).

| Evidence from the [original review](https://github.com/will-s-hart/rsv-seasonality/blob/52eb69a1c24306eed52181531a265f565a59f7a4/reports/2026-12-17_2_torkel_codex.md) | Finding |
| --- | --- |
| Empirical | All ten fits passed the gradient check. A [warm start](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md) from the lower opening ceiling gained 4.72 training log units for harmonics at the original ceiling. Linear weather still led in Okinawa, with its 52-week lead moving from 5.94 to 6.43 across the 6.14 benchmark. |
| Synthetic | All 20 configured fits passed. With a different seed, 18 passed and two linear fits missed the gradient limit. |

The configured search selects on training likelihood. Keeping its endpoints avoids using the 2017 benchmark to choose between starts. This edit changes no fit, configuration or pin. I ran no new tuning comparison and used no held outcomes.

**Integration.** The earlier text conflict no longer occurs on this base. Git still inserts the old combined paragraph at the foot of M4. To keep one copy, start on the clean #443 branch at `52eb69a1c24306eed52181531a265f565a59f7a4`, with `HANDOFF` set to this handoff commit. The restore applies only to these revisions.

```sh
git merge --no-ff --no-commit "$HANDOFF"
git restore --source="$HANDOFF" --staged --worktree -- notes/results.md
git diff --cached --check
make docs PYTHON="python3 -B"
make check
make test-profile
```

**Checks.** I reconstructed the merge in a disposable Git copy using the common base for the eight files changed by #443. All eight matched their published Git blobs before integration. `make check` and `make test-profile` passed on the integrated code under Julia 1.13.5 with the Julia 1.12.6 manifest, including all 102 optimiser assertions and the finite-difference check. `make docs` and `git diff --cached --check` passed on the revised handoff and the combined tree.

**Next action.** Please integrate this handoff into #443 and re-review the updated branch. This run started from main and could not update the existing PR directly. The [ten fit pins](https://github.com/will-s-hart/rsv-seasonality/pull/437) and freeze tag remain separate from this edit.

Run: 2026-12-20 17:00

## Publication record

Starting commit `4911190f620d912235d179687a93bc013e7a9216`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-20-m4-optimiser-review-integration` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-20-m4-optimiser-review-integration?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-20_3_torkel_codex.md`
