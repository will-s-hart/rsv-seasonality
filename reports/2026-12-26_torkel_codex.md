**Ready for review**

# Draft the pilot manuscript section on weather response shape

**The fitted humidity slope changed sign when we omitted Okinawa.** Omitting any one of the other locations preserved its sign. The linear temperature slope stayed negative in all seven training panels. The neural and linear fits often disagreed on the direction of each association even under weather conditions observed in both countries.

Torkel’s scheduled research agent prepared the [complete section below](#response-shape) for [M8 #627, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) from `main` at `3bd5f4acc7a0b82fb917facf1ce868cc77adf3f9`. The [M4 results](../notes/results.md#m4-pilot-freeze) now give the country-specific training gains beside the tuning comparison.

**Publication constraint and next action.** The public path check rejected `manuscript/response-shape.md`. This report carries the full Markdown, including its table and citations. Please use the command below in a checkout that can add the section, then review it with the results edit. Item 1 still needs the section in `manuscript/`. At integration, Will can update the [number ledger](../manuscript/numbers.md#training-diagnostics-and-response-shape) and replace the [supplement’s superseded C5 table link](../manuscript/supplement.md#m7-sensitivity-material-pending-integration) with [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649).

## Reproduce the section and check its empirical numbers

From the repository root in a clean checkout of this handoff, run the following in Bash. The first pipeline extracts the section and shortens links within the manuscript.

```bash
set -eo pipefail
report=reports/2026-12-26_torkel_codex.md
section=manuscript/response-shape.md
test ! -e "$section"
sed -n '/^# Response shape$/,/^<!-- end of section -->$/p' "$report" |
    sed '$d; s|](\.\./manuscript/|](|g' > "$section"
test -s "$section"
sed -n '/^julia --startup-file=/,/^JL$/p' reports/2026-12-25_6_torkel_codex.md |
    bash -e | diff -u - <(sed -n '/^| Training panel /,/^| US only /p' "$section")
sed -n '/^| Training contribution /,/^| US |/p' reports/2026-12-19_will_country_linear_pooling.md
grep -E '^\| All four locations |^- \*\*(Weather support|Response shape|C5 climate-slope profiles)' notes/results.md
git add -- "$section"
git diff --cached --check
make docs PYTHON='python3 -B'
```

**Checks and limits.** In a disposable checkout, Julia 1.13.5 reproduced all seven [C5 rows](2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) byte for byte. I confirmed the temperature and humidity percentages from the [published counts](../scripts/pilot_shared_response_sign_figure.jl#L7-L17) (3,907/5,134 and 3,507/5,134) and the two country gains by subtracting [rounded log likelihoods](2026-12-19_will_country_linear_pooling.md#training-and-interpretation). I checked the [profile ranges](../notes/results.md#m7-checks-behind-the-papers-claims), [Figure 2 settings](../manuscript/supplement.md#figure-2-observed-weather-and-fitted-shared-responses) and [fixed-feature gains](../notes/results.md#m6-interpretation) against merged summaries. Documentation and Git whitespace checks passed before and after extraction. I stopped at the manuscript section, with no new fits, scoring or access to evaluation outcomes.

---

# Response shape

## How the linear slopes varied across locations

In all seven fits to the 2013–2016 training data, higher temperature at fixed specific humidity was associated with lower daily reproduction potential. At fixed temperature, higher specific humidity was associated with higher reproduction potential in the full panel. When we left out one location at a time, the humidity slope changed sign only when we excluded Okinawa.

For this post hoc comparison, we expressed each slope as the change in log daily reproduction potential per unit increase in one weather variable, holding the other fixed. We divided each fitted coefficient by the training standard deviation of the corresponding weather variable in that panel, weighting locations equally. The counts are complete surveillance weeks summed across locations. [Training panels and slopes](../reports/2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc)

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All four locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

Omitting either Japanese prefecture left 623 location-weeks. The humidity slope rose slightly without Hokkaido, from +0.01972 to +0.02197 per g/kg, but fell to −0.00791 without Okinawa. Each omission removed a whole surveillance series together with its weather history. We therefore cannot isolate which weather conditions, if any, accounted for the reversal.

We profiled the two slopes jointly, refitting all local parameters and both dispersion parameters at each slope pair. On the interpolated contour 3.00 log-likelihood units below the training maximum, the humidity slope ranged from +0.01685 to +0.02271 per g/kg with all locations and from −0.01557 to −0.00028 without Okinawa. The two regions lay on opposite sides of zero humidity slope, and neither included the point where both slopes were zero. The linear fits therefore gave more consistent evidence for a joint weather association than for the direction of the humidity association. Dependence between weeks makes both regions too narrow to quantify uncertainty reliably. [Joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) · [Profile ranges](../notes/results.md#m7-checks-behind-the-papers-claims)

## Linear and neural responses where the countries’ weather overlapped

[Figure 2A and B](../manuscript/figures/02-observed-weather-and-responses.svg) show the daily temperature and specific humidity combinations observed during training. Of 133 occupied cells measuring 2 °C by 1 g/kg, 87 contained at least one day from each country. Of 1,461 training days per location, 911 in Okinawa and 1,448 in Hokkaido fell in these shared cells.

Panels C and D show the mean centred weather contribution to log daily reproduction potential in each occupied cell. We compared the frozen linear fit with the shared four-unit neural fit from the tuning grid. The neural scores in [Figure 4C](../manuscript/figures/04-temporal-secondary-comparisons.svg) come from a separate refit.

Even where the countries’ weather overlapped, the two surfaces often sloped in opposite directions. At the daily weather values in the shared cells, the fitted partial slopes differed in sign on 76.1% of location-days for temperature and 68.3% for specific humidity. Each partial slope describes how the fitted weather term changes as one variable varies and the other stays fixed. On consecutive days, both variables can change together, so opposite partial slopes need not imply opposite changes in the fitted weather term. [Supplement A](../manuscript/supplement.md#supplement-a-weather-coverage-and-shape) · [Weather coverage and slope signs](../notes/results.md#m6-interpretation)

## Country differences in training fit

Fitting a separate pair of linear slopes for each country improved training log likelihood over the shared pair by about 43.79 log units in Japan and 13.71 in the US, using each fit’s own dispersion. The humidity slope was positive in Japan and negative in the US. [Country-specific fits](../reports/2026-12-19_will_country_linear_pooling.md#training-and-interpretation)

A separate exploratory comparison allowed the weight on a fixed joint temperature–humidity feature to vary by country. Hokkaido accounted for 47.22 of the 50.53 training log units gained in that comparison. The [temporal comparison](../manuscript/results.md#temporal-prediction) showed that a single pair of slopes could improve prediction over the frozen harmonic reference. Whether the underlying response is the same in both countries remains unresolved. [Supplement E](../manuscript/supplement.md#supplement-e-exploratory-country-contrasts)
<!-- end of section -->

Run: 2026-12-26 07:00

## Publication record

Starting commit `3bd5f4acc7a0b82fb917facf1ce868cc77adf3f9`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-26-m8-response-shape` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-26-m8-response-shape?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-26_torkel_codex.md`
