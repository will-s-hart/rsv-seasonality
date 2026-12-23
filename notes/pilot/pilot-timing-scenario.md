# Calendar 2017 timing with historical and mean seasonal weather

[The timing scenario](../../scripts/pilot_timing_scenario.jl) reuses the two fixed linear arms from the [2017 weather comparison](../../reports/2026-12-18_will_temporal_weather_anomalies.md). It compares historical weather with each location’s unsmoothed mean temperature and specific humidity for the same month and day in 2013–2016. Both arms propagate continuously from the native opening date with the same fitted parameters, prehistory, daily demography and training weather scaling. Only the weather forcing changes from 1 January 2017. Each pair must have identical infection history and susceptible, infected and recovered pools entering that day. The weather means are computed in physical units for the support check and then transformed using the saved affine scaling.

The endpoints describe daily modeled infections, before reporting delays or aggregation. The median date is the first day by which half of the calendar year’s modeled infections have accrued. The peak date is the centre of the first seven-day window with the maximum mean daily infections. Full windows run from 1–7 January through 25–31 December. Near-peak dates are centres with means at least 99% of the maximum. The first and last such dates and their count show how broad or separated the near-peak days are. The band is descriptive and can contain gaps. A change in the largest of two similar peaks can move the reported peak date substantially. Both endpoints depend on the calendar window, which can split a season at either boundary. These are conditional model summaries. Observed diagnoses, PCR positivity and predictive log scores are separate quantities.

The daily flags indicate whether each arm’s temperature–humidity pair falls in a zero-origin, half-open 2 °C × 1 g/kg cell occupied by at least one 2013–2016 day at that location. A profile pair can fall in an empty cell even though its component averages use only training days. The trajectories include all days because the state carries forward, so later infections can reflect weather on earlier unsupported days. Occupancy alone says little about how precisely the response within a cell is estimated.

## Reproduce the synthetic comparison

```sh
julia --startup-file=no --project=environments/pilot-profile test/pilot_timing_scenario.jl
```

The fixed fixture uses an artificial weather sequence and fixed coefficients. The median is 1 November in the historical-weather arm and 17 September in the profile arm, a difference of +45 days. The centred seven-day peaks are 27 and 28 December, a difference of −1 day. Both near-peak bands reach 28 December, the latest eligible peak centre, and each arm has one day outside occupied local weather cells. The test also checks the identical-weather case, the common opening state, the placement of exact and near ties, and the equivalence to averaging in the fitted coordinates.

## Inputs for an empirical run

Include `scripts/pilot_timing_scenario.jl` in the pilot-profile environment and call `pilot_timing_scenario(id, series, demography, local_fit, centre, scale)` once for each pilot location. The empirical inputs are the [published zero-lag linear fit and weather pins](../../reports/2026-12-18_will_temporal_weather_anomalies.md#reproduction) and the demography identified in the fit record. The existing helpers `read_prediction_pinned` and `check_pilot_tuning_fit` check the saved files against their SHA-256 pins and [linear configuration](../../configs/frozen/linear-temporal.toml). Supply the location’s result from `Geo.read_weather` as `series`. Supply `.demo` from `pilot_daily_demography` for `Geo.opening(id):Day(1):Date(2017, 12, 31)`, with the demography digest checked against the fit record. The other inputs are `parameters["locations"][id]` and the fit record’s `weather_mean` and `weather_sd` vectors.

The call returns date-aligned infection and support vectors for both arms, their date summaries, and actual-minus-profile shifts in calendar days. The empirical input path still needs a replay with the pinned weather and a [run record](../../results/README.md).
