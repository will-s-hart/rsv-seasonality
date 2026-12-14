# Annual reporting directions in Japan and the US, 2013–2019

The national reporting measures rose together in 2018–2019 and moved in opposite directions in 2013–2014 and 2017–2018 under both US weighting methods. The other three pairs agree under US count pooling and disagree under equal weights. The exact 2013–2014 Japan direction comes from the pinned weekly site totals. [Japan workbook replay](japan-annual-sentinel-volume-2013-2019.md#exact-weekly-aggregation)

| Years | Japan sign | US equal (pp) | US pooled (pp) | Equal agreement | Pooled agreement |
| --- | --- | ---: | ---: | --- | --- |
| 2013–2014 | rise | -0.797 | -3.066 | Disagreement | Disagreement |
| 2014–2015 | rise | -0.022 | +0.731 | Disagreement | Agreement |
| 2015–2016 | fall | +0.065 | -0.425 | Disagreement | Agreement |
| 2016–2017 | rise | -0.315 | +0.569 | Disagreement | Agreement |
| 2017–2018 | fall | +0.039 | +0.229 | Disagreement | Disagreement |
| 2018–2019 | rise | +0.510 | +0.044 | Agreement | Agreement |

Each comparison subtracts the earlier annual value from the later one on its source's scale. US changes are shown in percentage points and classified before rounding. Agreement requires two identical nonzero directions. Across the six comparisons, the measures agree once under equal US weights and four times under US count pooling.

## Source support and bounds

Japan's measure divides annual reported cases by the sum of paediatric sentinel-site counts across the full diagnosis-week year, including all 53 weeks in 2015. These are Monday–Sunday diagnosis weeks. The committed national controls provide annual cases, week counts, and attained weekly site-count extrema. The earlier source audit verified the original NESID workbooks. A later comparison replayed the committed national controls at `53010b95d91a6128aaf1736d75353023def9763d`. [Japan surveillance audit](surveillance-audit-2013-2019.md#final-annual-tables-checked), [annual denominator bounds](japan-annual-sentinel-volume-2013-2019.md).

For each year, fixing one week at each observed extreme leaves the other weeks free within those bounds. Every integer total between the resulting extremes is compatible with the committed controls. The rate interval uses the maximum site-week total for its lower endpoint and the minimum total for its upper endpoint. Differences use opposite endpoints for earlier and later rates. Per 1,000 site-weeks, the outward-rounded 2013–2014 difference spans −10.09 to +77.01 reports. That interval crosses zero. An exact tie requires the two integer totals to be in the ratio of the two annual case counts, which is infeasible within the bounds.

The US assigns each whole Sunday–Saturday reporting week to the calendar year of its Saturday. Both US estimates use the same 520 tested region–Saturday cells per year, the first 52 Saturday ordinals in all ten HHS regions on the all-years common support. The additional Saturday in 2016 falls outside this support. Equal weighting averages the cell positivity ratios. Count pooling divides the total reported detections by the total reported tests. Both retain tested cells with zero detections and CDC flags. Matching applies only within the US series, and the country-year labels retain their distinct date conventions. [NREVSS weighting and support](nrevss-annual-weighting-2013-2019.md#support-and-contrasts).

The earlier annual controls admit either direction for Japan in 2013–2014. Using the lower bound for 2013, 164,668 site-weeks in 2014 gives a fall and 150,868 gives a rise. The pinned table 14-1 workbooks instead give 163,415 and 163,508 site-weeks in 2013 and 2014, respectively. With the verified counts, Japan rose by 22.71 reports per 1,000 site-weeks. [Exact Japan denominators](japan-annual-sentinel-volume-2013-2019.md#exact-weekly-aggregation)

## Interpretation and provenance

Japan's site-weeks measure reporting capacity. Attendance, testing eligibility and uptake, and the number of sites actually contributing RSV reports are unresolved. US positivity is conditional on reported PCR tests. Lab participation, catchments, and who was tested can change even when aggregate cells are complete. The streams have different denominators and unknown age and ascertainment composition. A shared sign means the measured reports moved in the same direction on their respective scales. The equivalence of those signs as indicators of underlying population burden is unidentifiable from these aggregates. [Surveillance audit](surveillance-audit-2013-2019.md).

The annual contrasts are descriptive source checks. Will can use the weekly source-specific inputs to compare reporting sensitivities when continuous resident-weighted climate inputs are available. [Analysis input manifest status](../archive/analysis-plan-2026-12-14.md#audited-analysis-input-manifest)

## Reproduce the comparison

Run from the repository root with Python 3.9 or later. The exact mode verifies the source pins before aggregating the weekly Japan totals. It uses the exact matched annual rates from the US weighting command. The preserved NREVSS export matched SHA-256 `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc`. Run the command with only the CSV path to reproduce the earlier bounds comparison.

```sh
python -B scripts/compare_annual_reporting_directions.py data/raw/surveillance-audit/nrevss.csv \
    --surveillance-directory data/raw/surveillance-audit
```
