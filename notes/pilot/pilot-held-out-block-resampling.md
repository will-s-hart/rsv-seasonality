# C3. Held-out score sensitivity to blocks of weeks

**Empirical, post hoc sensitivity check.** The table uses saved weekly scores for the three frozen M5 temporal pairs. [C3 specification](pilot-manuscript-checks.md#c3-how-much-the-held-out-difference-depends-on-particular-weeks) [Reproduction command and independent review in PR #632](https://github.com/will-s-hart/rsv-seasonality/pull/632)

Differences are linear weather minus harmonics, in log units. Annual totals use the calendar year of each native week's midpoint. The block-resampling range is the 2.5th to 97.5th percentiles of totals from 10,000 resamples with seed 20261209. Each resample draws eight blocks with replacement from the eight observed blocks, starting at the first scored week. Blocks contain 13 successive scored weeks, with 12 in the final US block. The leave-one-block-out range is the minimum and maximum total over the four omissions of a 26-week block, with 25 weeks in the final US block.

| Pair | Location | Weeks | Total | 2018 | 2019 | Block-resampling range | Leave-one-block-out range | Range includes zero |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Primary | Hokkaido | 104 | +182.17 | +142.17 | +40.00 | [+15.49, +407.69] | [+35.61, +186.56] | neither |
| Primary | Okinawa | 104 | +11.18 | -21.43 | +32.62 | [-59.99, +81.43] | [-18.68, +29.35] | block resampling and leave one out |
| Primary | HHS Region 1 | 103 | +139.26 | +47.79 | +91.47 | [-10.00, +317.41] | [+44.76, +149.67] | block resampling |
| Primary | HHS Region 5 | 103 | +162.30 | +53.77 | +108.53 | [-47.03, +401.86] | [+43.46, +188.32] | block resampling |
| Common harmonic dispersion | Hokkaido | 104 | +85.27 | +94.17 | -8.90 | [-62.68, +242.51] | [-11.96, +123.39] | block resampling and leave one out |
| Common harmonic dispersion | Okinawa | 104 | -99.48 | -49.67 | -49.81 | [-182.23, -16.87] | [-113.76, -35.40] | neither |
| Common harmonic dispersion | HHS Region 1 | 103 | +5.15 | -0.87 | +6.01 | [-146.75, +149.73] | [-48.08, +52.95] | block resampling and leave one out |
| Common harmonic dispersion | HHS Region 5 | 103 | +66.79 | +13.24 | +53.55 | [-105.05, +244.58] | [-13.53, +116.08] | block resampling and leave one out |
| Common linear dispersion | Hokkaido | 104 | +41.45 | +44.84 | -3.39 | [-28.90, +117.43] | [-4.94, +59.14] | block resampling and leave one out |
| Common linear dispersion | Okinawa | 104 | -55.42 | -27.27 | -28.15 | [-103.59, -10.16] | [-62.04, -20.64] | neither |
| Common linear dispersion | HHS Region 1 | 103 | +20.68 | +6.84 | +13.84 | [-72.61, +107.99] | [-18.14, +45.97] | block resampling and leave one out |
| Common linear dispersion | HHS Region 5 | 103 | +44.97 | +11.46 | +33.50 | [-54.04, +143.94] | [-3.97, +72.54] | block resampling and leave one out |

Two seasons per location. These ranges describe sensitivity to weeks within 2018–2019, hold the fitted parameters fixed, and do not measure variation between seasons.
