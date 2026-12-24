**Work in progress**

# M8 methods await the manuscript outline

**Please review the [outline in #630](https://github.com/will-s-hart/rsv-seasonality/pull/630) first.** Its merge unblocks the model and inference section of [M8, item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627). The [queue](../notes/analysis-plan.md#queue) requires the outline on `main`. The supplied base `fdce50bb3d748891cd3a797bf10d980d5c959c7d` has no manuscript directory.

For [M7, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626), please open the PR from the existing [slope table handoff at `9034a68`](https://github.com/will-s-hart/rsv-seasonality/blob/9034a68/reports/2026-12-24_18_torkel_codex.md). The response shape section needs both that table and the [profile in #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) merged, as well as the outline.

This run needs no separate PR. No model was fitted or scored. I checked the base and queue against the supplied branch and PR list, then ran the documentation and whitespace checks in a disposable Git copy.

```sh
test ! -d manuscript
grep -A 4 "Order | Torkel's side" notes/analysis-plan.md
make docs PYTHON="python3 -B"
git diff --cached --check -- reports/2026-12-24_19_torkel_codex.md
```

Run: 2026-12-24 17:33

## Publication record

Starting commit `fdce50bb3d748891cd3a797bf10d980d5c959c7d`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m8-outline-dependency` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m8-outline-dependency?expand=1).

- Added `reports/2026-12-24_19_torkel_codex.md`
