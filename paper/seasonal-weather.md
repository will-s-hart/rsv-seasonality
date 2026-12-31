# Seasonal temperature and humidity in the outbreak locations

[Supplement figure](figures/seasonal-weather.pdf)

**Caption.** Monthly mean temperature and specific humidity in 2013–2017.
The grey shading spans the lowest and highest prefecture means in each
month across Fukuoka, Saga, Nagasaki, Oita, Miyazaki, Kagoshima and Yamaguchi,
where at least two RSV outbreaks were reported in at least three of four
years. The upper edge of both ranges is Kagoshima in every month. The
prefecture at the lower edge can differ between temperature and humidity.
Points show the monthly means for Okinawa, Osaka, Tokyo and US Department of
Health and Human Services (HHS) Regions 4 and 6. For each HHS region, we
averaged daily state weather using daily population shares before calculating
the monthly means.

**Methods.** The inputs are daily ERA5 reanalysis estimates aggregated
within each prefecture or state using resident population weights. We
averaged all days in each calendar month over 2013–2017, including
29 February 2016 in February. The shaded range describes variation in
monthly means between the seven prefectures. Daily weather and variation
between years are averaged out. In the transmission model, we evaluate
the log climate effect at each state's daily weather and then average those
effects using daily population shares.
[ERA5 reanalysis](https://doi.org/10.24381/cds.adbb2d47) ·
[Population grid](https://doi.org/10.2905/2FF68A52-5B5B-4A22-8F40-C41DA8332CFE) ·
[Outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026)

## Reproduce the figure

Run from the repository root with base R (tested with 4.5.2). Set
`M9_BUNDLE` to the full empirical study bundle staged on 29 December 2026
at 11:00 London time (`inputs/m9-bundle-full-20261229-1100` in the
project's artifact index) and `RUN_DIR` to a scratch output directory.
[Staged bundle](https://github.com/will-s-hart/rsv-seasonality/pull/690)

```sh
Rscript --vanilla paper/plot-seasonal-weather.R "$M9_BUNDLE" "$RUN_DIR"
```

The command writes `seasonal-weather.pdf`, `monthly-weather.csv` with a mean
for each variable, month and location, and a `run.toml` with the input
digests and analysis settings.
