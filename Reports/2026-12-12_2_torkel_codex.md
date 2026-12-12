# Does averaging weather across residents change the fitted climate response?

12 December 2026 · Source commit `20cc4c31055eb1b948647af253d93c34e3d1c416` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The pilot fits apply two nonlinear climate features to each location’s daily mean weather. I added a Julia comparison that applies the same features to each ERA5 cell on its local clock and then averages them using census residents. The largest cell carries 73.86% of Okinawa’s resident weight. In Region 5 the largest cell on a single clock carries 3.80%. The weights establish how much each row contributes. The magnitude and sign of the change in either climate feature still require the daily weather values. [Julia comparison](../scripts/pilot_spatial_feature_gaps.jl) · [Spatial sensitivity in the methodology](../notes/modelling-methodology.md#climate-response-and-comparators)

| Location | Positive cell–clock rows | Largest share of residents | Fewest rows covering half the residents |
| --- | ---: | ---: | ---: |
| Hokkaido | 202 | 18.69% | 6 |
| Okinawa | 33 | 73.86% | 1 |
| HHS Region 1 | 356 | 5.97% | 19 |
| HHS Region 5 | 1,766 | 3.80% | 70 |

I calculated the table from the staged 2010 census allocations. Within each location, sort the allocated resident counts in descending order and count through the first row where the cumulative sum reaches half the total. Both clock rows at each of Region 5’s 39 shared cells contribute with their own population. These shares describe residents. The surveillance catchments remain unknown. [Japan allocation](../data/pilots/japan-era5-reference-cells/positive_cells.csv) · [US allocation](../data/pilots/us-era5-cells/retained-cells.csv) · [Clock review #285](https://github.com/will-s-hart/rsv-seasonality/pull/285)

## How the comparison enters a fit

For each retained location and model day the command writes two differences, each equal to the resident-weighted mean of the cell feature minus the feature of the regional mean. With temperature and specific humidity standardised on the same retained 2013–2016 reference, the features are `x = tanh(T)` and `z = tanh((T + q)/2)`. The common reference centring cancels. For fixed output weights `a` and `b`, the resulting change in the daily climate contribution to log reproduction is exactly `a * delta_x + b * delta_z`. This works with the applicable weights from the shared, mixed or separate readout. A location intercept can absorb the mean difference over its training days. The day-to-day variation is what can change the shape of its fitted seasonal response. [Feature definitions and retained calendar](../scripts/pilot_weather_directions.jl) · [Weekly profile fits #212](https://github.com/will-s-hart/rsv-seasonality/pull/212)

The command uses contemporaneous weather and includes the opening crossing. It verifies both weather file digests and checks that the cell rows reproduce each retained regional temperature and humidity mean within the published rounding tolerance. The public ERA5 manifest for #22 records the verified continuous Japan and US delivery, including the regional file and the 6,038,634-row cell archive. PR #285 already covers clock allocation and PR #286 covers the nested country contrast on regional weather. [Input manifest](../data/analysis-inputs.toml) · [Weather inventory](2026-12-08_will_pilot_weather_inventory.md) · [Nested contrast #286](https://github.com/will-s-hart/rsv-seasonality/pull/286)

## Checks and next fit

In a constructed two-clock example, three quarters of the residents have standardised temperature 2 and one quarter have 0. Both have standardised humidity 0. Direct arithmetic gives a temperature-feature gap of `0.75 × tanh(2) − tanh(1.5) = −0.182128` and a joint-feature gap of `0.75 × tanh(1) − tanh(0.75) = −0.063953`. The Julia fixture checks both values, zero gaps under identical weather and rejection of weights that fail the regional mean check. I checked the fixture arithmetic separately. The filesystem runner could not execute Julia, and the stage lacks both continuous weather files. The census table above is the empirical result of this run. Daily feature differences and weekly likelihood changes remain unmeasured here. [Synthetic fixture](../test/pilot_spatial_feature_gaps.jl) · [Measured weather verification](2026-12-07_department_weather_completion.md)

Torkel can run the following on the verified delivery. The all-location output should have 5,838 dated rows behind 830 training intervals. At the saved mixed-model weights, summarise the daily log-reproduction change after subtracting its mean within each location. Then refit the two spatial specifications on the same weekly keys, with the PCR law, opening bound and background matched within each pair. Will can reconcile those training scores. Held scoring awaits the joint freeze. [Training keys](2026-12-09_will_profile_training_key_receipt.md) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/pilot_spatial_feature_gaps.jl \
  "$REGIONAL_WEATHER" "$CELL_WEATHER_GZ" none > results/pilot-spatial-feature-gaps.csv
```

## Publication record

Starting commit `20cc4c31055eb1b948647af253d93c34e3d1c416`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-12-spatial-climate-response` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-12-spatial-climate-response?expand=1).

- Added `Reports/2026-12-12_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Added `scripts/pilot_spatial_feature_gaps.jl`
- Added `test/pilot_spatial_feature_gaps.jl`
- Edited `test/runtests.jl`
