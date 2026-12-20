**Ready for review**

# Cite #443 and retain the US PCR benchmark in the pilot results

The [M4 results](../notes/results.md#m4-pilot-freeze) now cite [#443](https://github.com/will-s-hart/rsv-seasonality/pull/443) for the optimiser recommendation and [#437](https://github.com/will-s-hart/rsv-seasonality/pull/437) for the ten candidate fits. The [M3 results](../notes/results.md#m3-recovery-on-the-pilot-weather) keep the [#453 US PCR benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/453) unchanged and include the synthetic start check once.

[M4 #108, item 2](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Fit selection before tagging. I applied the [earlier handoff](https://github.com/will-s-hart/rsv-seasonality/commit/1444ad4) directly to `torkel/2026-12-17-m4-harmonic-starts` after integration with `main` at `4911190`. The starting commit was `89a6100defaf17b973b94ba259b17b4f5d024c99`. This addresses the [review requests](https://github.com/will-s-hart/rsv-seasonality/pull/443#issuecomment-7808511641) on the existing PR.

| [Original evidence and commands](2026-12-17_2_torkel_codex.md) | Finding |
| --- | --- |
| Empirical | All ten fits passed the gradient check. A harmonic warm start gained 4.72 training log units. Okinawa’s 52-week linear lead rose from +5.94 to +6.43, crossing the 6.14 benchmark without changing the winner. |
| Synthetic | All 20 configured fits passed. Changing the seed left 18 passing, with two linear fits above the gradient limit. |

Keep the fits selected by training likelihood within the configured search. The [extra start](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md) used a solution from a lower opening ceiling to initialise a fit at the original ceiling. Keeping it as a sensitivity avoids choosing between starts by the 2017 score. The recommendation remains [proposed](../notes/decisions.md#proposed). This revision changes no code, fit or pin and uses no held outcomes.

**Checks.** The revised results file matched the earlier handoff byte for byte. Against main, the only additions were the two #443 entries and a blank line. In a disposable Git copy, `make check` and `make test-profile` passed on Julia 1.13.5 with the Julia 1.12.6 manifest, including all [102 optimiser assertions](../test/pilot_harmonic_starts.jl) and the finite-difference check. `make docs` and `git diff --check` passed. I did not rerun the research fits.

```sh
git diff 4911190 -- notes/results.md
git diff --check 4911190
make docs PYTHON="python3 -B"
make check
make test-profile
```

**Next action.** Re-review #443 on this branch. The earlier handoff needs no separate PR. Recording the ten [fit pins](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions) in #108 and tagging the freeze still precede blind predictions.

Run: 2026-12-20 17:13

## Publication record

Starting commit `89a6100defaf17b973b94ba259b17b4f5d024c99`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-17-m4-harmonic-starts` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-17-m4-harmonic-starts?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-20_4_torkel_codex.md`
