# M7 climate-slope profile contours

The [two-panel SVG](slope-profile.svg) is the empirical post hoc C5 figure for the M8 supplement. It uses complete 2013–2016 training weeks from the full pilot panel and the panel without Okinawa. The curves interpolate log-likelihood drops of 1.15 and 3.00 from each panel's fitted grid. The figure marks the two estimates, zero humidity slope and the origin. Dependence between weeks makes the regions too narrow.

Use the fitting command and training inputs given in [PR #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) to create the profile directory `$OUT`. From the repository root, render the figure and compare it with the pin.

```sh
julia --startup-file=no --project=. scripts/pilot_climate_slope_profile_figure.jl \
  "$OUT" "$OUT/slope-profile.svg"
cmp "$OUT/slope-profile.svg" data/pilots/m7-c5-slope-profile/slope-profile.svg
(cd data/pilots/m7-c5-slope-profile && sha256sum -c SHA256SUMS)
```
