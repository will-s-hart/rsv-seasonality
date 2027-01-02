# Local and shared climate effects for Figure 2

Compare the qualified temperature and humidity networks fitted to the same
2013–2017 surveillance. Make the comparison both with and without the
change in Japan's transmission baseline. The comparison uses each model's
reporting parameters and dispersions. It sums the weekly log probabilities
of the observed counts, including normalising terms, on the original
Monday–Sunday weeks in Japan and Sunday–Saturday weeks in the US.

This gives two checks for a climate response that differs by location.
The local network's likelihood gain must be positive and greater than the
fifth-largest of 100 gains from independent simulations with the same
fitting settings and training panel. In at least one transition between the three common
weather conditions, the ratio of the largest to the smallest local
transmission multiplier change must reach 1.10. The transition needs
weather that occurred at both endpoints in at least two locations.
These checks describe the comparison for the full panel. Each location's
contrast is descriptive. Interpretation awaits the simulation study,
including the runs with reporting levels that differ between locations.

## Export

After Methods approval, use the original fitting bundle and its reference
weather summary from [the simulation weather command](../scripts/m12_simulation_weather.jl).
Run the [simulation comparison exporter](../scripts/m12_local_response_export.jl)
on the separate `shared` and `japan_baseline_change` calibration batches.
Pass the two resulting directories as `calibrations`. The comparison
checks the settings, reference weather and training-panel identity
against the export records. The identity covers the retained locations,
native weeks, observation eligibility, weekly sentinel sites or PCR
tests, and daily population and births used by the renewal model.
Simulated counts may differ across draws. Every usable calibration draw
must supply the same identity from its saved batch inputs. Regenerate
earlier exports from the saved batches with the same command to record
this identity. A missing or mismatched identity leaves the cutoff and
calibrated decision blank and preserves the available likelihood gains.

Run the following in Julia with the `environments/pilot-profile` project.
For each configuration, supply the selected point fits as `(; problem,
result)`, where `problem` is built with `LocalComparison.m10_problem` and `result` is the selected
`LocalComparison.m10_fit` result. Construct the original panel with
`LocalComparison.m10_inputs(LocalComparison.available_locations(bundle)).panel`,
where `bundle` comes from `LocalComparison.read_m9_bundle(bundle_dir)`. Use
the two fits' corresponding selected smoothing strengths. Pass
`missing` for an unavailable fit. For a saved qualified point fit,
rebuild the original regional problem, recover `fit` with
`problem.decode(record["coordinates"])` and use its saved qualification
diagnostics. The result requires `fit`, `diagnostics` with the Boolean
`"converged"` flag, and `waning` from
`LocalComparison.fitted_waning(fit, problem.settings.waning)`.

```julia
include("scripts/m13_local_climate_comparison.jl")
const LocalComparison = M13LocalClimateComparison

fits = Dict(
    "shared" => (;
        settings=LocalComparison.fit_settings(shared_strength, local_strength),
        shared=shared_fit, varying=local_fit),
    "japan_baseline_change" => (;
        settings=LocalComparison.fit_settings(shared_change_strength, local_change_strength;
                                              japan_baseline_change=true),
        shared=shared_change_fit, varying=local_change_fit),
)
calibrations = Dict("shared" => calibration_dir,
                    "japan_baseline_change" => change_calibration_dir)
LocalComparison.write_local_climate_comparison(
    output_dir, bundle_dir, weather_dir, fits, calibrations)
```

Use the pooled smoothing strengths in each configuration. The
`fit_settings` defaults describe four units, estimated immunity, eight
seeded starts and 500 initial iterations. The local search also starts
from the shared solution with zero location inputs and uses the same
refinement and qualification as the calibration fits. Record any
differences from the defaults in the settings. An omitted calibration
entry leaves its cutoff blank.

| File | Contents |
| --- | --- |
| `fit_gains.csv` | Joint likelihoods and local-minus-shared gain, fit statuses, the matched calibration cutoff and usable replicate count, and the outcome of each check |
| `country_scores.csv` | Native, eligible, unavailable and paired week counts, with separate likelihoods and gains for Japan and the US when pairing is complete |
| `native_weeks.csv` | Observation availability, pairing and week-specific log probabilities, including gaps in surveillance |
| `weather_contrasts.csv` | Coverage at both endpoints and changes in log transmission from the two fitted models by transition and location |
| `weather_transitions.csv` | Numbers of locations with support or unknown support, and the range of changes from the location-specific curves |
| `run.toml` | Input, training-panel, weather and calibration digests, fitting settings and the original date window |

The climate effect is evaluated at the same physical temperature and
humidity in both fits. Each reference needs weather within a quarter of a
training standard deviation on each coordinate for at least seven
equivalent days in three years. Days in HHS regions count by member-state
population share. Missing weather or fitted effects leave gaps. Blank
cutoffs distinguish missing exports, unavailable metadata, mismatches and
incomplete calibration. A comparison with an unavailable check remains
unresolved even if the other check has a result.

The focused test uses simulated surveillance with constructed endpoints
and calibration likelihoods.

```sh
julia --startup-file=no --project=environments/pilot-profile test/m13_local_climate_comparison.jl
```
