# Earlier-origin calibration eligibility across the four pilot folds

Empirical. This extends the 2016 same-country comparison to Hokkaido and HHS Region 5. It combines those two new results with the earlier Okinawa and Region 1 results to assess how often both calibration multipliers meet the proposed rule. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [First 2016 comparison](2026-12-18_will_earlier_geographic_calibration.md) · [2017 comparison](2026-12-17_will_same_country_calibration_tuning.md)

Each 2016 fold fits harmonics and linear weather on 465 common retained weeks through 2015, with 155 weeks per retained location. The target contributes a separate 155 complete weeks through 2015 to estimate each model's reporting multiplier. Hokkaido keeps 51 complete target weeks for scoring and HHS Region 5 keeps 52. The supported scale interval is `[-4, 4]` in log units. Japan requires an interior NB2 likelihood root, and US PCR uses the bounded beta-binomial likelihood search. For each new fold, the committed recipe specifies 24 harmonic starts and eight linear starts, all at seed `20261209`. The weather reference uses its three retained locations and 2013–2015 dates. [Provisional fold settings](../configs/frozen/README.md) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Eligibility and model comparisons

Hokkaido and HHS Region 5 both qualify for the calibrated comparison in 2016. This gives three eligible calibrated pairs on the earlier split, compared with four in 2017. Okinawa is the sole difference. Its early linear NB2 score is still increasing at the upper calibration bound. Linear weather leads in both new targets with and without calibration. The only ranking reversal among the three eligible 2016 pairs is HHS Region 1.

| Same-country target | 2016 blind gain | 2016 calibrated gain | 2017 blind gain | 2017 calibrated gain |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +866.41 | +1,033.18 | +274.40 | +334.59 |
| Okinawa | −725.17 | Unavailable | −109.59 | +141.26 |
| HHS Region 1 | −24.79 | +15.88 | −18.72 | +15.26 |
| HHS Region 5 | +405.93 | +114.70 | +88.15 | +58.28 |

Each gain is linear minus harmonics in summed weekly log predictive mass on common complete target weeks. The year comparison changes the available training and calibration windows as well as the scoring year.

| 2016 target | Fit | Multiplier | Blind score | Calibrated score | Retained training log likelihood | Selected maximum gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Harmonics | 1.07931 | −1,292.97 | −1,308.21 | −1,402.45 | `5.68e-5` |
| Hokkaido | Linear | 0.26963 | −426.56 | −275.03 | −1,603.90 | `4.19e-5` |
| HHS Region 5 | Harmonics | 2.09480 | −800.09 | −418.66 | −1,564.96 | `9.63e-6` |
| HHS Region 5 | Linear | 2.21197 | −394.16 | −303.96 | −1,750.96 | `4.06e-10` |

Both Hokkaido roots are interior to the log bounds. Both Region 5 estimates are also interior, with gaps below `1e-6` to the certified calibration likelihood upper bounds. Calibration lowers the Hokkaido harmonic score by 15.24 log units and raises the linear score by 151.53. In Region 5, both scores rise, with the larger increase for harmonics.

All four selected fits passed the `1e-4` gradient criterion. Both linear fits passed after selected-fit polishing. The selected Hokkaido harmonic endpoint improved the next-best seeded objective by 31.18 log units and was reached by one of 24 starts. The reported Hokkaido score depends on that endpoint. Summing weekly masses independently recovered all eight new model and calibration totals on identical native-week keys. This extension stops at 2016 scoring for the four same-country folds.

## Reproduction

Run from the repository root with Julia 1.12.6 and the pinned profile environment. Set `TRAINING_EXPORT`, `DEMOGRAPHY`, `WEATHER`, `REPLAY` and `OUTPUT` as in the first earlier-origin report. Set `COMMAND` to a fresh scratch file. The command reuses that report's fit and score recipe with the two new target IDs and selects the corresponding committed fold configurations. [First comparison and setup](2026-12-18_will_earlier_geographic_calibration.md#reproduction)

```sh
previous=reports/2026-12-18_will_earlier_geographic_calibration.md
awk '/^```sh$/ { block++; next } block == 1 && /^```$/ { exit } block == 1 { print }' "$previous" |
  sed -e 's/"JP-47" => "okinawa", "hhs1" => "hhs1"/"JP-01" => "hokkaido", "hhs5" => "hhs5"/' \
      -e 's/for target in JP-47 hhs1; do/for target in JP-01 hhs5; do/' > "$COMMAND"
export TRAINING_EXPORT DEMOGRAPHY WEATHER REPLAY OUTPUT
bash "$COMMAND"
```

The command writes the saved fit parameters and per-start objectives and gradients, the paired score totals and weekly masses, and their input and fit digests.

Run: 2026-12-18 01:00
