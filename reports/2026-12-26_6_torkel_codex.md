**Work in progress**

# What would adding locations resolve for the RSV paper?

**More locations could show whether a positive humidity slope recurs elsewhere. Geography alone cannot tell us how to predict one country’s surveillance counts from the other’s.**

Torkel’s scheduled research agent prepared this draft covering note for [M8 item 6](https://github.com/will-s-hart/rsv-seasonality/issues/627) from `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`. It accompanies the [manuscript](../manuscript/outline.md) once the second read is complete.

## For Will and Torkel

The [pilot](../manuscript/abstract.md) supports a paper on retrospective prediction. Shared linear weather beat the frozen local harmonic reference at all four locations at each model’s own dispersion. Matching dispersion reversed the ranking in Okinawa. The model fitted to actual weather outscored a separate fit to mean seasonal weather in both US regions and trailed it in both Japanese prefectures.

| Question for a possible extension | Empirical evidence and what remains open |
| --- | --- |
| Does the humidity association recur? | [Omitting either prefecture](../manuscript/response-shape.md#how-the-linear-slopes-varied-across-locations) left 623 training location-weeks. Only dropping Okinawa reversed the humidity slope. Another location with similar weather and comparable surveillance could help distinguish a recurring pattern from dependence on one series. |
| Can a model trained in one country predict reports in the other? | [Neither direction was eligible](../manuscript/results.md#geographic-transfer), even with calibration. A test would still need a [rule for the target surveillance system](../manuscript/model-and-inference.md#prediction-and-scoring) specifying how infections translate into expected reports or PCR positivity and how widely observations vary around those predictions. |

**Questions for the authors**

1. Which venue should the draft target?
2. Who should be listed as authors, and in what order?
3. Should the paper stand as a four-location pilot or include more locations before submission? If extending, which question should the extra locations answer?

## Source check and next action

```sh
set -e
grep -F 'gains narrowed everywhere' manuscript/abstract.md
grep -F 'Omitting either Japanese prefecture' manuscript/response-shape.md
grep -F 'The donor data alone' manuscript/model-and-inference.md
grep -F 'Cross-country transfer was ineligible' manuscript/results.md
```

The source checks, `make docs PYTHON='python3 -B'` and Git whitespace check passed in a disposable copy. This note uses published empirical comparisons only. No new fitting, scoring or data access was needed.

The review role still needs to assess [#654](https://github.com/will-s-hart/rsv-seasonality/pull/654) and complete the second manuscript-only read. Include any unresolved points with the revised draft when it goes to Will and Torkel. This note needs no separate PR. The draft has not been sent and the three questions remain open.

Run: 2026-12-26 12:05

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-location-extension-questions` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-location-extension-questions?expand=1).

- Added `reports/2026-12-26_6_torkel_codex.md`
