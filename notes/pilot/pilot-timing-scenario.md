# Calendar 2017 timing with historical and mean seasonal weather

[The timing scenario](../../scripts/pilot_timing_scenario.jl) reuses the two fixed linear arms from the [2017 weather comparison](../../reports/2026-12-18_will_temporal_weather_anomalies.md). It compares historical weather with each location’s unsmoothed mean temperature and specific humidity for the same month and day in 2013–2016. Both arms propagate continuously from the native opening date with the same fitted parameters, prehistory, daily demography and training weather scaling. Only the weather forcing changes from 1 January 2017. Each pair must have identical infection history and susceptible, infected and recovered pools entering that day. The weather means are computed in physical units for the support check and then transformed using the saved affine scaling.

The endpoints describe daily modeled infections, before reporting delays or aggregation. The median date is the first day by which half of the calendar year’s modeled infections have accrued. The peak date is the centre of the first seven-day window with the maximum mean daily infections. Full windows run from 1–7 January through 25–31 December. Near-peak dates are centres with means at least 99% of the maximum. The first and last such dates and their count show how broad or separated the near-peak days are. The band is descriptive and can contain gaps. A change in the largest of two similar peaks can move the reported peak date substantially. Both endpoints depend on the calendar window, which can split a season at either boundary. These are conditional model summaries. Observed diagnoses, PCR positivity and predictive log scores are separate quantities.

The daily flags indicate whether each arm’s temperature–humidity pair falls in a zero-origin, half-open 2 °C × 1 g/kg cell occupied by at least one 2013–2016 day at that location. A profile pair can fall in an empty cell even though its component averages use only training days. The trajectories include all days because the state carries forward, so later infections can reflect weather on earlier unsupported days. Occupancy alone says little about how precisely the response within a cell is estimated.

## Reproduce the synthetic comparison

```sh
julia --startup-file=no --project=environments/pilot-profile test/pilot_timing_scenario.jl
```

The fixed fixture uses an artificial weather sequence and fixed coefficients. The median is 1 November in the historical-weather arm and 17 September in the profile arm, a difference of +45 days. The centred seven-day peaks are 27 and 28 December, a difference of −1 day. Both near-peak bands reach 28 December, the latest eligible peak centre, and each arm has one day outside occupied local weather cells. The test also checks the identical-weather case, the common opening state, the placement of exact and near ties, and the equivalence to averaging in the fitted coordinates.

## Reproduce the empirical comparison

Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily demography directory (including the four TOML receipts) and regional weather CSV. Set `OUTPUT` to a new run directory.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_timing_scenario.jl "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$OUTPUT"
```

The command reads the committed temporal linear fit, checking its record and parameter digests against the published primary pins in the [seasonal-profile configuration](../../configs/m5/seasonal-profile-linear-temporal.toml) and its settings against the [linear configuration](../../configs/frozen/linear-temporal.toml). It checks the weather and all four demography inputs against the fit record and runs the paired scenario once per location. The command takes only weather and demography inputs and outputs model infections for calendar 2017.

The run directory contains `timing.csv` with the arm summaries and paired date shifts, `daily.csv` with the aligned model infections and local weather support flags, and the [run record](../../results/README.md) with the input and output digests.
