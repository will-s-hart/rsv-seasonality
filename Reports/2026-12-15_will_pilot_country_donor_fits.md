# Country-retained fits for the pilot freeze

Linear weather had the higher 2017 score in all four donor locations. These empirical fits extend the [four single-location comparisons](2026-12-15_will_pilot_retained_fold_fits.md) to the two country-retained panels. They advance M4 by showing how well each proposed simple model fits the donor observations and scores the donor locations in 2017. The two target-country observation rules and the blind and calibrated fold eligibility remain for Will and Torkel to decide. The comparison ends with fixed-fit donor scores. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Empirical training and tuning

Fit annual and semiannual location-specific harmonics and zero-lag linear weather to the complete baseline 2013–2016 weeks. Use the proposed Japan NB2 sentinel-site offset and the US beta-binomial PCR law on the respective donor panels. Both variants use the same renewal backbone. Within each donor panel they use the same weather reference, based on the retained 2013–2016 weather. Each initial fit uses eight seeded starts with a 1,000-iteration budget per start.

| Donor location | Training weeks | Harmonic training log likelihood | Linear training log likelihood | Common 2017 weeks | Harmonic 2017 log score | Linear 2017 log score | Linear gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | −989.26 | −1034.40 | 52 | −552.62 | −462.79 | +89.83 |
| Okinawa | 207 | −720.89 | −790.79 | 52 | −222.95 | −211.00 | +11.95 |
| HHS Region 1 | 208 | −473.47 | −534.43 | 52 | −253.60 | −224.93 | +28.67 |
| HHS Region 5 | 208 | −885.89 | −916.35 | 52 | −276.56 | −270.95 | +5.62 |

The selected maximum absolute gradient passed the `1e-4` threshold for three of the four initial fits. The best-three spread is the largest minus the smallest objective among the three best starts before the final selected-fit polish.

| Retained donors | Model | Starts | Selected max gradient | Best-three objective spread |
| --- | --- | ---: | ---: | ---: |
| Japan | Harmonics | 8 | `2.81e-4` | 12.80 |
| Japan | Linear | 8 | `7.03e-10` | `2.02e-8` |
| US | Harmonics | 8 | `1.54e-7` | `4.92e-7` |
| US | Linear | 8 | `1.28e-6` | `3.63e-7` |
| Japan | Harmonics | 24 | `2.81e-4` | `1.62e-7` |

The 24-start Japan harmonic retry found four starts within `1e-5` of the best objective, compared with one of eight in the initial run. The selected training likelihood and gradient were identical. Repeating the comparison with the 24-start fit reproduced every weekly mass and both 2017 location totals byte for byte, so the score ranking stayed the same. The Japan harmonic candidate still needs a convergence disposition before use in production.

## Reproduction

