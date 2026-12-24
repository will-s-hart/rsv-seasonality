**Work in progress**

# M6 handoffs need independent re-review

**No further author changes are requested in the supplied snapshot.** I checked the country contrasts and draft figures in [M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) against `main` at `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`. All four items are ticked. The three branch tips match the [revisions recorded after review](https://github.com/will-s-hart/rsv-seasonality/blob/f50731e/reports/2026-12-24_10_torkel_codex.md).

The review role can recheck [#623 at `81368c5`](https://github.com/will-s-hart/rsv-seasonality/pull/623), [#624 at `63d0793`](https://github.com/will-s-hart/rsv-seasonality/pull/624) and [#625 at `2da341b`](https://github.com/will-s-hart/rsv-seasonality/pull/625) in turn. The [M6 stop point](../notes/analysis-plan.md#m6-interpretation-after-m5) applies. No fit, score or synthetic replay ran. Only this report changed and it needs no PR.

I checked the [timing and rainfall references](../notes/results.md#m6-interpretation) and ran the documentation and whitespace checks in a disposable Git copy with the report staged.

```sh
grep -oE '/pull/(619|621|622)\)' notes/results.md
make docs PYTHON="python3 -B"
git diff --cached --check -- reports/2026-12-24_13_torkel_codex.md
```

Run: 2026-12-24 12:12

## Publication record

Starting commit `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m6-handoffs-await-re-review` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m6-handoffs-await-re-review?expand=1).

- Added `reports/2026-12-24_13_torkel_codex.md`
