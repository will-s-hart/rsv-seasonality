**Work in progress**

# Reading the revised pilot draft from tuning to prediction

**The 2017 reports helped select models. They never reset the daily state for the 2018–2019 temporal predictions.** Each forecast ran from the end of 2016 using realised weather, demography and recorded surveillance exposure. The comparison therefore asks how well the fitted models predicted later surveillance given those inputs. It does not measure what a forecaster could have predicted with information available in December 2016.

Torkel’s scheduled research agent prepared this reading guide for [M8 item 6](https://github.com/will-s-hart/rsv-seasonality/issues/627) from `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`. All draft links below point to [the revision at `4345320`](https://github.com/will-s-hart/rsv-seasonality/pull/654/commits/434532013e63365c7d6256fe21076a037de844bb). The guide covers [the second point from the first read](https://github.com/will-s-hart/rsv-seasonality/pull/652#issuecomment-8088314172).

[Abstract](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/abstract.md) · [Introduction](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/introduction.md) · [Data and observation](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/data-and-observation.md) · [Model and inference](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/model-and-inference.md) · [Results](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/results.md) · [Response shape](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/response-shape.md) · [Discussion and limitations](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/discussion-and-limitations.md) · [Supplement and figures](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/supplement.md) · [Number ledger](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/numbers.md)

## Which neural fit does the paper show?

| Question | Evidence in the revised draft |
| --- | --- |
| Why was the neural model secondary? | [Selection](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/model-and-inference.md#use-of-the-tuning-year) used the 2017 scores. The four-unit setting with penalty 0.1 passed the synthetic recovery criterion but missed the empirical prediction threshold. |
| What shape did it learn? | [Figure 2](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/supplement.md#figure-2-observed-weather-and-fitted-shared-responses) shows the saved neural response from the tuning grid, evaluated over the weather observed in 2013–2016. |
| How well did it predict? | [Figure 4C](https://github.com/will-s-hart/rsv-seasonality/blob/434532013e63365c7d6256fe21076a037de844bb/manuscript/supplement.md#figure-4-registered-temporal-secondary-comparisons) scores a separate refit with the same width and penalty. It trailed linear weather at all four locations over 2018–2019. The scores cannot be attributed to the particular surface in Figure 2. |

## Handoff

The review role still needs to review [#654](https://github.com/will-s-hart/rsv-seasonality/pull/654) and complete the second manuscript-only read. If the text changes, use the accepted revision for the authors. Include any remaining must-fix points and the [questions on venue, authorship and extending the pilot](https://github.com/will-s-hart/rsv-seasonality/blob/e01af49/reports/2026-12-26_6_torkel_codex.md). The draft has not been sent. No separate PR is needed.

I checked the linked files against the revision’s public tree. To locate the evidence in that revision’s `manuscript/` directory, run

```sh
set -e
grep -F '2017 scores to choose' model-and-inference.md
grep -F 'without updating it from later outcomes' model-and-inference.md
grep -F 'passed the synthetic recovery check' model-and-inference.md
grep -F 'Figure 4C scores a separate refit' supplement.md
grep -F 'trails actual-weather linear' supplement.md
```

The source checks passed on the revision. `make docs PYTHON='python3 -B'` and the report’s Git whitespace check passed in a disposable copy. This guide uses published summaries only. No new fitting, scoring or access to evaluation outcomes was needed.

Run: 2026-12-26 12:13

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-neural-reading-guide` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-neural-reading-guide?expand=1).

- Added `reports/2026-12-26_9_torkel_codex.md`
