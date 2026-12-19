**Ready for review**

# Test whether neural weather gains survive two seasonal controls

**In a synthetic northern Japan example, changing what we averaged reversed the apparent benefit of daily weather.** The same seasonal curve generated every year. The country-mixed network gained 41.83 log units against its response to average weather and lost 7.90 against its average response to weather. The ranking reversed on 962 of 1,000 redraws of the same 52 tuning weeks.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Evidence for interpreting the model and score in the first [freeze checklist item](https://github.com/will-s-hart/rsv-seasonality/pull/411). Base `main` at `aa4e40e55acc33e7169dc1c971e0b45d4045b27c`. This sensitivity stops at 2017. It changes no fit pins, promotion rules or transfer eligibility.

## What the comparison measures

I [fitted the renewal models](../scripts/pilot_seasonal_response.jl) with daily temperature and specific humidity. I then replaced only the 2017 weather contribution to log reproduction. For each month and day, **input** applies the fitted curve to the mean weather on the four matching 2013–2016 dates. **Output** averages the four fitted responses on those dates. Both retain the fitted parameters and the state entering 2017. For the [linear model](2026-12-18_will_temporal_weather_anomalies.md) the two calculations agree because averaging commutes with a linear response. A curved response can make the two seasonal predictions differ even with identical data.

The table gives the mean gain in summed weekly log predictive mass over 1,000 synthetic 2017 redraws, in **input / output** order. Positive values favour daily weather. Each location contributes 52 complete native weeks. The repeating driver uses the true response at average weather every year. The daily driver uses the same curve at each day’s realised weather.

| Generating driver | Fit | Northern Japan | Southern Japan | North-eastern US | Midwestern US |
| --- | --- | ---: | ---: | ---: | ---: |
| Repeating | Linear | +8.01 / +8.01 | −4.66 / −4.66 | −4.95 / −4.95 | −6.65 / −6.65 |
| Repeating | Shared neural | +6.66 / −10.73 | +0.29 / −3.36 | +0.70 / −1.68 | −2.20 / −0.37 |
| Repeating | Country-mixed | +41.83 / −7.90 | −216.51 / −200.81 | −1.28 / −1.84 | −3.12 / −2.20 |
| Repeating | Local neural | +31.66 / −2.88 | +2.73 / −9.44 | +1.15 / −2.14 | −2.40 / −2.34 |
| Daily | Linear | +44.05 / +44.05 | −3.75 / −3.75 | −1.23 / −1.23 | −0.37 / −0.37 |
| Daily | Shared neural | +4.57 / +2.18 | −3.58 / −7.38 | +2.02 / +1.12 | +1.31 / +3.09 |
| Daily | Country-mixed | +3.14 / +2.60 | −4.95 / −9.57 | +1.58 / +0.52 | +1.97 / +4.33 |
| Daily | Local neural | +1.89 / +1.60 | +0.74 / −11.90 | −0.78 / −0.77 | −1.09 / +3.98 |

With the repeating driver, **all 12 neural comparisons** favoured the average response over daily weather in mean score. Averaging the inputs instead gave daily weather seven wins. In northern Japan the shared network beat the input control 740 times and the output control 55 times. The corresponding local counts were 1,000 and 159. For the country-mixed network, the two controls differed by only −0.0026 on average in daily log reproduction, yet their root mean square difference was 0.0700. Their seasonal shapes differed even though their annual means were close. The Monte Carlo standard errors of the two country-mixed gains there were 0.32 and 0.14 log units.

**When daily weather really mattered**, it won eight of 12 neural comparisons against each control. The shared model recovered the daily departures most closely among the networks in all four locations. Its root mean square errors in daily log reproduction were 0.0427, 0.0670, 0.0360 and 0.0360 in table order. For each of the 365 days I subtracted the response at average weather from the response at daily weather, then compared this difference with the generating difference. In southern Japan the true departures had root mean square 0.0702. Daily weather lost to both controls there in the shared fit.

**The harmonic comparison asks a different question.** On the original daily-driver draw in northern Japan, linear weather scored −210.00 against −204.59 for harmonics. Within the linear fit, daily weather beat average weather by 42.68 on those same weeks. The first comparison changes the whole fitted model. The second holds its opening, reporting and dispersion parameters fixed.

**Implication for Will and Torkel.** Keep the approved comparison. For a neural sensitivity, show both controls and state which quantity was averaged. A gain over one seasonal prediction cannot by itself identify a response to weather departures. Even the linear model can benefit from those departures by chance or by compensating for other fitted errors.

**Next action and missing inputs.** To test these contrasts on the pilot, Torkel needs the [pinned regional weather](../data/analysis-inputs.toml), flat daily demography and isolated baseline training and tuning exports for Hokkaido, Okinawa and HHS Regions 1 and 5. Use daily °C and g/kg from the native December 2012 openings through 2017 and complete 2013–2017 weeks with counts and sentinel sites or PCR tests. These inputs were unavailable together. A synthetic file rehearsal matched the observations, demography, reference and switched weather up to the fitting step. It substituted constructed weather for the pinned file. For an empirical run, skip the outer truth loop, set `pilot` to a new output directory and replace `"$out" 1 "$truth" "$block"` with `"$pilot" "$block" "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER"` and omit the synthetic redraw command.

<details>
<summary>Design, checks and reproduction</summary>

The [illustrative climates and demography](../scripts/synthetic_two_country.jl) and [constructed exposures](../scripts/synthetic_linear_promotion.jl) use one weather history (seed 2026121901). Both simulations use the same four-unit tanh curve. The repeating profile starts at the native opening, interpolating 29 February between adjacent calendar means. Observation seeds are 2026122101 and 2026122201 respectively. Japan uses NB2 counts with a site offset and generating shape 15. The US uses beta-binomial positives given tests with generating concentration 350.

The joint fits use 830 complete weeks in 2013–2016. The local networks use disjoint weights, fitted in country pairs on 414 and 416 weeks to preserve one fitted dispersion per country. All use the four-location daily training scale and reference, zero lag, local intercepts, reporting scales and fitted openings with a 0.02 prehistory ceiling. Daily states continue through crossing weeks. The neural fits use four units, L2 0.1 and a separate 0.4 penalty on the country deviation where present. [Training](../scripts/pilot_training_fit.jl) used seed 20261209, eight starts (24 for harmonics), up to 1,000 L-BFGS iterations and the usual refinements.

All 12 selected fits from 128 starts passed the maximum absolute gradient limit of `1e-4` in optimiser coordinates. The largest was `2.43e-5`. Before refinement the third-best minus best objective had median `4.47e-5` and maximum 2.71. These are local checks. After the initial combined command timed out I reran the study in four blocks. All four finished. I extracted a shared function for the seasonal calculations after launching the first block. The redraw script reproduced each original daily and seasonal score for the weather models within `1e-6` before resampling results were summarised.

The [redraws](../scripts/seasonal_response_summary.jl) use each observation seed plus 10,000. Each model sees the same counts within a redraw. These vary only weekly observation noise, with one training panel per mechanism and one weather history. They cannot estimate the frequency of reversals across training samples or seasons. The Monte Carlo standard error of a win percentage is at most 1.59 percentage points.

Julia 1.13.5 with the Julia 1.12.6 manifest passed `make check` and `make test-profile`, including [100 new checks](../test/pilot_seasonal_response.jl) covering calendar boundaries, separate-network gradients against finite differences and score replay. Each selected fit passed population balance and replayed its penalised objective within `1e-6`. The documentation and Git whitespace checks passed in a disposable copy.

From the branch root use the [pinned environment](../environments/pilot-profile/README.md) and a fresh output directory. Outside Git set `RSV_SOURCE_COMMIT` to the base commit above. Each fit block can run separately. Read `scores.csv` for the original scores, `run.toml` for all starts and `redraw/contrasts.csv` for the paired gains, win counts and Monte Carlo errors.

```sh
set -e
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
out=results/pilot_seasonal_response/draw-study
for truth in repeat daily; do
  for block in joint local; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
      scripts/pilot_seasonal_response.jl "$out" 1 "$truth" "$block"
    julia --startup-file=no --project=environments/pilot-profile \
      scripts/seasonal_response_summary.jl "$out/draw-1/$truth/$block" 1000
  done
done
```

</details>

Run: 2026-12-19 17:00

## Publication record

Starting commit `aa4e40e55acc33e7169dc1c971e0b45d4045b27c`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-19-m4-neural-seasonal-controls` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-19-m4-neural-seasonal-controls?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-19_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_seasonal_response.jl`
- Added `scripts/seasonal_response_summary.jl`
- Edited `test/pilot_recovery_grid_summary.jl`
- Added `test/pilot_seasonal_response.jl`
