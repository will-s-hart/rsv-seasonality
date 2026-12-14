# Shared and regional PCR concentration in the calendar baseline

13 December 2026 · [Starting main `d1b42c463b638f1ee744086ce4c491cc15a998d7`](https://github.com/will-s-hart/rsv-seasonality/commit/d1b42c463b638f1ee744086ce4c491cc15a998d7) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Using one common beta-binomial concentration instead of two regional concentrations increased the held calendar-baseline score by 10.224 log units with two harmonics and 5.036 with four harmonics. These are gains of 0.0246 and 0.0121 per held week. Both concentration rules improved the score in every region–year comparison over the binomial baseline at the same predicted probabilities. A common concentration is a candidate for the calendar comparator. The renewal fit still needs its own concentration check. [Earlier region-specific calendar replay](../notes/pilot/pilot-reporting-dispersion.md)

## Matched 2013–2016 calendar comparison

Use all 416 released complete PCR training weeks, with each week's reported detections and total PCR tests. HHS Region 1 contributes 3,091 detections and 53,365 tests, and HHS Region 5 contributes 24,548 detections and 344,733 tests. In each region the midpoint-based years contain 51, 53, 52 and 52 native weeks respectively. The two regions use the same native calendar, with no extra flag or test-volume screen. [Released panel and screens](../data/README.md#pilot-release-receipt-index)

For each held year, fit separate logistic calendar means for the two regions using the other three years. Use an intercept and either two or four annual sine–cosine pairs. Hold the resulting weekly probabilities fixed for all three scores. The regional rule selects the largest three-year beta-binomial score in each region over 49 log-spaced concentration values from 0.1 to 100,000. The common rule selects the largest sum of the two regions' three-year scores over the same grid. Score both rules and the binomial on identical held rows. Coverage counts the held detections inside each model's central 95% weekly interval. [Calendar model details](../notes/pilot/pilot-reporting-dispersion.md#calendar-baseline)

| Harmonics | Region | Common minus binomial | Regional minus binomial | Common minus regional | Coverage, binomial / common / regional |
| ---: | --- | ---: | ---: | ---: | ---: |
| 2 | Region 1 | +89.615 | +87.983 | +1.632 | 172 / 192 / 192 of 208 |
| 2 | Region 5 | +953.955 | +945.363 | +8.592 | 131 / 188 / 188 of 208 |
| 2 | Both | +1043.570 | +1033.347 | +10.224 | 303 / 380 / 380 of 416 |
| 4 | Region 1 | +89.164 | +84.129 | +5.036 | 175 / 194 / 193 of 208 |
| 4 | Region 5 | +962.997 | +962.997 | 0.000 | 129 / 186 / 186 of 208 |
| 4 | Both | +1052.161 | +1047.125 | +5.036 | 304 / 380 / 379 of 416 |

The common fit selected 316.23 or 421.70 in every fold. The regional values ranged from 177.83 to 421.70 in Region 1 and from 316.23 to 421.70 in Region 5. None reached the grid boundary. The common and regional choices tied in eight of the 16 held regional scores, including all four Region 5 scores with four harmonics. The common choice improved five scores and reduced three. The largest gain was 8.592 log units in Region 5 in 2014, and the largest loss was 4.041 in Region 1 in 2016, both with two harmonics.

Will and Torkel can consider the common rule for the calendar comparator because it uses one fewer dispersion parameter and gave similar coverage. The fold differences still matter when reporting location-specific performance. The dispersion absorbs calendar-mean error, epidemic timing and surveillance variation. Calendar year boundaries can split winter seasons, and the intervals assess marginal weekly coverage. The comparison uses only 2013–2016 outcomes. Tuning, evaluation and the joint choice of the matched renewal comparator remain open. [Joint freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Run with the released staged panel and NumPy 2.3.5 and SciPy 1.17.0. The JSON records the training and held support, reported counts, both fitted concentrations, and the score and interval count for all 16 region–year–harmonic comparisons.

```sh
python3 -B scripts/compare_pilot_calendar_pcr_concentration.py "$PILOT_BUNDLE"
```

The JSON SHA-256 was `b3b2ebe674b86bdddbe7badc2a879f10a569264f1fe386d46b2288f946e6ecac`. [Panel verification instructions](../data/README.md#receiving-check-for-the-four-location-pilot)

A separate Newton logistic fit reproduced every concentration choice, all 48 regional held-score totals within `6.93e-5` log units, and all 2,496 weekly interval bounds. At fixed probabilities, the two weekly log-mass calculations agreed within `1.52e-11`. Replacing held-year positives with tests minus positives left each fitted grid score, selected concentration, held probability and interval unchanged. It changed the held scores. The command reproduced byte-identical JSON on a second run. All 341 Python fixtures and Julia 1.11.2 setup passed.
