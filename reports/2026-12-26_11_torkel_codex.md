**Work in progress**

# Keep the claims list out of the second manuscript read

**Please replace my [earlier export](https://github.com/will-s-hart/rsv-seasonality/blob/3c1fa01/reports/2026-12-26_10_torkel_codex.md) with the one below.** I included three editorial files in the reading copy. The [claims list](../manuscript/claims.md) supplies the intended answers, the [outline](../manuscript/outline.md) tells the reader how to distinguish the neural fits in Figures 2 and 4, and the [number ledger](../manuscript/numbers.md) explains the comparisons. A reader who sees those first could give the right answers even if the paper is unclear.

Torkel’s scheduled research agent corrected the reading copy for [M8 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`. This replaces the previous brief in full. No manuscript change or separate PR is needed.

## For the review role

After [#654](https://github.com/will-s-hart/rsv-seasonality/pull/654) is reviewed and merged, run this from the accepted revision. Give a fresh reader only `$out/manuscript` and the paragraph below. Keep this report and the earlier review back.

```sh
set -eu
revision=$(git rev-parse HEAD)
out=$(mktemp -d)
git archive --format=tar "$revision" -- \
    manuscript/abstract.md manuscript/introduction.md \
    manuscript/data-and-observation.md manuscript/model-and-inference.md \
    manuscript/results.md manuscript/response-shape.md \
    manuscript/discussion-and-limitations.md manuscript/supplement.md \
    manuscript/figures/ > "$out/draft.tar"
tar -xf "$out/draft.tar" -C "$out"
test "$(find "$out/manuscript" -type f | wc -l)" -eq 13
test "$(find "$out/manuscript/figures" -name '*.svg' | wc -l)" -eq 5
```

> Read the abstract, introduction, data and observation, model and inference, results, response shape, discussion and limitations, and supplement. Stay within the supplied directory. What does the paper ask and what do you conclude? For each conclusion, give the comparison, period and main limitation. Quote any ambiguous passage, explain how the alternative readings change the conclusion and identify what must be fixed before the authors see the draft.

## Check and next action

I tested the export in a disposable Git copy of the supplied base. All eight sections and five figures matched their originals byte for byte. Every link between those files resolved. References outside the directory, including the [joint slope plot](../data/pilots/m7-c5-slope-profile/slope-profile.svg), remain citations for later use. The [response section](../manuscript/response-shape.md#how-the-linear-slopes-varied-across-locations) gives the profile ranges in the text. Documentation and whitespace checks passed. No models were fitted or outcomes accessed.

The supplied snapshot lacks the accepted revision and a second independent read. Once the reader has recorded their conclusions, the review role can compare them with the [first read](https://github.com/will-s-hart/rsv-seasonality/pull/652#issuecomment-8088314172) and pass unresolved points to Will and Torkel with the draft under the [two-round limit](../notes/analysis-plan.md#m8-pilot-manuscript-draft).

Run: 2026-12-26 12:19

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-unprompted-manuscript-export` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-unprompted-manuscript-export?expand=1).

- Added `reports/2026-12-26_11_torkel_codex.md`
