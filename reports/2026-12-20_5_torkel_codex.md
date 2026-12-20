**Ready for review**

# Map the country-mixed neural response at the same weather in Japan and the US

The [new Julia command](../scripts/pilot_mixed_weather_map.jl) maps both climate multipliers and their ratio on observed training weather. A fourth panel shows how many location-days support the comparison. Cells occupied by only one country show coverage alone.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Climate response surfaces with support maps · Base `main` at `4911190f620d912235d179687a93bc013e7a9216`. This uses the [#410 mixed readout](https://github.com/will-s-hart/rsv-seasonality/pull/410) and the same 2 °C by 1 g/kg cells as [#535](https://github.com/will-s-hart/rsv-seasonality/pull/535). It complements the [shared-curve export](https://github.com/will-s-hart/rsv-seasonality/pull/536) and runs independently of both branches.

**Why pair the weather?** Even within one cell, countries can sample different parts of a steep curve. The [calculation](../src/climate_response.jl) evaluates both curves at each observed weather pair, then gives the Japanese and US weather samples equal weight. Both curves use the same [observed reference point](../scripts/README.md#reading-the-maps), selected from training weather alone.

| Synthetic arithmetic check, Japan minus US | Log units |
| --- | ---: |
| Each curve on its own country's weather | −0.90 |
| Both curves on identical weather | +0.10 |
| Contribution from the different weather samples | −1.00 |

The [fixture](../test/climate_pooling.jl) uses three points where the Japanese curve is higher throughout. The [full calendar test](../test/pilot_mixed_weather_map.jl) separately uses constructed weights and 5,844 synthetic location-days. Two of four occupied cells support both curves. Setting the country deviations to zero removes the paired difference even when the weather samples differ. These checks use no surveillance outcomes. The work stops at the map and does not refit the model.

**Next action.** The saved fit and regional weather CSV were unavailable here. Anyone with the [four-unit mixed fit](2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table) (common L2 0.1, deviation L2 0.4, lag zero) can run the command below with its `run.toml` and `parameters.toml` and the [pinned regional CSV](../data/analysis-inputs.toml). It uses daily temperature in °C and specific humidity in g/kg for Hokkaido, Okinawa and HHS Regions 1 and 5 in 2013–2016. No surveillance export is needed. Shared cells describe coverage. Whether weekly observations distinguish the curves remains a [profile question](https://github.com/will-s-hart/rsv-seasonality/issues/65).

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_mixed_weather_map.jl \
  "$MIXED_FIT_DIRECTORY" "$REGIONAL_WEATHER" results/pilot_mixed_weather_map/"$RUN_ID"
```

**Checks.** In a disposable Git copy, `make check` and `make test-profile` passed on Julia 1.13.5 with the Julia 1.12.6 fitting manifest. The 51 new assertions include finite differences for the paired contrast and the neural weights. I rendered and inspected the SVG on constructed weather. The documentation and whitespace checks passed.

```sh
make check
make test-profile
make docs PYTHON="python3 -B"
git diff --cached --check
```

Run: 2026-12-20 17:22

## Publication record

Starting commit `4911190f620d912235d179687a93bc013e7a9216`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-20-m6-mixed-weather-contrast` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-20-m6-mixed-weather-contrast?expand=1).

- Added `reports/2026-12-20_5_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_mixed_weather_map.jl`
- Added `scripts/pilot_mixed_weather_svg.jl`
- Edited `src/RSVSeasonality.jl`
- Edited `src/climate_response.jl`
- Edited `test/climate_pooling.jl`
- Added `test/pilot_mixed_weather_map.jl`
- Edited `test/pilot_tuning_score.jl`
