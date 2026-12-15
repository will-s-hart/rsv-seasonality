# Retained-location training and tuning for the pilot freeze

All eight provisional training fits for the four single-location folds met the maximum absolute gradient criterion of `1e-4`. Zero-lag linear weather improved the 2017 log score at all 12 retained location–fold pairs, on 52 common native weeks per location. These empirical results advance M4 by establishing that the proposed harmonic and linear fits can be estimated in each same-country transfer fold. Target predictions, calibration and 2018–2019 scores await the joint freeze. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Empirical training and tuning results

Each fit used complete retained 2013–2016 weeks, eight seeded starts, the Japan NB2 sentinel-site offset and the US beta-binomial PCR law. Tuning used the saved parameters on complete retained 2017 weeks. Positive differences favour linear weather. Each difference compares models at one location in one fold.

| Omitted location | Training weeks | Tuning weeks | Retained 2017 log-score gain, linear over harmonics |
| --- | ---: | ---: | --- |
| Hokkaido | 623 | 156 | Okinawa +16.04, HHS Region 1 +38.20, HHS Region 5 +4.27 |
| Okinawa | 623 | 156 | Hokkaido +107.00, HHS Region 1 +24.18, HHS Region 5 +4.93 |
| HHS Region 1 | 622 | 156 | Hokkaido +138.64, Okinawa +14.39, HHS Region 5 +5.17 |
| HHS Region 5 | 622 | 156 | Hokkaido +103.71, Okinawa +8.65, HHS Region 1 +63.88 |

The best-three spread is the largest minus the smallest objective among the three best starts before selected-fit polish. All four linear spreads are below `2e-7`. The harmonic spreads are 15.0 and 8.08 when omitting Hokkaido and Region 5, respectively, so the selected gradient alone gives an incomplete picture of how consistently starts find the same solution.

| Omitted location | Harmonic max gradient | Harmonic best-three spread | Linear max gradient | Linear best-three spread |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | `6.68e-5` | `1.50e+1` | `2.51e-8` | `8.53e-8` |
| Okinawa | `2.69e-7` | `8.47e-8` | `1.11e-9` | `1.95e-7` |
| HHS Region 1 | `1.90e-7` | `1.30e-6` | `4.39e-8` | `1.14e-7` |
| HHS Region 5 | `2.81e-5` | `8.08e+0` | `1.39e-7` | `5.82e-8` |

## Reproduction

The runs used Julia 1.12.6 at clean commit `9ac576c` with the pinned panel and regional weather. The fitting entry point requests the named fold from the existing Python exporter before the retained rows reach Julia. The exporter still runs against the staged bundle to select role-specific rows. The production prediction run will receive isolated retained exports under the proposed freeze procedure. [Fold export contract](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  - "$PILOT_BUNDLE" "$REGIONAL_WEATHER" results/pilot_retained_fold_fits <<'JULIA'
include("scripts/pilot_tuning_score.jl")
BLAS.set_num_threads(1)
bundle, weather, output = ARGS
for target in IDS
    retained = filter(!=(target), IDS)
    fits = String[]
    for variant in ("no_climate", "linear")
        destination = joinpath(output, target, variant)
        run_training_fit(bundle, weather, destination; variant, japan_law="nb2_offset",
                         pcr_law="beta_binomial", lag=0, locations=retained, starts=8, iterations=1000)
        push!(fits, destination)
    end
    run_tuning_score(bundle, weather, joinpath(output, target, "retained-tuning"), fits)
end
JULIA
```

The scorer replayed the saved training likelihoods and required identical tuning keys for both models in each fold. The run records give the input digests, settings, and objective and maximum gradient for every start. Julia 1.11.2 passed package setup and the root suite. Julia 1.12.6 passed 335 profile assertions, including the named-fold export tests and the existing finite differences, and 12 tuning assertions.
