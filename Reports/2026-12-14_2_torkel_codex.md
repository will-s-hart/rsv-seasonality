# Which climate-weight differences can the pilot distinguish within each country?

14 December 2026 · Source commit `3b641ae8f95cc1c44b46d0509b943d71e567e099` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

**Each pilot location supports two daily climate-feature directions when its same-country partner is held out.** This follows from the published lag-zero training spectra. The question for a location-specific UDE is how well the two locations distinguish a *difference* in weights on a common weather scale. I added that calculation to the Julia grid command. It applies to the fixed temperature and joint temperature–humidity features used in the exploratory fits. [Measured fold spectra](2026-12-08_will_fixed_lag_weather_support.md) · [Julia command](../scripts/pilot_pooling_contrast_grid.jl)

| Location examined | Partner held out | Propagated days at examined location | Smallest singular value of whole separate-country design, as published | Lower bound on local daily RMS per unit coefficient change |
| --- | --- | ---: | ---: | ---: |
| Hokkaido | Okinawa | 1,456 | 2.228 | 0.0583 |
| Okinawa | Hokkaido | 1,456 | 1.671 | 0.0437 |
| HHS Region 1 | HHS Region 5 | 1,463 | 2.797 | 0.0731 |
| HHS Region 5 | HHS Region 1 | 1,463 | 2.546 | 0.0665 |

The separate-country design has rank four in each of these folds. Ordering its rows by country gives two disjoint two-column blocks. In the country with one retained location, that location must therefore have rank two, and its smallest singular value is at least the whole design’s smallest value. For any unit change in its two weights, divide that lower bound by the square root of its propagated days to bound the RMS change in its centred daily log reproduction contribution. For example, Hokkaido gives `(2.228 − 0.0005) / √1456`, or 0.058376 before rounding down. The subtraction allows for the published three-decimal precision. Each row uses its own fold’s retained 2013–2016 weather scaling and includes the opening crossing. The four bounds alone cannot give a common-scale prefecture or region contrast. [Feature construction and centring](../scripts/pilot_weather_directions.jl)

## Comparing the two prefectures and the two US regions

The saved location-specific starts improve on the separate-country starts by 9.53 and 10.02 training log units at the two opening ceilings. Each Japanese donor contributes its opening, intercept and reporting scale alongside its climate weights. To isolate the part of a proposed weight difference visible in weather, the new option uses all four locations’ common scaling and the 5,838 propagated days behind the same 830 baseline weeks. It computes Okinawa minus Hokkaido and Region 5 minus Region 1 separately. [Saved fit comparison](2026-12-13_will_pilot_saved_climate_starts.md)

For centred feature matrices `A` and `B` at the two locations, a difference `d` adds weights `−d/2` and `+d/2`. Both locations can also move their common weight pair. Project the stacked difference columns `[-A; B]/2` off the stacked common columns `[A; B]`. The two right singular vectors of the residual give the strongest and weakest combinations of temperature and joint-feature weight differences. A unit step along either changes the daily climate contribution by its residual singular value divided by √5,838 in RMS after adjusting the common weights. The other country can keep its own weights fixed. The command emits the coefficient step for 0.010 RMS only for supported directions. Tied singular values identify a subspace with no unique ordering of its axes. [Implementation and fixtures](../test/pilot_pooling_contrast_grid.jl)

**Synthetic check.** If one location varies only along the temperature feature and the other varies only along the joint feature, the common design has rank two. Any proposed difference can then be absorbed by adjusting the two common weights, giving contrast rank zero. With identical centred blocks whose orthogonal columns have lengths √2 and 2√2, the common adjustment is zero and the residual singular values are 1 and 2. These are algebraic checks of the fixtures. The table above uses published measured-weather spectra.

**Blocker and next fit.** The Japan and US continuous ERA5 inventory is verified, including both Region 5 clocks. The staged tree contains neither the pinned regional daily CSV nor the original profile run records. This filesystem run checked the table arithmetic and could not execute Julia or measure the two contrast spectra. Torkel can use the existing 10,248-row regional temperature and specific-humidity delivery at its manifest digest to run the command below. On the original producing bundle, initialise the location-specific fit at separate-country equality, reproduce all 830 weekly masses, then profile each supported contrast through zero with the same nuisance freedom and PCR law at each point. Will can reconcile the location scores and gradient flags before the joint review. [ERA5 inventory](../data/analysis-inputs.toml) · [Original producing records requested for 20 December](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) · [Pilot freeze](../notes/pilot-freeze-packet.md)

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/pilot_pooling_contrast_grid.jl "$REGIONAL_WEATHER" --within-country
```

## Publication record

Starting commit `3b641ae8f95cc1c44b46d0509b943d71e567e099`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-14-within-country-climate-contrasts` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-14-within-country-climate-contrasts?expand=1).

- Added `Reports/2026-12-14_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
- Edited `scripts/pilot_pooling_contrast_grid.jl`
- Edited `test/pilot_pooling_contrast_grid.jl`