Run in a checkout of `d0a7f67491b270aff58e80bcc202dfba2ff3057e` from [#414](https://github.com/will-s-hart/rsv-seasonality/pull/414) with the Julia 1.12.6 [pinned environment](../environments/pilot-profile/README.md). Set `PILOT_BUNDLE` to the [staged panel](../data/README.md#pilot-release-receipt-index), `REGIONAL_WEATHER` to the pinned regional daily weather CSV, and `OUTPUT` to a new directory. The staging command creates separate exports before running Julia. The training and tuning processes receive only their country-retained observation exports, retained demography, and outcome-free regional weather.

```bash
set -euo pipefail
for held in us japan; do
  case "$held" in
    us) locations=JP-01,JP-47 ;;
    japan) locations=hhs1,hhs5 ;;
  esac
  exports="$OUTPUT/observations/without-$held"
  results="$OUTPUT/results/without-$held"
  mkdir -p "$exports/demography"
  for role in training tuning; do
    python3 -B scripts/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
      --target "$held" --purpose "$role" --screen baseline > "$exports/$role.csv"
  done
  IFS=, read -r -a retained <<< "$locations"
  for location in "${retained[@]}"; do
    cp "$PILOT_BUNDLE/demography/$location.csv" \
      "$PILOT_BUNDLE/demography/$location.csv.toml" "$exports/demography/"
  done
  for variant in no_climate linear; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
      scripts/pilot_training_fit.jl --retained-observations \
      "$exports/demography" "$exports/training.csv" "$REGIONAL_WEATHER" \
      "$results/$variant" "$variant" nb2_offset beta_binomial 0 "$locations" 8 1000
  done
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations \
    "$exports/demography" "$exports/training.csv" "$exports/tuning.csv" "$REGIONAL_WEATHER" \
    "$results/tuning" "$results/no_climate" "$results/linear"
done
```

The fitting entry point checked population balance. The tuning scorer checked the exact training export digest, replayed the saved training likelihoods, and required matching 2017 native week keys for both model scores. The fit run records retain input digests, optimization settings and per-start diagnostics.

Repeat the Japan donor sensitivity with the same isolated exports after the loop above.

```bash
exports="$OUTPUT/observations/without-us"
results="$OUTPUT/results/without-us"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl --retained-observations \
  "$exports/demography" "$exports/training.csv" "$REGIONAL_WEATHER" \
  "$results/no_climate-24-starts" no_climate nb2_offset beta_binomial 0 JP-01,JP-47 24 1000
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$exports/demography" "$exports/training.csv" "$exports/tuning.csv" "$REGIONAL_WEATHER" \
  "$results/tuning-24-starts" "$results/no_climate-24-starts" "$results/linear"
```

## Japan harmonic gradient diagnostic

A single Newton step from the saved 24-start Japan harmonic parameters reduced the maximum absolute gradient from `2.80885e-4` to `3.38048e-10` on the training objective. The minimum Hessian eigenvalue was 24.13 and the largest coordinate change was `2.44e-8`. The reconstructed Float64 objective was `1710.1547490030785` before and after the step. The quadratic model predicted a decrease of `1.05e-12`, about 4.6 units in the last place at that objective. This result is consistent with an acceptance decision sensitive to objective roundoff. The standard fit's gradient flag remains the basis for fold eligibility.

The command uses the retained Japan training export and the saved harmonic fit from the sensitivity above. It reconstructs the bounded optimizer coordinates and evaluates the original objective with ForwardDiff.

```bash
julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
  "$exports/demography" "$exports/training.csv" "$REGIONAL_WEATHER" \
  "$results/no_climate-24-starts/parameters.toml" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_training_fit.jl"))
BLAS.set_num_threads(1)
demography, training_csv, weather, parameter_file = ARGS
locations = ["JP-01", "JP-47"]
inputs = fit_observations(RetainedObservationFiles(demography, training_csv, nothing),
                          "baseline", locations)
panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, locations)
panel = training_fit_panel(panel, "no_climate"; reference=reference.standardised)
parameters = TOML.parsefile(parameter_file)
z = copy(parameters["weights"])
nweights = length(z)
shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
for row in panel
    p = parameters["locations"][row.id]
    history = p["daily_prehistory_fraction"]
    available = 1 - history * mean_delay(MODEL.recovery)
    local_parameters = [p["log_intercept"], p["opening_susceptible_fraction"] / available,
                        log(history), log(p["reporting_scale"])]
    append!(z, encode_local(local_parameters))
end
push!(z, unbound(log(parameters["japan_nb2_shape"]), shape_bounds...))

function objective(x)
    locals = [decode_local(view(x, nweights + 4i - 3:nweights + 4i)) for i in eachindex(panel)]
    shape = exp(bounded(x[end], shape_bounds...))
    fit = (; weights=x[1:nweights], locals, shape, concentration=nothing)
    return training_objective(panel, fit, true)
end

gradient = ForwardDiff.gradient(objective, z)
hessian = Symmetric(ForwardDiff.hessian(objective, z))
step = -(cholesky(hessian) \ gradient)
candidate = z + step
@show objective(z) objective(candidate) eigmin(hessian)
@show maximum(abs, gradient) maximum(abs, ForwardDiff.gradient(objective, candidate))
@show maximum(abs, step) dot(gradient, step) + dot(step, hessian * step) / 2
JULIA
```
