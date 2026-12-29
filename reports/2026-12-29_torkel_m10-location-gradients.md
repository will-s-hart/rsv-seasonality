**Ready for review**

# Calculate renewal model gradients by location

**On simulated surveillance, the new calculation reproduced all three fits from the same starting points.** Reproducing the empirical fits still needs the original training inputs. This handoff from `main` covers the first fitting-code task for estimating how transmission depends on climate ([part B, M10 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/660)).

The [optimiser](../scripts/location_gradient.jl) differentiates each location's log likelihood with respect to its coefficients, four local parameters and the observation dispersions. It sums the derivatives of shared parameters and adds the penalty once. The neural network's mean log effect and its derivative are calculated once per distinct response on the training weather. Each country has its own response in the country-specific model.

The fitter takes location identifiers and country codes from the panel. The historical input reader still restricts its export to the pilot locations listed in the [input manifest](../data/analysis-inputs.toml). For separate annual and six-monthly harmonics at 57 simulated locations, each calculation carried ten derivatives across the daily history, compared with 458 coordinates in the joint fit. This checks the gradient only. Timing a converged fit and averaging state responses are separate tasks.

## Synthetic comparison

The [integration check](../test/m10_location_fits.jl) uses 830 simulated training weeks across the four pilot calendars in 2013–2016. It compares one seeded start per model with the previous whole-panel differentiation. The objective is negative log likelihood plus the neural weight penalty where applicable.

| Model | Objective with either calculation | Largest absolute derivative at the new fit |
| --- | ---: | ---: |
| Local annual and six-monthly harmonics | 3186.218383 | 2.08 × 10⁻⁵ |
| Linear weather | 2938.488332 | 1.35 × 10⁻⁹ |
| Shared four-unit neural network | 2908.291416 | 1.99 × 10⁻⁵ |

In every comparison the weekly expected reports (before conversion to PCR positivity in the US) and daily log effects matched exactly. All three fits met the gradient threshold of 10⁻⁴. The two gradient calculations also agreed exactly at the saved pilot parameter vectors **using simulated observations and weather**. These are numerical checks only.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m10_location_fits.jl --synthetic "$out/synthetic"
```

## Remaining empirical check

Please run the following where the training inputs used for [the saved fits](../data/pilots/m5-blind/README.md) are available. Will's side produced the pilot fits. The required files are the baseline export of complete 2013–2016 weeks for Hokkaido, Okinawa and HHS Regions 1 and 5, daily population and births with their sidecars, and daily regional temperature and specific humidity from the original weather delivery. The export needs weekly cases and sentinel counts in Japan, and positives and tests in the US. These inputs were absent here.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m10_location_fits.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$REGIONAL_WEATHER" "$out/empirical"
```

This checks the saved objectives and gradients, then restarts the optimiser at each saved solution and compares fitted trajectories. It does not repeat selection across random starts. Both commands write a run record. No 2018–2019 outcomes were used.

On Julia 1.13.5, `make check`, `make -j3 test-profile` and `make docs PYTHON='python3 -B'` passed in a disposable Git copy, including finite differences and a check that adding locations leaves the number of training-reference reads unchanged. The first run exposed a date-range lookup error in an existing synthetic test. Using an equivalent predicate fixed it without changing the expected dates.

Run: 2026-12-29 12:00

## Publication record

Starting commit `02eaca94d997a2bbbd0eed069f3c8a40dc844c4f`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-29-m10-location-gradients` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-29-m10-location-gradients?expand=1).

- Added `reports/2026-12-29_torkel_m10-location-gradients.md`
- Added `scripts/location_gradient.jl`
- Edited `scripts/m12_simple_comparator_cv.jl`
- Edited `scripts/pilot_training_fit.jl`
- Edited `scripts/pilot_training_profile.jl`
- Edited `scripts/pilot_weather_directions.jl`
- Edited `src/RSVSeasonality.jl`
- Edited `src/climate_response.jl`
- Edited `test/climate_pooling.jl`
- Added `test/location_gradient.jl`
- Added `test/m10_location_fits.jl`
- Edited `test/pilot_timing_scenario.jl`
- Edited `test/pilot_training_profile.jl`
