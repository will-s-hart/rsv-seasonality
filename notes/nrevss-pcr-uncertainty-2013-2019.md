# Uncertainty in annual NREVSS PCR positivity, 2013–2019

Volume weighting describes positivity among reported tests. In every year on baseline support, short-block positivity varied more than expected under an independent, common-probability binomial benchmark. The annual binomial standard error based on test counts alone was 0.028–0.059 percentage points (pp). The annual sensitivity scale based on calendar-week scores through seven weekly lags was 1.396–2.291 pp. The two calculations describe different sources of variation. The public counts cannot calibrate uncertainty for a stable contributor network or apportion excess variation among reporting, true changes in the tested mix, and dependence.

## Source, support and weights

Use the 544,023-byte historical CDC public-use export `52kb-ccu2` with SHA-256 `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc`. Both the preserved copy and a fresh download from the official endpoint matched the pin on 1 December 2026. The CLI verifies the original bytes before using the audited parser. Annual totals pool the ten HHS reporting regions. Assign each reporting interval to the calendar year of its Saturday. CDC documents voluntary submissions, changes in testing practices and participation, and repeated specimens from a patient. The export gives region, assay, week, detections, tests and a flag. Contributor IDs, contributor counts and specimen-level linkage are unavailable. [CDC dataset and field metadata](https://data.cdc.gov/api/views/52kb-ccu2), [source audit and download command](surveillance-audit-2013-2019.md#us-historical-nrevss).

Use four definitions of aggregate row eligibility. The baseline keeps all positive test denominators, including rows with zero detections or a source flag. Matched calendar support keeps the region and Saturday ordinal combinations eligible in every year. The screen keeps rows with at least 100 tests and no CDC flag within each year. The matched screen keeps combinations passing that screen in every year. Holding a region and ordinal fixed does not guarantee the same laboratories or tested populations contributed. CDC flags can depend on detections as well as test counts.

For each support, compare pooled positivity `ΣY / ΣN` with a weighted mean of the ten regional annual ratios. The fixed weight for each region is its mean annual share of all baseline tests across the seven years, with each year contributing equally. The same weights apply to every year and support. This changes the contribution of regions while preserving test-volume weighting within regions. Earlier work quantified weighting effects on annual means and adjacent-year changes. The present study measures sensitivity of the uncertainty descriptions. [Annual weighting](nrevss-annual-weighting-2013-2019.md), [adjacent-year change](nrevss-annual-positivity-change-2013-2019.md).

## Two checks on variation

**Within-block allocation.** Divide each calendar year into successive nonoverlapping blocks of two or four Saturday ordinals, preserving the calendar positions of any excluded rows. Use each region separately. Within a block of retained rows, let `n_i` and `y_i` denote tests and detections for row `i`, `N = Σn_i`, `Y = Σy_i` and `p = Y/N`. Under independent Bernoulli tests with one common probability per region-block, the allocation is multivariate hypergeometric after conditioning on `Y` and all `n_i`, provided the retained row set is fixed independently of how detections are allocated given the test counts. Under those conditions, for a block of `k` rows the statistic `Σ_i (y_i − n_i p)² / [n_i p(1−p) N/(N−1)]` has exact conditional expectation `k−1`. Blocks with fewer than two retained rows or with all tests negative or positive have no allocation information. Sum the statistics and divide by the sum of `k−1`.

On the audited complete PCR grid, baseline and matched calendar eligibility is determined by calendar keys and test counts. On the screened and matched-screened supports, excluding CDC-flagged rows can depend on the detection allocation. The ratios on those supports are descriptive comparisons with the independent, common-probability reference. The exact conditional expectation does not apply after flag-based selection.

A ratio above one indicates greater variation relative to the reference. Mean changes even over two weeks, correlated specimens, or changes in reporting or test eligibility can all contribute. The ratio is a scale diagnostic with no assumed independence across blocks for significance testing. Under a separate common variance multiplier `φ` with independent errors, the binomial SE would scale as `√φ`. The local allocation ratio does not estimate that annual multiplier.

**Annual scale.** For the pooled ratio, compare the independent-test binomial standard error `√[p(1−p)/N]` with a Bartlett heteroskedasticity-and-autocorrelation-consistent (HAC) sensitivity scale. Aggregate each week's regional scores `(y_i − pn_i)/N` before computing the scale, so co-movement among regions within a week contributes. For the fixed region mix, center each region at its annual ratio `p_r` and multiply `(y_i − p_r n_i)/N_r` by its fixed weight `a_r`. The corresponding binomial variance is `Σ_r a_r² p_r(1−p_r)/N_r`. Treat the estimated reference weights as fixed in both calculations. For weekly scores `g_t`, the squared HAC sensitivity scale is `Σ_t g_t² + 2 Σ_{h=1}^L [1−h/(L+1)] Σ_t g_t g_{t+h}`, with largest lags `L = 0, 3, 7`. Gaps contribute zero scores and the series never wraps at the year boundary. Report the square roots in pp, with no finite-sample correction.

The HAC sensitivity scales reflect observed fluctuations of weekly numerator and denominator contributions, including systematic within-year changes and any stochastic variation. Even the lag-zero version lets regions co-move on a given week. The increase with lag shows what happens when observed neighboring-week co-movement contributes. Calibrating confidence intervals would require a justified repeat-reporting process, including assumptions on the weekly mean and dependence. One sequence of roughly 52 weeks per year is insufficient to validate those assumptions.

## Annual results

Baseline support. The allocation columns show observed-to-reference ratios. The binomial standard error and weekly HAC sensitivity scales are in pp.

| Year | Reported tests | Pooled positivity (%) | Two-week allocation | Four-week allocation | Binomial SE | HAC scale, lag 0 | HAC scale, lag 3 | HAC scale, lag 7 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2013 | 254,265 | 9.740 | 1.82 | 2.62 | 0.059 | 0.918 | 1.739 | 2.240 |
| 2014 | 283,341 | 6.675 | 1.59 | 2.32 | 0.047 | 0.717 | 1.355 | 1.790 |
| 2015 | 408,133 | 7.406 | 2.38 | 4.13 | 0.041 | 0.915 | 1.750 | 2.291 |
| 2016 | 610,551 | 7.312 | 2.28 | 4.50 | 0.033 | 0.749 | 1.364 | 1.712 |
| 2017 | 714,345 | 7.550 | 2.34 | 4.12 | 0.031 | 0.781 | 1.438 | 1.805 |
| 2018 | 821,236 | 7.779 | 2.72 | 5.54 | 0.030 | 0.605 | 1.113 | 1.396 |
| 2019 | 907,190 | 7.823 | 4.01 | 7.96 | 0.028 | 0.773 | 1.410 | 1.744 |

Lag-zero annual HAC sensitivity scales were 15.3–27.4 times the binomial standard errors, and lag-seven scales were 38.1–61.8 times as large. Across the baseline years, fixing the region mix changed pooled positivity by −0.178 to +0.135 pp and the lag-seven scale by −0.055 to +0.070 pp. Matching calendar support affected 2016 alone, moving its pooled estimate by −0.331 pp and its lag-seven scale by −0.038 pp.

Allocation ratios in the screened-support table are descriptive comparisons with the independent, common-probability reference because the screen can depend on detections.

| Screen | Retained rows per year | Baseline tests retained (%) | Two-week allocation | Four-week allocation | Pooled change vs. baseline (pp) | Lag-seven scale change vs. baseline (pp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Within each year | 466–527 | 96.69–100.00 | 1.57–3.50 | 2.33–7.54 | −0.110 to +0.121 | −0.065 to +0.026 |
| Matched across years | 454 | 90.22–93.94 | 1.63–3.68 | 2.51–8.03 | −0.331 to +0.188 | −0.085 to +0.001 |

The short-block excess persists across these choices. Matching eligibility or fixing the region mix did little to close the difference between the annual binomial benchmark and the weekly-score sensitivity scales. The binomial value remains a reference for hypothetical independent test-count noise at a specified mean. Using it alone would substantially understate observed variability of the reporting stream as measured by these checks.

## What the archive can identify

The same aggregate export is compatible with the same contributor reporting all counts in every week or a new contributor with those counts every week. These assignments imply completely different retention and preserve every diagnostic above. A stochastic example also shows why the sampling and mix components are unidentified. Given a weekly latent probability `P`, a continuing contributor could supply `N` independent tests with success probability `P`. Alternatively, assign each test independently with probability `P` to an always-positive component and otherwise to an always-negative component. The aggregate counts have the same binomial law conditional on `P`. Given the assignments in the second construction, the outcomes are deterministic and all conditional count variation comes from assignment. Either construction can use the same serial dependence in `P`, giving the same joint law for the weekly counts. These extreme constructions demonstrate the information loss from aggregation. They make no claim about real laboratories.

For a specified target testing stream, if an unknown part makes up fraction `q` of tests and the observed part has positivity `p`, target positivity can be anywhere from `(1−q)p` to `(1−q)p + q`. The archive cannot determine `q`. At `q = 1%`, the 2013 baseline would be compatible with a shift from −0.097 to +0.903 pp even with its observed counts fixed. This sensitivity concerns selection, separate from variance in repeated test outcomes. To narrow these uncertainties, Will would need linked contributor counts or stable-panel aggregates, eligibility summaries and evidence on repeat testing or dependence across reporting periods. The public release supports neither variance attribution nor a unique calibrated annual interval.

## Reproduce

From the repository root with Python 3.11 or later, set `NREVSS_CSV` to the preserved original export. The CLI emits 28 national surveillance summaries, one per calendar-year and support combination, using only the Python standard library. It uses deterministic calculations and requires no seed. The CSV fields containing `hac_lag` report sensitivity scales in pp.

```sh
python3 -B scripts/summarize_nrevss_pcr_uncertainty.py "$NREVSS_CSV"
python3 -B -m unittest discover -s scripts -p 'test_summarize_nrevss_pcr_uncertainty.py'
```

An independent replay read the pinned bytes directly, selected matched support and computed the allocation scores with SQLite, and used overlapping moving sums to verify the Bartlett calculation. All 616 output fields matched at the CLI's displayed precision. The 14 baseline and calendar-matched rates also matched the existing annual weighting CLI exactly. The fixtures cover a hand-calculated allocation score, fixed weights, same-week covariance, calendar gaps, screening, and rejection of an unpinned input before any output.
