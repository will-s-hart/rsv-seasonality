# Opening-state sensitivity on the synthetic Japan–US calendars

The first pilot can start on each country's native opening week and supply infection history explicitly. The opening week crosses the analysis boundary and has no primary likelihood contribution. It still advances the state. This experiment asks how much the starting state can affect the later weeks that do enter the likelihood. The [four-location input bundle](https://github.com/will-s-hart/rsv-seasonality/pull/60) supplies the native dates. The experiment uses the [existing synthetic fixture](synthetic-two-country-renewal.md) for weather, demography, reporting delays and counts or positivity expectations.

## Design

The reference trajectory starts 1 December 2008 with the original fixture's susceptible fraction of 0.45 and 40 days of constant infection prehistory at `1e-5` infections per resident per day. It uses six synthetic weather seeds and four locations. Resetting the simulation on the first native week with the reference susceptible count and the last 40 daily infection counts reproduced all 104 expected weekly values in every seed and location to relative tolerance `1e-10`. The prehistory covers the longest recovery (35 days) and observation delay (30 days) in the fixture.

The sensitivity changes the initialized susceptible fraction to 0.30, 0.45 or 0.60 and the constant prehistory to `1e-6`, `1e-5` or `1e-4` infections per resident per day on the first native day. It also restarts 182, 365 or 730 days earlier with the fixture's original fractions. All variants use the same daily weather, transmission forcing, births, reporting and negative-test background as the reference at overlapping times. The longer runs start in different seasons and have different synthetic weather histories.

The comparison uses complete local weeks beginning in 2013. For Japan the weekly signal is expected notifications. For the US it is the expected PCR positivity. The relative error is the sum of absolute weekly differences divided by the sum of the reference signal in the same block. Each of the fixed-state rows summarizes 12 comparisons per country, with two locations and six seeds. The opening grid uses 108 comparisons per country. The absolute differences give the scale in the model's observation units when the reference is small.

## Results

| Initialization | Japan relative error, weeks 1–13 | US relative error, weeks 1–13 | Japan relative error, weeks 53–104 | US relative error, weeks 53–104 | Japan absolute error, weeks 1–13 (reports/week) | US absolute error, weeks 1–13 (percentage points) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Opening grid | 97.3% | 98.5% | 88.2% | 90.5% | 289.6 | 3.97 |
| Opening, fixed state | 97.8% | 97.7% | 81.9% | 91.2% | 471.9 | 4.72 |
| 182-day run-in | 52.6% | 8.6% | 14.7% | 0.9% | 56.9 | 0.46 |
| 365-day run-in | 103.3% | 90.6% | 53.1% | 43.3% | 434.2 | 4.44 |
| 730-day run-in | 59.4% | 46.0% | 12.6% | 4.8% | 249.9 | 2.25 |

Numbers are medians. The fixed opening state and some alternative states moved the first-year maximum to an edge of its scoring window. For the opening grid at least one maximum fell at the first or last retained week in 55 of 108 Japan and 72 of 108 US comparisons. Such maxima are sensitive to the window and should be managed explicitly when scoring seasonal timing. Error was still appreciable in the second synthetic year after some restarts. The run-in comparisons depend on when a run starts relative to the seasonal forcing and on the chosen initial fractions. These results hold transmission and reporting parameters fixed throughout. They provide no estimate of the empirical initial state or the amount of information that a refit could recover.

## First pilot decision

Use the opening dates for the integration smoke test. A seven-day weather buffer can support the proposed covariate lag, while the renewal trajectory still needs its separate initial susceptible count and infection history. Will should specify a training-only comparison of supported initial states and check changes in climate estimates and early-week scores before interpreting a short-start empirical fit. If initial-state sensitivity persists, Will and Torkel can compare an earlier start with additional pinned weather and document the demographic backcast. Agree the window before requesting that extension. [Extraction discussion in issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

## Reproduce

```sh
julia --startup-file=no --project=. scripts/synthetic_initial_state_sensitivity.jl
```

The script records the code commit, seeds and Julia version and writes 1,152 block comparisons under `results/synthetic-initial-state-sensitivity/`. Each row carries the two first-year peak indices, with retained week 1 the first complete source week. Peak ties use the first maximum. The run reads no surveillance outcomes and requests no weather data.
