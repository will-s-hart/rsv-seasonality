# Quantify the Japan sentinel-site offset on the first profile’s weeks

9 December 2026 · Starting GitHub main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Training profiles #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

On the first profile’s Japan training weeks, a designated-site adjustment changes the weekly expected notification count by at most **0.424% in Hokkaido** and **2.900% in Okinawa**, relative to each prefecture’s mean training site count. Okinawa’s three adjusted-down weeks are consecutive in late 2013. The offset is a candidate exposure sensitivity for the count likelihood in draft #212. Its values describe the designated network. RSV-specific submission, testing and catchment remain unmeasured. [Reported profile assumptions](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#specification) · [Sentinel source audit](../notes/audits/japan-sentinel-reporting-history-2013-2019.md)

| Prefecture | Complete training weeks | Designated sites by week | Site-weeks | Mean sites | Multiplier range |
| --- | ---: | --- | ---: | ---: | --- |
| Hokkaido | 207 | 142 in 82 weeks, 143 in 125 weeks | 29,519 | 142.603865 | 0.995765–1.002778 |
| Okinawa | 207 | 33 in 3 weeks, 34 in 204 weeks | 7,035 | 33.985507 | 0.971002–1.000426 |

In Okinawa the 33-site weeks end on 1, 8 and 15 December 2013. The matching preliminary release site estimates also give 33 for all three weeks. Elsewhere in the 414-week comparison, preliminary and final site counts differ on one Hokkaido interval ending 13 January 2013 and two Okinawa intervals ending 20 and 27 March 2016. Each final count is one site higher. Pair the counts and denominators from the same release when comparing vintages. [Preliminary denominator reconstruction](../notes/audits/japan-preliminary-sentinel-sites-2013-2019.md) · [Paired release evidence](2026-12-06_will_japan_paired_reporting_vintages.md)

For the proposed retrospective sensitivity, multiply each weekly expected notification count by its designated site count divided by the prefecture’s arithmetic mean site count on the retained training weeks. This gives a mean multiplier of one within each prefecture. The same expression adds `log(site_multiplier)` to the log expected count. Keep the NB2 shape, weekly likelihood keys and PCR background common when comparing the two Japan exposure rules, and refit the reporting scales and other nuisance parameters under each rule. The table describes the direct adjustment with all fitted parameters fixed. How the fitted comparisons change requires a paired fit. [Observation interface](../notes/modelling-methodology.md#aggregate-observation-interface)

## Bound the score change at fixed predictions

For NB2 shape `φ`, count `y`, mean `μ > 0` and site multiplier `r > 0`, the change in log mass is `y log(r) − (y + φ) log((φ + μr)/(φ + μ))`. As `μ` varies, its endpoints are `y log(r)` and `−φ log(r)`. Sum the smaller and larger endpoints separately over the retained keys. With the draft’s `φ = 15`, the resulting score-change intervals are **−50.612 to +39.818** for Hokkaido and **−1.482 to +4.051** for Okinawa, rounded outwards. Across both prefectures the bound is **−52.093 to +43.868**. A fixed pair of fitted predictions can therefore change its relative log score by at most **95.961** from introducing this offset. The bound applies to the matched training support at fixed shape. It leaves the effects of refitting, changing the score family, or changing the retained weeks open. [Profile shape and support](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#specification)

The calculation joined the offset CSV to `scripts/export_pilot_fit_observations.py "$PILOT_BUNDLE" --target none --purpose training --screen baseline` on `location_id,week_start,week_end`. Binary and 65-digit decimal arithmetic agree on the bounds. Independent SciPy NB2 evaluations at twelve log-spaced means between 0.001 and 100,000,000 stay inside the analytic bounds for all 414 weeks.

## Export and verification

The export gives the `none` fold’s 414 Japan native keys, the designated count, the two integers defining its reference mean, and the multiplier. Its CSV contains no notification counts.

```sh
python3 -B scripts/export_pilot_japan_site_offsets.py "$PILOT_BUNDLE" \
  > results/pilot-japan-training-site-offsets.csv
```

A direct read of the four pinned Table 14-1 workbooks matched every emitted native week and site count. Independent exact-fraction arithmetic checked all 414 multipliers and both prefecture means. The keys agree with the first profile’s reconstructed baseline receipt and the Japan portion of each of the six observation screens. Two exporter runs agree byte for byte at SHA-256 `d935f32e4a817111a7842264685b56e7ca49a4c575d2050b0f41a0e729a82588`. The archived comparison used the pinned site replay digest `d0a128ad5b09f3756df9d49a633cc9ec52feff03159decfef15fcba09d527b0a`. An altered weekly CSV was rejected even when its staging manifest was updated to match. [Source pins](../scripts/surveillance_sources.sha256) · [Matched baseline receipt #213](https://github.com/will-s-hart/rsv-seasonality/pull/213)

Will can compare the reported training scores under constant exposure and this site offset once the producing files are available and both owners agree the sensitivity. Torkel can carry the selected weekly exposure column and its digest with the run record. Will and Torkel own the joint scoring freeze. [Training profile issue](https://github.com/will-s-hart/rsv-seasonality/issues/65)
