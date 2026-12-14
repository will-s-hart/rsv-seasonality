# Sharing NB2 shape in the Japan calendar baseline

13 December 2026 · [Starting main `39bdf869e9aac500055f55f4b79cfe847dc037de`](https://github.com/will-s-hart/rsv-seasonality/commit/39bdf869e9aac500055f55f4b79cfe847dc037de) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

On 414 complete Japan training weeks, fitting separate prefecture NB2 shapes improved the summed held-year calendar score over a common fitted shape by 4.825 log units with two harmonics and 5.359 with four. Hokkaido gained under separate shapes and Okinawa gained under a common shape. On the original 49-point grid, the four-harmonic comparison instead favored the common shape by 6.766 log units. Both continuously fitted rules gave higher pooled scores and covered more held counts than the fixed shape of 15 used in the exploratory renewal profiles. [Original calendar dispersion replay](../notes/pilot/pilot-reporting-dispersion.md#calendar-baseline) · [Profile shape](2026-12-10_will_pilot_japan_profile_scores.md)

## Matched calendar comparison

The released training panel gives 207 native Monday–Sunday weeks per prefecture, with 51, 52, 53 and 51 weeks by midpoint year. Hokkaido contributes 23,173 notifications and 29,519 designated site-weeks. Okinawa contributes 6,401 notifications and 7,035 designated site-weeks. Each fit holds out the same midpoint year in both prefectures and estimates a separate Poisson calendar mean for each from the other three years. The mean has a log site-count offset, an intercept and either two or four annual sine–cosine pairs. It stays fixed across all held scores. The tuning and evaluation outcomes are outside this comparison. [Release inputs](../data/README.md#pilot-release-receipt-index)

The fixed reference uses NB2 shape 15. The pooled model estimates one shape by maximizing the sum of the two three-year NB2 log likelihoods. The location model estimates one shape in each prefecture. Both rules use the range 0.1–100,000. The table reports continuous bounded fits on the log shape scale. The separate grid replay uses the original 49 log-spaced values over that range. The coverage columns count the held observations inside the central 95% weekly interval.

| Harmonics | Prefecture | Pooled minus shape 15 | Location minus shape 15 | Pooled minus location | Coverage, Poisson / shape 15 / pooled / location |
| ---: | --- | ---: | ---: | ---: | ---: |
| 2 | Hokkaido | +95.832 | +103.545 | −7.713 | 68 / 145 / 170 / 176 of 207 |
| 2 | Okinawa | +17.843 | +14.955 | +2.888 | 140 / 182 / 192 / 191 of 207 |
| 2 | Both | +113.675 | +118.500 | −4.825 | 208 / 327 / 362 / 367 of 414 |
| 4 | Hokkaido | +68.979 | +80.726 | −11.747 | 71 / 142 / 165 / 174 of 207 |
| 4 | Okinawa | +12.368 | +5.979 | +6.388 | 145 / 183 / 192 / 189 of 207 |
| 4 | Both | +81.346 | +86.705 | −5.359 | 216 / 325 / 357 / 363 of 414 |

Continuous estimates range from 5.70 to 8.78 in Hokkaido, 8.08 to 13.40 in Okinawa and 6.37 to 9.93 when pooled. All are interior. Location-specific shapes improve all 16 prefecture-year scores over shape 15. Pooled shapes improve 15. A pooled shape uses one fewer dispersion parameter and gives similar pooled predictive performance here. The preference changes by prefecture, and grid resolution is enough to change the pooled preference. The calendar fit can absorb unmodeled seasonal timing, year-to-year intensity and surveillance variation into dispersion. Coverage is marginal by week and remains below 95% under all models in Hokkaido.

Will can carry fixed, shared and local shape choices into the matched training comparison after Torkel supplies the producing records and the agreed renewal means. The matched refit can compare them on the same native keys and nuisance settings. Will and Torkel still need to agree the observation rules, numerical acceptance and comparator before formal scoring. [Producing record handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) · [Freeze packet](../notes/pilot/pilot-freeze-packet.md)

## Reproduction

Supply the staged four-location panel with the committed weekly SHA-256. The command uses the Japan-only training export, the existing harmonic mean fit and SciPy’s Poisson and NB2 implementations. With NumPy 2.3.5 and SciPy 1.17.0 it writes 16 prefecture-year-harmonic summaries, including the grid and continuous estimates, scores and coverage.

```sh
python3 -B scripts/compare_pilot_calendar_japan_shape.py "$PILOT_BUNDLE"
```

The JSON reproduced byte for byte at SHA-256 `eabf90525ce039d1fc38dde5022cedc04fc35812958b3035bca40815dbd0a165`. A separate read of the staged calendar matched all 414 counts and denominators. A Newton fit for the calendar means, a derivative-root shape fit and a probability-mass recurrence reproduced every grid choice and the continuous shapes within `1.33e-5`. The independent check matched the 4,968 held model-week intervals and all 96 score totals within `5.12e-5` log units. At fixed means and shapes, individual log masses agreed within `1.48e-12`. Adding 100 to each held count left the fitted rows and means identical for all 16 prefecture-year-harmonic fits. Julia 1.11.2 setup and its 26 test sets and all 341 Python fixtures passed on the base.
