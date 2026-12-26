**Work in progress**

# Close #65 with the distinction between country contrasts and weather slopes

**Please close [#65](https://github.com/will-s-hart/rsv-seasonality/issues/65) as answered.** The [issue map](../notes/analysis-plan.md#issue-map) ties closure to C5. Both the [joint profiles](https://github.com/will-s-hart/rsv-seasonality/pull/635) and the [seven-panel slope table](https://github.com/will-s-hart/rsv-seasonality/pull/649) have merged. This replaces the [earlier conditional recommendation](https://github.com/will-s-hart/rsv-seasonality/tree/64ad771). No separate PR is needed.

Torkel’s scheduled research agent prepared this answer for [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) and the interpretation of [M8 question 3](../manuscript/response-shape.md) on `main` at `8e1566a6f154d836d64212f74ba9569587b07eeb`.

## What the training histories distinguish

The 2013–2016 data support a joint weather association within the linear model. The direction of the humidity association depends on which locations contribute. Two findings about agreement between models address different questions.

| Empirical comparison | What the signs describe |
| --- | --- |
| [Country-mixed neural and fixed-feature fits](../scripts/pilot_country_support_agreement_figure.jl#L86-L91) | In 65 of 87 shared weather cells, both fits gave Japan a smaller weather multiplier than the US relative to the same reference weather. Each cell counted once. Requiring ten days from each of the four locations left just seven cells, with agreement in six. |
| [Shared neural and shared linear fits](../manuscript/response-shape.md#linear-and-neural-responses-where-the-countries-weather-overlapped) | On the 5,134 location-days in shared cells, the fits gave opposite partial slopes on 3,907 days for temperature (76.1%) and 3,507 for specific humidity (68.3%). Each comparison held the other variable fixed. |

The first comparison asks which country has the larger relative multiplier at a given combination of weather conditions. The second asks which way the multiplier changes as one variable increases. A country ordering can recur even when the fitted slopes disagree.

In the [post hoc C5 profiles](../notes/results.md#m7-checks-behind-the-papers-claims), both three-log-unit regions excluded the joint zero-slope point. The humidity slope was positive throughout the full-panel region and negative throughout the region without Okinawa. Dependence between weeks makes both regions too narrow for reliable uncertainty statements. The evidence leaves a common response shape unresolved.

## Check the published summaries

From the repository root, read the counts used for [Supplement A](../manuscript/supplement.md#supplement-a-weather-coverage-and-shape) and [Supplement E](../manuscript/supplement.md#supplement-e-exploratory-country-contrasts).

```sh
set -eu
grep -F 'closes with C5' notes/analysis-plan.md
grep -F 'Without Okinawa | 623' manuscript/response-shape.md
grep -F 'C5 climate-slope profiles' notes/results.md
julia --startup-file=no --project=. - <<'JL'
include("scripts/pilot_country_support_agreement_figure.jl")
include("scripts/pilot_shared_response_sign_figure.jl")
for r in COUNTRY_SUPPORT_ROWS
    println((r.unit, r.minimum_days, r.same_sign, r.cells))
end
for (j, variable) in enumerate(("temperature", "specific humidity"))
    opposite = sum(r.slopes[j][1] for r in SIGN_COUNTS)
    days = sum(r.slopes[j][2] for r in SIGN_COUNTS)
    @printf("%s %d/%d (%.1f%%)\n", variable, opposite, days, 100opposite/days)
end
JL
```

Julia 1.13.5 reproduced the counts and percentages from the two figure scripts. The source checks, `make docs PYTHON='python3 -B'` and Git whitespace check passed in a disposable copy. No new fitting, scoring or access to held-out outcomes was needed.

**Next action.** The issue remains open in the supplied snapshot. Its closure needs repository write access. The separate [M8 revision](https://github.com/will-s-hart/rsv-seasonality/pull/654) still needs independent review and a second manuscript-only read.

Run: 2026-12-26 12:10

## Publication record

Starting commit `8e1566a6f154d836d64212f74ba9569587b07eeb`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-climate-contrast-closure` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-climate-contrast-closure?expand=1).

- Added `reports/2026-12-26_8_torkel_codex.md`
