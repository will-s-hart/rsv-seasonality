# Checks behind the paper's claims (M7)

Specifications for the [M7](../analysis-plan.md#m7-checks-behind-the-papers-claims) checks, set by the 24 December 2026 steering meeting. Each one stops at the PRs listed here, whatever it shows. Adding an arm, a variant or a check needs a steering vote.

## Why these checks

M5's registered result is that linear weather outscored location-specific harmonics on 2018–2019. The committee read the committed fits and found reasons to test how much that says about climate.

- **The harmonic reference sits on a bound.** The fits keep each location's reproduction number, before seasonal forcing, at 1.05 or more. In the pinned temporal harmonic fit, HHS Regions 1 and 5 are both on that floor, and the training likelihood still rises as the number falls (derivative in log R of −51 in Region 1 and −306 in Region 5, calculated at the meeting; C1 will record it). The gradient test can't see this, because the transform that enforces the bound flattens there. No pinned linear, seasonal-profile or neural fit is on it. [Pinned fits](../../data/pilots/m5-blind/README.md)
- **Three geographic harmonic fits missed a better solution.** The temporal harmonic parameters are also available in each geographic fold. By the per-location likelihoods in [#622](https://github.com/will-s-hart/rsv-seasonality/pull/622), they beat the pinned fit by 17.1 training log units without Hokkaido, 14.5 without Okinawa and 26.2 without Region 1.
- **The harmonics fit training better and predict worse.** They lead linear weather by 278.9 log units on 2013–2016, with 16 seasonal weights against two shared slopes.
- **The estimated humidity slope changes sign without Okinawa.** The shared slopes are −0.0128 per °C and +0.0197 per g/kg. Without Okinawa they are −0.0039 and −0.0079.

The [frozen fits, scores and registered class](../decisions.md#pilot-freeze) stand: the freeze fixed the recipe.

## Rules for every check

- Fit on complete 2013–2016 weeks with the frozen screen and observation laws, and score 2017 on the same 52 weeks per location. Only C3 and C4 use 2018–2019, within [D14](../decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026).
- These are post hoc sensitivity fits. They replace no pin and stay out of `configs/frozen/`, `data/pilots/m5-blind/` and `data/pilots/m5-secondaries/`. Show them in separate tables labelled "sensitivity".
- Select fits on training likelihood only.
- "Common dispersion" means scoring at the pinned temporal harmonic fit's dispersion, then at the pinned temporal linear fit's.
- The PR says, before its results, what would weaken the claim (given for each check below), then reports the result against that.

## C1. Harmonic reference

**First PR, code only.** Make the reproduction-number floor a configuration option, with the default unchanged. For every bounded parameter, dispersions included, the run record gives its position in its range and flags it when it is within 0.1% of the range from either end. For a flagged parameter it also gives the derivative of the log likelihood in the fitted parameter before the bounding transform (log R, opening fraction, log prehistory rate, log reporting scale or log dispersion), computed at the decoded point. If the derivative is larger than `1e-4` in size, outward means an active bound, and inward means a saturated transform, which counts as not converged. At or below `1e-4` the parameter is stationary.

**Second PR, the fits.** Refit the harmonics in the temporal fold and the four geographic folds:

1. at the frozen floor, from warm starts only: every location-by-location combination of the distinct solutions in the pinned fits. Two solutions for a location are distinct if their training likelihoods at the pinned temporal harmonic dispersions differ by more than 1 log unit; keep the better of any that aren't. Start dispersions at those pinned values;
2. with the floor at 0.5: the 24 configured starts (seed 20261209), the same warm starts and the endpoint of step 1, so training likelihood must be no more than 0.01 log units below step 1's.

Refit linear weather once as a control: temporal fold, floor at 0.5, eight configured starts and the pinned solution.

Report training likelihood, reproduction number, opening susceptible fraction and flags for each location, and 2017 scores at own and common dispersion. Include the blind and calibrated 2017 scores of each held-out target. A floor of 0.5 is a numerical limit, not an epidemiological claim. If a fit reaches it, report that and don't lower it again.

**Weakens the claim if,** in the temporal fold, either step takes linear weather's 2017 lead at own dispersion below 6.14 log units in Hokkaido or either US region, or reverses it at a common dispersion in either US region. Hokkaido's common-dispersion lead is left out because it already reverses with the pinned fits, and Okinawa's own-dispersion lead because it is already below 6.14.

**Rainfall follow-up, only if triggered.** All four [D13](../decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026) arms are on the floor in both US regions: all eight values of the reproduction number are 1.05 in the saved parameters of [#622](https://github.com/will-s-hart/rsv-seasonality/pull/622)'s run, read at the 24 December meeting. If step 2 moves the temporal harmonic fit's 2017 score at own dispersion by more than 6.14 log units in either US region, rerun D13's four arms once with the floor at 0.5, in one PR. Otherwise the text discloses the bound.

## C2. Calendar baselines

One PR. Four baselines with no weather, scored on 2017 at own and common dispersion:

- **(a) Calendar regression, no renewal model.** For each location: an intercept with annual and semiannual sine–cosine pairs, where the phase is (day of year of the week midpoint − 0.5) / days in that year. No trend, year effects or weather. Japan uses NB2 with a log link, the log sentinel-site offset and one shape for both prefectures. The US uses beta-binomial positives given reported tests, with a logit link and one concentration for both regions. Fit each country by maximum likelihood with dispersion bounds of 0.05 and 1e6, eight starts and a gradient of at most `1e-4`. Start 1 has zero harmonics and the empirical log rate or logit; the others add 0.2 × standard normal draws (seed 20261209) to every coefficient.
- **(b) Renewal with one set of harmonic weights shared by all four locations.** Okinawa's season differs from the others', so a loss here is expected and is not strong evidence for weather.
- **(c) Renewal with constant transmission.**
- **(d) Renewal with location-specific annual harmonics only.** This tests whether linear weather leads only because two harmonic pairs per location overfit.

Arms (b)–(d) use the 0.5 floor and the flags from C1's first PR, 24 configured starts (seed 20261209), the frozen harmonics' phase origin and the P8 gradient limit. Arms (b) and (d) also start from (c)'s endpoint, so neither can have a lower training likelihood than (c). Arm (a) can start before that PR merges.

**Weakens the claim** at each location where linear weather fails to beat a baseline by more than 6.14 log units at own dispersion, or a baseline scores at least as well at either common dispersion.

## C3. How much the held-out difference depends on particular weeks

One PR, one table, from the saved M5 weekly scores. These are the `weekly-scores.csv` files of the M5 score run, which aren't committed. If you don't have them, regenerate them with the [M5 report's commands](../../reports/2026-12-22_will_m5_held_out_evaluation.md#reproduce-the-scores), unchanged, and check the location totals against that report before going on. For D (linear minus harmonics) at each location, for the primary pair and both common-dispersion pairs, give:

- the total, both annual totals and the number of weeks;
- the 2.5th to 97.5th percentiles of the total over 10,000 resamples (seed 20261209), each drawing eight blocks with replacement from the eight non-overlapping blocks of 13 consecutive scored weeks, counted from the first (the last US block has 12);
- the lowest and highest total when one of four 26-week blocks is left out (the last US block has 25).

Call the first a "block-resampling range", never a confidence interval, and don't use "significant". The table carries this note: "Two seasons per location. These ranges describe sensitivity to weeks within 2018–2019, hold the fitted parameters fixed, and do not measure variation between seasons."

**Weakens the claim** at each location where either range includes zero, reported separately for the primary pair and each common-dispersion pair.

## C4. Forecast calibration

One PR. For the two pinned temporal forecasts on 2018–2019, by model and location: coverage and mean width of the central 50% and 90% intervals, and a PIT histogram suited to counts.

**Weakens the claim** at each location where linear weather's 90% interval coverage is no closer to 90% than the harmonics'.

## C5. Climate slopes

**Table (Torkel's side, one PR, committed files only).** The two linear slopes per °C and per g/kg for the full panel, each of the four omissions and each country. The country-only values are in the [pooling report](../../reports/2026-12-19_will_country_linear_pooling.md).

**Profile region (Will's side, one PR).** The joint profile likelihood of the two raw slopes, for the full panel and without Okinawa. Use a 15 × 15 grid along the axes of the profile's curvature, out to four curvature standard errors, extended once if the outer contour reaches the edge. At each point refit every local parameter and both dispersions, starting from the best neighbour and from the optimum. Draw drops of 1.15 and 3.00 log units, and mark zero humidity slope, (0, 0) and the other panel's estimate. Say that dependence between weeks makes the region too narrow.

The panels' estimated humidity slopes already differ in sign, which **weakens** any statement about humidity. The region shows how firmly. A 3.00-unit region that includes (0, 0) weakens any statement about a weather response.

## C6. Do one country's slopes help predict the other?

One PR, exploratory. The frozen cross-country folds stay unavailable ([D11](../decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)), and the paper says that held-out transfer between countries wasn't tested. This check asks something narrower: whether one country's slopes help predict the other once everything local is fitted.

For each target country, fix the two slopes from the other country's saved country-only linear fit, converted to raw units at full precision. Those fits aren't committed. The [pooling report](../../reports/2026-12-19_will_country_linear_pooling.md#reproduction) gives their slopes and links to the commands that made them. If you don't have the files, rerun those commands and check the slopes against the report. Refit the target's intercepts, opening states, reporting scales and dispersion on its 2013–2016 weeks, with the 0.5 floor, eight configured starts and the target's own saved solution. Then score 2017 at own and common dispersion. Compare with:

- zero slopes, the main contrast (from C2(c));
- the target's own slopes, for the cost of borrowing, in training likelihood too;
- the harmonics from C1's step 2, for context only.

That takes two new fits, after C1 and C2. Report each direction separately. Borrowed slopes that beat zero slopes would show that the other country's slopes carry predictive information. They wouldn't show a common mechanism or blind transfer. The year 2017 has been used many times already.

**Weakens the claim,** for any statement that the two countries share a response, in each direction where, at either target location, borrowed slopes fail to beat zero slopes by more than 6.14 log units at own dispersion or fail to lead at either common dispersion. If neither happens, the paper may say only that borrowed slopes helped prediction in 2017.

## C7. Reading

One paragraph in the M7 section of [results](../results.md), written once C1–C6 are on `main`. For each check it says what was observed against the "weakens" line above, including every check that weakened the claim.
