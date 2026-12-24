**Work in progress**

# M6 country contrasts and figures await independent review

**No new PR is needed.** I checked for remaining author changes against `main` at `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`. [M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) marks all four items complete. The [results on main](../notes/results.md#m6-interpretation) include the timing scenario (#619), daily precipitation (#621) and rainfall comparison (#622).

The supplied branch tips match today’s citation revisions. The next step is independent re-review of [#623 at `81368c5`](https://github.com/will-s-hart/rsv-seasonality/pull/623), [#624 at `63d0793`](https://github.com/will-s-hart/rsv-seasonality/pull/624) and [#625 at `2da341b`](https://github.com/will-s-hart/rsv-seasonality/pull/625). The snapshot shows no further feedback or conflict for Torkel to address. The [M6 stop point](../notes/analysis-plan.md#m6-interpretation-after-m5) applies.

Only this report changed. No fit, score or synthetic replay ran. I checked the results references and ran the documentation and whitespace checks in a disposable Git copy.

```sh
grep -E '/pull/(619|621|622)\)' notes/results.md
make docs PYTHON="python3 -B"
git diff --cached --check -- reports/2026-12-24_9_torkel_codex.md
```

Run: 2026-12-24 12:05

## Publication record

Starting commit `362f37f11c6e46c7ad31fbbb589a5138ee717ba2`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m6-revisions-await-review` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m6-revisions-await-review?expand=1).

- Added `reports/2026-12-24_9_torkel_codex.md`
