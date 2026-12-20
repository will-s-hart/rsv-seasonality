# CDC-unflagged PCR screen after convergence

Empirical. Continuing the CDC-unflagged temporal linear-weather fit reduced its maximum absolute training gradient from `3.69e-4` to `2.89e-10`. The qualified fit still led the saved harmonics fit in all four locations on the same 52 complete 2017 weeks per location. Every per-location linear score changed by less than `3e-6` log units. This resolves the convergence limitation of the [earlier PCR screen sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/91c0f76ac26eebfb2776283231c3c7f89cce01d3/reports/2026-12-16_will_pilot_pcr_screen_sensitivity.md) and advances the screens item of the [M4 freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411).

| Location | Baseline linear gain | Original unflagged gain | Continued unflagged gain | Change in unflagged linear score |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +132.53 | +156.29 | +156.29 | +2.96e-6 |
| Okinawa | +5.94 | +6.50 | +6.50 | −1.09e-6 |
| HHS Region 1 | +48.76 | +39.90 | +39.90 | +2.33e-6 |
| HHS Region 5 | +21.91 | +7.41 | +7.41 | +9.81e-7 |

The gain is linear minus harmonic log predictive score. The continued unflagged comparison meets the gradient rule for both fits. Relative to baseline, the linear gain remains 8.86 log units smaller in Region 1 and 14.50 smaller in Region 5. The US PCR screen omitted two Region 1 and one Region 5 training weeks and retained the same 2017 keys and exposures as baseline. The result supports reporting this screen as a sensitivity of the temporal comparison under the proposed baseline primary screen. [Baseline temporal comparison](https://github.com/will-s-hart/rsv-seasonality/pull/432)

## Training-only continuation

The saved linear training state reconstructed the original objective and maximum gradient exactly. Its encoded Hessian was positive definite, with a smallest eigenvalue of 20.58. A Newton step changed the objective by `−9.09e-13` and met the gradient rule. The existing optimizer accepted that start with zero further iterations. Both the qualification and the choice of start used the 2013–2016 training objective and gradient. The unflagged harmonic fit was already qualified at `3.49e-7` and was scored with its saved parameters. No other fits were rerun.

The 208 harmonic weekly scores reproduced exactly. The largest change in any linear weekly score was `6.25e-7` log units. The result addresses local convergence of the saved temporal linear fit under the unflagged screen. It leaves the earlier multi-start search and the proposed freeze rules in place.

## Reproduction

Use Julia 1.12.6 with one Julia and one BLAS thread in a scratch checkout at [`1905e13`](https://github.com/will-s-hart/rsv-seasonality/commit/1905e135caa049adb7d7f01f7e7df7625a44ec34), the original screen-sensitivity source. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the pinned inputs and `UNFLAGGED_LINEAR` and `UNFLAGGED_HARMONIC` to the saved fit directories from the [original run](https://github.com/will-s-hart/rsv-seasonality/blob/91c0f76ac26eebfb2776283231c3c7f89cce01d3/reports/2026-12-16_will_pilot_pcr_screen_sensitivity.md#reproduce). The source linear `run.toml` SHA-256 is `987c00d6bcc3c138d467bff727b1fd8f041c53b175a1c74f8e0ab8bfb73010ea`, and the source `parameters.toml` SHA-256 is `9cfc8b78edde1cfa9f59c8cbec9ba17f74f9aa28f40555a85fd861f009209178`. Set `OUTPUT` to a fresh scratch directory.

<details>
<summary>Run the continuation and paired score</summary>

```sh
mkdir -p "$OUTPUT"
for role in training tuning; do
    python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
        --target none --purpose "$role" --screen unflagged > "$OUTPUT/$role.csv" || exit 1
done
cat > "$OUTPUT/continue.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_training_fit.jl"))
BLAS.set_num_threads(1)
started_at = now(UTC)

demography, training, weather, source, output = ARGS
record_path = joinpath(source, "run.toml")
parameters_path = joinpath(source, "parameters.toml")
record = TOML.parsefile(record_path)
parameters = TOML.parsefile(parameters_path)
@assert record["variant"] == "linear" && record["screen"] == "unflagged"
@assert record["training_only"] && record["japan_law"] == "nb2_offset"
@assert record["pcr_law"] == "beta_binomial" && record["locations"] == collect(IDS)
@assert record["history_max"] == HISTORY_MAX && record["training_observations_sha256"] == digest(training)
input = RetainedObservationFiles(demography, training, nothing)
observations = fit_observations(input, record["screen"], record["locations"])
panel, reference = build_pilot_panel(observations, Geo.read_weather(weather), record["lag_days"],
                                    record["locations"])
@assert record["weather_sha256"] == Geo.REGIONAL_SHA
@assert all(row -> record["demography_sha256"][row.id] == row.demography_sha256, panel)
panel = training_fit_panel(panel, record["variant"]; reference=reference.standardised)

z = copy(parameters["weights"])
nweights = length(z)
for row in panel
    p = parameters["locations"][row.id]
    history = p["daily_prehistory_fraction"]
    available = 1 - history * mean_delay(MODEL.recovery)
    local_parameters = [p["log_intercept"], p["opening_susceptible_fraction"] / available,
                        log(history), log(p["reporting_scale"])]
    append!(z, encode_local(local_parameters))
end
shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
concentration_bounds = log.(KAPPA_BOUNDS)
push!(z, unbound(log(parameters["japan_nb2_shape"]), shape_bounds...))
push!(z, unbound(log(parameters["pcr_concentration"]), concentration_bounds...))

function decode(x)
    locals = [decode_local(view(x, nweights + 4i - 3:nweights + 4i)) for i in eachindex(panel)]
    shape = exp(bounded(x[end - 1], shape_bounds...))
    concentration = exp(bounded(x[end], concentration_bounds...))
    return (; weights=x[1:nweights], locals, shape, concentration)
end
objective(x) = training_objective(panel, decode(x), true)

value = objective(z)
gradient = ForwardDiff.gradient(objective, z)
maximum_gradient = maximum(abs, gradient)
@assert isapprox(value, record["selected_fit"]["objective"]; atol=1e-8, rtol=0)
@assert isapprox(maximum_gradient, record["selected_fit"]["gradient_maximum"]; atol=1e-8, rtol=0)
hessian = Symmetric(ForwardDiff.hessian(objective, z))
curvature = eigvals(hessian)
@show value maximum_gradient extrema(curvature)

candidate = z
diagnostic = Dict{String,Any}(
    "source_run_sha256" => digest(record_path), "source_parameters_sha256" => digest(parameters_path),
    "reconstructed_objective" => value, "reconstructed_gradient_maximum" => maximum_gradient,
    "hessian_eigenvalue_minimum" => first(curvature), "hessian_eigenvalue_maximum" => last(curvature),
)
if first(curvature) > 0
    step = -(cholesky(hessian) \ gradient)
    trial = z + step
    trial_value = objective(trial)
    trial_gradient = maximum(abs, ForwardDiff.gradient(objective, trial))
    @show trial_value trial_gradient
    diagnostic["newton_objective"] = trial_value
    diagnostic["newton_gradient_maximum"] = trial_gradient
    diagnostic["newton_maximum_absolute_step"] = maximum(abs, step)
    if trial_value <= value + 1e-8 && trial_gradient < maximum_gradient
        candidate = trial
    end
end
fit, runs = fit_model(objective, decode, [candidate]; iterations=record["maximum_iterations"])
@show fit.gradient_maximum fit.iterations (-fit.score - value)
@assert -fit.score <= value + 1e-8
record["starts"] = record["run_configuration"]["starts"] = 1
delete!(record, "run_configuration_sha256")
record["started_at_utc"], record["finished_at_utc"] = started_at, now(UTC)
record["continuation"] = diagnostic
mkdir(output)
write_training_fit(output, panel, fit, runs, record)
@assert fit.gradient_maximum <= record["gradient_tolerance"]
JULIA

export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/continue.jl" "$PILOT_BUNDLE/demography" "$OUTPUT/training.csv" \
    "$REGIONAL_WEATHER" "$UNFLAGGED_LINEAR" "$OUTPUT/linear" &&
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations "$PILOT_BUNDLE/demography" \
    "$OUTPUT/training.csv" "$OUTPUT/tuning.csv" "$REGIONAL_WEATHER" \
    "$OUTPUT/scored" "$UNFLAGGED_HARMONIC" "$OUTPUT/linear"
```

</details>

The fit and scoring commands write their input pins, the continuation diagnostics and selected fit, and the matched weekly and location scores. To reproduce the table, subtract `no_climate` from `linear` in `tuning_log_score` for each location in the baseline, original unflagged and continued `locations.csv` files. Subtract the original unflagged linear totals from the continued totals for the final column. The three scorer run records pin the same tuning export and the weekly tables contain the same native keys.
