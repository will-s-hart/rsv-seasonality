**Ready for review**
Replaces #714

# Compare the network and four formulas on the same simulated reports

**The network exaggerated some daily extremes.** In the first simulated prefecture its lowest log climate effect was −0.304, compared with −0.118 in the simulation. In a separate example with a decreasing climate effect, the simulated peaks were implausibly high at 211 cases per sentinel and 73% PCR positivity. Both examples test recovery on constructed data.

The network fitted the weekly reports best in both examples. It recovered the known climate effect most closely when the effect peaked in warm, humid weather. When the effect decreased linearly, all four formulas recovered it more closely than the network did. The annual outbreak counts did not distinguish the five models in either example.

This advances [M12 item 4, part D](https://github.com/will-s-hart/rsv-seasonality/issues/662), asking what the neural network adds. It continues `torkel/2026-12-30-m10-regional-trials` at `aa24cdb` with `main` at `80a6f78`. The [earlier handoff](2026-12-30_torkel_m10-regional-trials.md) covers the overflow regressions, Methods, importation convention and saved series requested in [#714](https://github.com/will-s-hart/rsv-seasonality/pull/714). The preliminary empirical figure is separate in [#716](https://github.com/will-s-hart/rsv-seasonality/pull/716).

## Synthetic results

| Model | Log likelihood with warm, humid peak | Daily error with peak | Log likelihood with decreasing effect | Daily error with decreasing effect |
| --- | ---: | ---: | ---: | ---: |
| Four-unit network | −3014.42 | 0.03632 | −2311.45 | 0.03536 |
| Linear | −3062.47 | 0.04668 | −2319.51 | 0.00473 |
| Linear with interaction | −3049.63 | 0.05497 | −2318.02 | 0.00642 |
| Quadratic | −3044.30 | 0.05558 | −2317.44 | 0.00676 |
| Quadratic with interaction | −3041.04 | 0.05201 | −2317.44 | 0.00678 |

The interaction is the product of standardised temperature and specific humidity. Log likelihoods exclude penalties. Daily error is the root mean squared difference between fitted and generating log climate effects, each centred over the whole period with equal weight per location. Opening days before January 2013 contribute to renewal dynamics only.

**Warm, humid peak.** The [example](../test/m12_panel_recovery.jl) generates weather, demography and surveillance for four locations in 2013–2017. The simulator uses country parameters derived from the saved pilot fit. Reporting rates are constant, while weekly sentinel and test totals vary. All five models used the same 1,039 weeks and 7,304 location-days.

In 11 of the 20 location-years there were enough weeks to count outbreaks. The generating expectation and all five fits had one outbreak in each of the 11. The first and last years lacked surrounding weeks. A deliberately suppressed report prevented counting outbreaks in one US region in 2015. Peak heights still differed. In the first simulated prefecture, the generating mean peaked at 2.89 cases per sentinel. The network reached 3.17 and the linear model reached 2.26. The generating mean and the network both peaked in the week starting 6 June 2016. The linear model peaked in June 2015.

All five selected fits passed the gradient and bound checks. I used two seeded starts per model and fixed network smoothing at 1. The two starts for the linear model with interaction led to objectives about 550 units apart before refinement. This small search cannot establish a global optimum. The simulator uses a daily waning probability of 1 − exp(−1/300) and the fitter uses 1/300. The run record gives both.

**Decreasing effect.** The [earlier numerical example](2026-12-30_torkel_m10-regional-trials.md#synthetic-comparison) uses 620 simulated weeks across four locations in 2013–2015. All five fits converged and matched the single expected outbreak in each of the four assessable location-years. Neither example tests recovery of a second outbreak. Weather, duration and surveillance differ between examples, so their contrast cannot isolate the effect of changing the generating formula. Neither example estimates detection rates.

## How the comparison works

The [reader](../scripts/m12_recovery_inputs.jl) pairs each synthetic draw with its generating daily effects and weekly means. It matches the simulation identifier, location and both week dates. For these bundles, the [fitter](../scripts/m12_example_recovery.jl) receives only the panel of simulated observations and covariates. The comparison uses the fitted weeks even when the simulator supplies expectations for suppressed reports.

I counted peaks in **expected** cases per sentinel or PCR positivity, using the same exposures and [provisional rule](../src/outbreaks.jl) on both curves. Missing counts remain distinct from zero. Unconverged fits retain their location-years with blank errors. The [command guide](../scripts/README.md#comparing-known-and-estimated-climate-effects) describes the daily and weekly series, location-year errors and run record.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m12_panel_recovery.jl "$out/draws"
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m12_example_recovery.jl --panel "$out/draws/example-constant" "$out/fit" 1 2 all
julia --startup-file=no --project=environments/pilot-profile --threads=2 \
  scripts/m12_example_recovery.jl "$out/decreasing"
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

The package, fitting and documentation checks passed on Julia 1.13.5 in a disposable checkout. The [fitting suite](../test/pilot_training_profile.jl) ran all 27 new recovery checks, including both reporting patterns, a deliberately mislabelled draw, refusal of empirical inputs, an exact recovery, an unconverged fit and a missing week.

I inspected the weekly surveillance and daily log climate effects in all four locations for each model in both examples. Replacing `all` with `linear` and choosing a fresh output directory reproduced the linear results exactly in all three CSV files. To calculate cases per sentinel or PCR positivity from `weekly.csv`, divide the counts by the corresponding `denominator` in the draw's weekly table, matching location and week.

This handoff stops at the comparison code and examples. The formal simulation study and main fits await approval of the model description. I used no empirical case series or 2018–2019 outcomes.

Run: 2026-12-30 12:43

## Publication record

Starting commit `aa24cdbf166c41449378bbaa690db0016a2196bc`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-30-m10-regional-trials` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-30-m10-regional-trials?expand=1).

- Added `reports/2026-12-30_torkel_m12-panel-recovery.md`
- Edited `scripts/README.md`
- Edited `scripts/m12_example_recovery.jl`
- Added `scripts/m12_recovery_inputs.jl`
- Added `test/m12_panel_recovery.jl`
- Edited `test/pilot_training_profile.jl`
