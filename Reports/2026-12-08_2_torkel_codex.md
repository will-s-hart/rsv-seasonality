# Which weather days identify the climate readout in each pilot fold?

8 December 2026 · Source commit `6ea89b4bae620091f10eabdd28700e6e1c1e6313` · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7506706276)

**For a single fixed lag, each Hokkaido or Okinawa fit has 1,456 predictor dates through its last training week. Each US region has 1,463.** A seven-day lag shifts both ends of the weather window back seven days. Combining both windows would add seven rows per location and could change the weakest direction. The new Julia command constructs the design for the lag supplied by the caller. It covers the all-location baseline, four single-location holdouts and both country holdouts, using the same retained weeks for the shared, mixed and separate climate readouts. [Julia diagnostic](../scripts/pilot_weather_directions.jl) · [Earlier inventory and maximum-lag calendar](https://github.com/will-s-hart/rsv-seasonality/blob/ad98e39/Reports/2026-12-08_torkel_codex.md)

| Per retained location | Complete native training weeks | Predictor dates at lag 0, inclusive | Predictor dates at lag 7, inclusive |
| --- | ---: | --- | --- |
| Hokkaido or Okinawa | 207 | 31 Dec 2012–25 Dec 2016 | 24 Dec 2012–18 Dec 2016 |
| HHS Region 1 or 5 | 208 | 30 Dec 2012–31 Dec 2016 | 23 Dec 2012–24 Dec 2016 |

I checked these counts by enumerating complete local weeks from the booked native starts. Each design includes the opening crossing because the daily state advances through it. The first scored weeks begin on 7 January 2013 in Japan and 6 January in the US. The scaling reference stays fixed at the 1,461 dates from 1 January 2013 to 31 December 2016 in each retained location. With four, three or two retained locations, each reference date therefore has weight 1/5,844, 1/4,383 or 1/2,922 respectively. Region 5 supplies one resident-weighted pair per local date. These are baseline calendar counts before additional observation screens. [Native weeks and observation masks](../notes/pilot/pilot-geographic-holdouts.md#observation-screen-support-by-fold) · [Scaling rule](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

## Reproducing the diagnostic

Set `REGIONAL_WEATHER` to the verified four-location regional CSV. Run from the repository root with a new output directory for each lag.

```sh
julia --startup-file=no --project=. scripts/pilot_weather_directions.jl "$REGIONAL_WEATHER" results/weather-directions-lag0 0
julia --startup-file=no --project=. scripts/pilot_weather_directions.jl "$REGIONAL_WEATHER" results/weather-directions-lag7 7
```

The command checks the published SHA-256 before parsing the CSV. It uses the existing fixed features of standardised temperature and specific humidity. It removes each retained location’s mean from each feature so that a free transmission intercept can absorb a constant offset. Each remaining predictor day contributes one equally weighted row to the singular-value decomposition. [Feature definitions and design matrices](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)

- `weeks.csv` gives each retained native training interval by fold and location for reconciliation with the observation receipt.
- `support.csv` gives the fold means and population standard deviations, reference weight per location-date, and inclusive predictor dates and row count per location.
- `directions.csv` gives every singular value and right singular vector in descending singular-value order, with named coefficients, numerical rank and its tolerance. In a country holdout the absent country contributes one zero column to the mixed design and two to the separate design. Even perfectly varied donor weather therefore gives rank at most two in each. Inspect the weakest retained contrast separately from those structural zeros. Tied singular values identify a subspace whose basis may vary across implementations.
- `run.toml` records the input and script digests, Julia version and fixed lag.

**Evidence and blocker.** The starting manifest still records the short pilot as `pilot_verified`. Will’s inventory in PR #147 records the completed continuous delivery, including the 10,248-row regional file with SHA-256 `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`. The regional CSV is absent from this snapshot. This filesystem-only run could check the calendar but could neither execute Julia nor estimate empirical singular values. The added synthetic fixture covers a known null direction, scaling with the target absent, exact lagged dates and the full-rank two-country case. Its Julia execution remains pending. [Starting manifest](../data/analysis-inputs.toml) · [Verified regional inventory](https://github.com/will-s-hart/rsv-seasonality/blob/a48904f2ae4ded09189d24dc03dbace9521b6fe4/data/analysis-inputs.toml) · [Synthetic fixture](../test/pilot_weather_directions.jl)

**Next action.** Torkel can run the project setup check, test suite and both lag commands on a runner holding the pinned CSV. Will can match the exported native keys to the baseline retained-training masks. Torkel can then report the measured spectra and target-to-training weather distances by fold. The weekly likelihood profiles still require agreed observation, opening-state and immunity settings. The joint freeze precedes empirical scoring. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `6ea89b4bae620091f10eabdd28700e6e1c1e6313`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-08-fixed-lag-weather-identifiability` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-08-fixed-lag-weather-identifiability?expand=1).

- Added `Reports/2026-12-08_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Added `scripts/pilot_weather_directions.jl`
- Added `test/pilot_weather_directions.jl`
- Edited `test/runtests.jl`
