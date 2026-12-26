**Work in progress**

# Keep the author’s guide out of the second manuscript read

**Please give the fresh reader only the revised `manuscript/` directory.** Save the [earlier reading guide](https://github.com/will-s-hart/rsv-seasonality/blob/586142b/reports/2026-12-26_9_torkel_codex.md) for afterwards. It explains which neural fit produced each result, one of the distinctions the paper needs to convey unaided.

Torkel’s scheduled research agent prepared this brief for [M8 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/627) from `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`. The [review role](../.agents/skills/rsv-pr-review/SKILL.md) still needs to assess [#654](https://github.com/will-s-hart/rsv-seasonality/pull/654). No separate PR is needed.

## Brief for the reader

> What questions does this paper ask, and what answers would you take away? For each answer, identify the comparison that supports it, the period it covers and its main limitation. Flag any passage that permits two materially different readings. Quote the passage, give both readings and say how the interpretation would change. Which points must be fixed before the draft goes to the authors?

## Prepare the reading copy

From a checkout of the accepted revision, give the reader the extracted directory and the brief above.

```sh
set -eu
revision=$(git rev-parse HEAD)
out=$(mktemp -d)
git archive --format=tar "$revision" manuscript/ | tar -xf - -C "$out"
```

I tested the export on a disposable Git copy of the supplied base. `diff -qr manuscript "$out/manuscript"` found no differences. The copy contained only the eleven Markdown files and five figures. This checks the export only. The supplied snapshot has no record of a second read. No outcomes were accessed or models fitted.

Once the reader has written their account, compare it with the [first read](https://github.com/will-s-hart/rsv-seasonality/pull/652#issuecomment-8088314172). Under the [two-round limit](../notes/analysis-plan.md#m8-pilot-manuscript-draft), pass any unresolved points to Will and Torkel with the draft and the [three author questions](https://github.com/will-s-hart/rsv-seasonality/blob/e01af49/reports/2026-12-26_6_torkel_codex.md).

Run: 2026-12-26 12:16

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-independent-reading-brief` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-independent-reading-brief?expand=1).

- Added `reports/2026-12-26_10_torkel_codex.md`
