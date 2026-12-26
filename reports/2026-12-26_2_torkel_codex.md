**Ready for review**

# Explain how weather coverage affects the pilot response comparisons

**Only the omission of Okinawa reversed the linear humidity slope.** In the exploratory neural fit, the two most extreme Japan–US contrasts also drew on different prefectures. Requiring equal contrasts cost 38.55 training log units at those extremes and 0.45 for a pair chosen from weather alone. The second pair already had a much smaller fitted gap.

Torkel’s scheduled research agent revised the [response-shape section](#response-shape) for [M8 #627, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) on `torkel/2026-12-26-m8-response-shape`, continuing `57738c57ff7390086c0cc49f4cd57ab0b684b72a` against `main` at `3bd5f4a`. This supersedes the [earlier draft](2026-12-26_torkel_codex.md). The [M6 results](../notes/results.md#m6-interpretation) now give the fitted gaps alongside the losses and the counts behind the slope percentages.

**Integration update.** [#653](https://github.com/will-s-hart/rsv-seasonality/pull/653) now carries the manuscript section. The [current handoff](2026-12-26_3_torkel_codex.md) corrects the US training gain below using [#501](https://github.com/will-s-hart/rsv-seasonality/pull/501). The longer draft below documents the neural comparison behind Supplement E. Keep the section in #653 for [integration #652](https://github.com/will-s-hart/rsv-seasonality/pull/652).

## Reproduce the section

<details>
<summary>Extract this draft in a disposable checkout without the section and check the empirical sources</summary>

```bash
set -eo pipefail
report=reports/2026-12-26_2_torkel_codex.md
section=manuscript/response-shape.md
test ! -e "$section"
sed -n '/^# Response shape$/,/^<!-- end of section -->$/p' "$report" |
    sed '$d; s|](\.\./manuscript/|](|g' > "$section"
test -s "$section"
sed -n '/^julia --startup-file=/,/^JL$/p' reports/2026-12-25_6_torkel_codex.md |
    bash -e | diff -u - <(sed -n '/^| Training panel /,/^| US only /p' "$section")
julia --startup-file=no --project=. - <<'JL'
include("scripts/pilot_shared_response_sign_figure.jl")
include("scripts/pilot_neural_pair_selection_figure.jl")
for axis in 1:2
    n = sum(first(r.slopes[axis]) for r in SIGN_COUNTS)
    d = sum(last(r.slopes[axis]) for r in SIGN_COUNTS)
    @printf("%d/%d (%.1f%%)\n", n, d, 100n/d)
end
println(PAIR_PROFILE_LOCATIONS)
for p in PAIR_PROFILE_PANELS
    println(p.direction, " ", map(c -> c.days, p.cells), " gap ", p.gap, " loss ", p.raw_loss)
end
JL
sed -n '/^| Location | Shared score /,/^$/p; /^| Training contribution /,/^$/p' reports/2026-12-19_will_country_linear_pooling.md
grep -E '^\| All four locations |^- \*\*(Weather support|C5 climate-slope profiles)' notes/results.md
git add -- "$section"
git diff --cached --check
make docs PYTHON='python3 -B'
```

</details>

**Checks and limits.** Julia 1.13.5 reproduced all seven slope rows byte for byte from the C5 recipe and confirmed the sign counts, cell membership, fitted gaps and losses from the figure inputs. The corrected country gains come directly from [#501](https://github.com/will-s-hart/rsv-seasonality/pull/501). The command above displays the rounded components and tuning scores. I checked the profile ranges and fixed-feature gains against the merged summaries. Documentation and Git whitespace checks passed in a disposable copy before and after extraction. I used existing empirical summaries, with no refitting, scoring or access to evaluation outcomes.

---

# Response shape

## How the linear slopes varied across locations

Across seven linear fits to the 2013–2016 training data, higher temperature at fixed specific humidity was consistently associated with lower daily reproduction potential. The direction of the humidity association was less stable. At fixed temperature, the slope was positive in the full panel and changed sign in just one of the four single-location omissions, when we excluded Okinawa.

Each slope in this post hoc comparison gives the change in log daily reproduction potential per unit increase in one weather variable, holding the other fixed. For the full panel and the four omissions, we divided the fitted coefficients by the corresponding training standard deviations, weighting retained locations equally. The two country rows give the published estimates in the same units. Counts sum complete surveillance weeks across locations. [Slope estimates and calculation](../reports/2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc)

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All four locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

Omitting either Japanese prefecture left 623 location-weeks. The humidity slope rose from +0.01972 to +0.02197 per g/kg without Hokkaido but fell to −0.00791 without Okinawa. The fitted coefficient itself changed sign before rescaling. Each omission removed the entire surveillance series and weather history of one location, so we cannot attribute the reversal to particular weather conditions.

For the full panel and the panel without Okinawa, we profiled the slopes jointly, refitting all local parameters and both dispersions at each slope pair. On the interpolated contours 3.00 log-likelihood units below each panel’s maximum, the humidity slope ranged from +0.01685 to +0.02271 per g/kg with all locations and from −0.01557 to −0.00028 without Okinawa. Neither region included the point where both slopes were zero. The linear fits thus gave more consistent evidence for a joint weather association than for the direction of the humidity association. Dependence between weeks makes both regions too narrow to quantify uncertainty reliably. [Joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) · [Profile ranges](../notes/results.md#m7-checks-behind-the-papers-claims)

## Linear and neural responses where the countries’ weather overlapped

[Figure 2A and B](../manuscript/figures/02-observed-weather-and-responses.svg) group training days into cells spanning 2 °C and 1 g/kg of specific humidity. Of 133 occupied cells, 87 contained at least one day from each country. Coverage varied even within Japan. Of 1,461 days per location, 911 in Okinawa and 1,448 in Hokkaido fell in these shared cells.

Panels C and D show the mean centred contribution of weather to log daily reproduction potential in each occupied cell, weighting location-days equally. We compared the frozen linear fit with the shared four-unit neural fit from the tuning grid. The neural model missed the [2017 prediction threshold](../manuscript/model-and-inference.md#neural-model-selection) and remained secondary. [Figure 4C](../manuscript/figures/04-temporal-secondary-comparisons.svg) reports scores for a separate refit.

Even in the shared cells, the two fitted surfaces often sloped in opposite directions. We evaluated the partial slope for each predictor at each day’s observed weather, holding the other predictor fixed. The neural temperature slope was positive on 3,907 of 5,134 location-days (76.1%) and the neural humidity slope was negative on 3,507 (68.3%). In each case the full-panel linear slope had the opposite sign. Both predictors can change together from day to day, so these percentages do not measure disagreement about day-to-day changes. [Supplement A](../manuscript/supplement.md#supplement-a-weather-coverage-and-shape) · [Slope counts](../scripts/pilot_shared_response_sign_figure.jl#L7-L17)

## Country differences in the fitted responses

Fitting separate linear slopes for each country improved training log likelihood over the shared pair by 43.79 log units in Japan and 13.70 in the US, with each fit using its own dispersion. The humidity slope was positive in Japan and negative in the US. Yet on the 2017 tuning weeks the shared fit scored higher in Hokkaido and both US regions. Only Okinawa favoured its country’s fit. [Training gains](https://github.com/will-s-hart/rsv-seasonality/pull/501) · [Country-specific fits and tuning scores](../reports/2026-12-19_will_country_linear_pooling.md#matched-temporal-scores)

In a separate exploratory comparison, we allowed the weight on a fixed joint temperature–humidity feature to vary by country. Hokkaido accounted for 47.22 of the 50.53 training log units gained. [Supplement E](../manuscript/supplement.md#supplement-e-exploratory-country-contrasts)

We also asked whether the fitted difference between countries varied across weather conditions. In an exploratory neural model the countries shared four hidden units and had separate output weights. In each cell we evaluated both responses at the same observed weather values and averaged the log ratio of Japanese to US weather multipliers, giving each country’s weather equal weight. We required the mean log ratio to be the same in two selected cells. It could still differ from zero. We held the pair fixed and refitted the hidden units, the remaining weights and the nuisance parameters. [Comparison and refitting](../scripts/pilot_neural_pair_selection_figure.jl#L94-L98)

Among 59 cells with at least ten location-days per country, the highest and lowest fitted mean log ratios differed by 1.562. Only Okinawa contributed Japanese days at the higher extreme and only Hokkaido at the lower. Constraining the difference to zero cost 38.55 training log-likelihood units. For a pair chosen by weather coverage and separation alone, each cell had at least ten days from every location. The fitted difference was already small (−0.04714, warmer minus cooler), and the constraint cost 0.45 units. Both losses exclude the penalty and use the same unconstrained fit as the reference. [Cell selection, counts and estimates](../scripts/pilot_neural_pair_selection_figure.jl#L7-L21) · [Training likelihoods](../notes/results.md#m6-interpretation)

The two comparisons differed in the size of the initial gap and in which locations supplied the weather observations. The larger loss applies to the selected extremes. It cannot establish a general difference between countries.
<!-- end of section -->

Run: 2026-12-26 07:14

## Publication record

Starting commit `57738c57ff7390086c0cc49f4cd57ab0b684b72a`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-response-shape` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-response-shape?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-26_2_torkel_codex.md`
- Edited `reports/2026-12-26_torkel_codex.md`
