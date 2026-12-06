# Japan annual reports and paediatric sentinel volume, 2013–2019

The pinned weekly workbooks establish a national increase of 22.71 reports per 1,000 paediatric sentinel-site weeks from 2013 to 2014. The increase from 2013 to 2019 was 262.22 per 1,000 site-weeks. The earlier bounds show what the annual controls alone could establish. [Exact replay](#exact-weekly-aggregation)

## Source and bounds

The original bounds use the seven committed national rows in the [surveillance audit](surveillance-audit-2013-2019.md#final-annual-tables-checked) at main commit `53010b95d91a6128aaf1736d75353023def9763d`. The source audit derived the rows from SHA-verified final NESID workbooks and reconciled the national and prefecture totals. The earlier Cloud run could access the annual controls. The 6 December replay used the pinned weekly sheets to obtain the exact totals below. [SHA-256 manifest](../scripts/surveillance_sources.sha256)

Let `C` be annual reports, `W` diagnosis weeks, `L` and `U` the observed minimum and maximum national paediatric site counts, and `D` the sum of the weekly site counts. The broad envelope is `W × L ≤ D ≤ W × U`. Both observed extrema were attained, so

```text
D_low  = (W − 1) × L + U
D_high = (W − 1) × U + L
```

These endpoints are attainable from the annual controls by putting all but one week at the same extreme. If `L = U`, the denominator is exactly `W × L`. With `W = 1`, the extrema must coincide. The calculation uses the audited number of diagnosis weeks, including all 53 in 2015.

The annual pooled ratio lies in `[1000 × C / D_high, 1000 × C / D_low]`. For each later-minus-earlier comparison, subtract the earlier upper bound from the later lower bound and the earlier lower bound from the later upper bound. This covers every compatible pair of denominators without an independence assumption. The bounds describe the information in the annual controls. The calculation classifies signs using exact fractions and rounds displayed lower endpoints down and upper endpoints up.

## Annual results

| Year | Weeks | Reports | Sentinel-site weeks | Reports per 1,000 site-weeks |
| --- | ---: | ---: | ---: | ---: |
| 2013 | 52 | 96,625 | 155,906–164,206 | [588.43, 619.77] |
| 2014 | 52 | 100,394 | 150,868–164,668 | [609.67, 665.45] |
| 2015 | 53 | 120,049 | 156,771–167,430 | [717.01, 765.77] |
| 2016 | 52 | 104,703 | 160,963–164,713 | [635.66, 650.48] |
| 2017 | 52 | 139,557 | 160,096–164,696 | [847.36, 871.71] |
| 2018 | 52 | 120,743 | 159,888–164,488 | [734.05, 755.18] |
| 2019 | 52 | 140,093 | 151,637–164,887 | [849.63, 923.88] |

| Years | Change in reports | Change per 1,000 site-weeks | Direction |
| --- | ---: | ---: | --- |
| 2013–2014 | +3,769 | [-10.09, 77.01] | ambiguous |
| 2014–2015 | +19,655 | [51.56, 156.09] | rise |
| 2015–2016 | -15,346 | [-130.10, -66.53] | fall |
| 2016–2017 | +34,854 | [196.88, 236.04] | rise |
| 2017–2018 | -18,814 | [-137.66, -92.18] | fall |
| 2018–2019 | +19,350 | [94.45, 189.82] | rise |
| 2013–2019 | +43,468 | [229.86, 335.44] | rise |

For 2013–2014, the ratio falls if site-weeks grew faster than the 3.9006% growth in reports. The audit extrema allow, for example, 155,906 site-weeks in 2013 and 164,668 in 2014, a 5.62% increase. The distinct extremes were observed each year, but the actual annual totals within the bounds are unknown in this replay. Using the broader `W × L` to `W × U` envelope gives the same directional conclusions.

This is a reporting-volume sensitivity for national notifications. Total site-weeks measure paediatric reporting capacity. They leave the stability of contributing sites, attendance, case-definition changes and ascertainment unresolved. Incidence, testing prevalence and population burden require other denominators or evidence.

## Reproduce

```sh
python3 -B scripts/summarize_japan_sentinel_volume.py
python3 -B -m unittest discover -s scripts -p test_summarize_japan_sentinel_volume.py
```

Fixtures exhaustively enumerate small integer site-count sequences and denominator pairs, including constant networks, a single week and a sign-ambiguous contrast. An independent replay transcribed the seven committed rows, enumerated attainable integer totals with a bit set, and used decimal arithmetic for the ratios and all four endpoint combinations of each difference. It reproduced all 14 displayed rows and confirmed the same directions under the broad envelope.

## Exact weekly aggregation

On 6 December 2026, the replay verified all 29 source pins before opening the workbooks. It summed the national paediatric line in all seven table 14-1 sheets across the exact diagnosis-week support and reconciled it to all 47 prefectures each week. The national weekly table 8-1 cases likewise sum from prefectures. The weekly records reproduced the seven documented annual counts, week counts and site extrema. The denominator increased by 93 site-weeks from 2013 to 2014, about 0.057%, while reports increased by 3.9006%. The observed annual site-week sums fall inside all seven earlier bounds. [Source workbooks and retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations)

| Year | Weeks | Reports | Sentinel-site weeks | Reports per 1,000 site-weeks |
| --- | ---: | ---: | ---: | ---: |
| 2013 | 52 | 96,625 | 163,415 | 591.29 |
| 2014 | 52 | 100,394 | 163,508 | 614.00 |
| 2015 | 53 | 120,049 | 166,769 | 719.85 |
| 2016 | 52 | 104,703 | 164,116 | 637.98 |
| 2017 | 52 | 139,557 | 164,211 | 849.86 |
| 2018 | 52 | 120,743 | 164,005 | 736.22 |
| 2019 | 52 | 140,093 | 164,138 | 853.51 |

| Years | Change in reports | Change per 1,000 site-weeks | Direction |
| --- | ---: | ---: | --- |
| 2013–2014 | +3,769 | +22.71 | rise |
| 2014–2015 | +19,655 | +105.85 | rise |
| 2015–2016 | -15,346 | -81.87 | fall |
| 2016–2017 | +34,854 | +211.88 | rise |
| 2017–2018 | -18,814 | -113.65 | fall |
| 2018–2019 | +19,350 | +117.29 | rise |
| 2013–2019 | +43,468 | +262.22 | rise |

```sh
python -B scripts/summarize_japan_sentinel_volume.py \
    --surveillance-directory data/raw/surveillance-audit
```

These exact rates use the documented site counts as exposure. Active reporting, consultation volumes, testing practices and the population served by each site still require separate evidence. Retain the observed counts and the reporting status used by the weekly observation model. [Reporting QA](weekly-reporting-qa-2013-2019.md)
