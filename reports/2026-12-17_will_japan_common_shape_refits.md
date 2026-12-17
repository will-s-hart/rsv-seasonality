# Hokkaido’s ranking after refitting at common NB2 shapes

Empirical. When both forecasts used the harmonic fit’s training-estimated NB2 shape, harmonics led linear weather in Hokkaido by 18.09 log units after refitting linear. Sharing that shape only at scoring had given harmonics an 8.13-log-unit lead. At the linear fit’s shape, refitting harmonics gave linear weather a 4.79-log-unit lead in Hokkaido, where the fixed-forecast comparison had favored harmonics by 3.27. With each model’s own trained shape, linear weather had led Hokkaido by 132.53 log units. [Fixed-forecast dispersion comparison](https://github.com/will-s-hart/rsv-seasonality/pull/451) · [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

## Empirical 2017 tuning scores

Both roles score the same 52 complete native weeks per location. The gain is linear minus harmonics. Positive values favor linear weather. The heading over each comparison names the Japan NB2 shape shared by both models. All US predictions retain the concentration estimated for that fit.

| Location | Harmonics at shape 8.698 | Linear at shape 8.698 | Gain | Harmonics at shape 3.719 | Linear at shape 3.719 | Gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −546.95 | −18.09 | −401.11 | −396.33 | +4.79 |
| Okinawa | −222.46 | −222.87 | −0.41 | −218.00 | −216.52 | +1.48 |
| HHS Region 1 | −264.11 | −214.53 | +49.58 | −253.60 | −215.35 | +38.25 |
| HHS Region 5 | −291.19 | −268.79 | +22.40 | −276.56 | −269.28 | +7.28 |

## Design and checks

The values 8.697809862578271 and 3.7188401909273883 come from the previously fitted all-location harmonic and linear models. The fit that supplied each shape is already stationary to the configured `1e-4` cutoff and is reused. The other fit holds that shape fixed during optimization, keeps the Japan sentinel-site offset, and fits its US beta-binomial concentration along with all original renewal and reporting parameters. The baseline screen, zero-day lag, `0.02` prehistory cap, seed `20261209` and 1,000-iteration initial budget come from the approved temporal recipes. The refits use eight starts for linear and 24 for harmonics. Only the isolated 2013–2016 training and 2017 tuning observations enter this diagnostic. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| Refit | Training log likelihood | Selected maximum gradient | US PCR concentration | Qualified seeded endpoints before final polish |
| --- | ---: | ---: | ---: | ---: |
| Linear at shape 8.698 | −3395.56 | `2.26e-07` | 82.674 | 0/8 |
| Harmonics at shape 3.719 | −3114.83 | `5.20e-05` | 150.630 | 13/24 |

At the original saved shapes, the fixed-shape parameterization reproduces both saved objectives within `2.3e-12` log units. Both parameterizations give identical ForwardDiff directional derivatives, and centered finite differences agree within `2.81e-6`. The scorer also reconstructs all four fitted training likelihoods and verifies identical paired week keys. The selected fits were obtained with the existing optimizer and its unmodified polish rules.

The two tested values represent a conditional comparison of the models’ forecasts under a shared Japan reporting dispersion. Both values were chosen from training only. The US scores describe the complete fitted models. The harmonic training objective has no Japan–US parameter sharing, so the US differences between its two fits reflect different optimizer endpoints. The linear weather coefficients are shared, so the Japan shape can also affect the US through those fitted coefficients. This is evidence about the interpretation of the Hokkaido ranking in this one tuning year. The work stops after two refits. The approved model-specific dispersion comparison remains the production score. [Approved score rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run in a disposable checkout at `dc56878d8f4010c2e818baf7aa85a4f566807b82` with Julia 1.12.6 and the pinned pilot-profile environment. Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs and `TRAINING` and `TUNING` to the isolated all-location baseline exports from #432. Set `SAVED_TEMPORAL` to the saved output containing `harmonic/` and `linear/`, and `OUTPUT` to a new output directory. Save the three fenced blocks below as the named scratch files in `OUTPUT`. This temporary patch removes one optimization coordinate and leaves the original site-offset likelihood and all other fitted parameters in place. [Fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Frozen recipe index](../configs/frozen/README.md)

```sh
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir "$OUTPUT"
# Save the three fenced blocks below before applying the patch.
git apply --unidiff-zero "$OUTPUT/fixed-shape.patch"

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/check.jl" "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$SAVED_TEMPORAL" \
    "$OUTPUT/objective-check.toml"

for role in linear harmonic; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
        "$OUTPUT/refit.jl" "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$SAVED_TEMPORAL" \
        "$OUTPUT/$role-refitted" "$role" || exit 1
done

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY" "$TRAINING" "$TUNING" \
    "$WEATHER" "$OUTPUT/harmonic-shape-scores" "$SAVED_TEMPORAL/harmonic" "$OUTPUT/linear-refitted"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY" "$TRAINING" "$TUNING" \
    "$WEATHER" "$OUTPUT/linear-shape-scores" "$OUTPUT/harmonic-refitted" "$SAVED_TEMPORAL/linear"

for shape in harmonic linear; do
    awk -F, 'NR > 1 && $1 == 1 { score[$6] = $10 }
             NR > 1 && $1 == 2 { printf "%s %.5f %.5f %+.5f\n", $6, score[$6], $10, $10 - score[$6] }' \
        "$OUTPUT/$shape-shape-scores/locations.csv"
done

git apply --unidiff-zero -R "$OUTPUT/fixed-shape.patch"
```

The fit records embed the fixed shape, source-input digests, objective and gradient for every start. The scorer reconstructs each fit’s original training likelihood and requires both fits to share identical tuning-week keys. The check re-encodes the original saved parameters including harmonic intercepts near the lower bound. At each original shape it compares the objective and a directional derivative for both parameterizations with no movement in the shape direction. The finite-difference check uses a centered step of `1e-6` from a point displaced by `1e-3` along the normalized alternating-sign direction.

<details>
<summary>fixed-shape.patch</summary>

```diff
diff --git a/scripts/pilot_training_fit.jl b/scripts/pilot_training_fit.jl
index 84b2aa5..bd7d329 100644
--- a/scripts/pilot_training_fit.jl
+++ b/scripts/pilot_training_fit.jl
@@ -121,0 +122,7 @@ end
+function decode_training_parameters(z, nweights, nlocations, beta, fit_shape, fixed_japan_shape)
+    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
+    shape = fit_shape ? exp(bounded(z[nweights + 4nlocations + 1], log.(JAPAN_SHAPE_BOUNDS)...)) : fixed_japan_shape
+    concentration = beta ? exp(bounded(z[end], log.(KAPPA_BOUNDS)...)) : nothing
+    return (; weights=z[1:nweights], locals, shape, concentration)
+end
+
@@ -123 +130 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-                                   l2_penalty=0, deviation_l2_penalty=0)
+                                   l2_penalty=0, deviation_l2_penalty=0, fixed_japan_shape=nothing)
@@ -127,0 +135,3 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
+    fixed_japan_shape === nothing || (offset && first(JAPAN_SHAPE_BOUNDS) <= fixed_japan_shape <= last(JAPAN_SHAPE_BOUNDS)) ||
+        throw(ArgumentError("fixed NB2 shape requires the Japan site offset and a shape within bounds"))
+    fit_shape = offset && fixed_japan_shape === nothing
@@ -130,6 +140 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-    function decode(z)
-        locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
-        shape = offset ? exp(bounded(z[nweights + 4nlocations + 1], shape_bounds...)) : nothing
-        concentration = beta ? exp(bounded(z[end], concentration_bounds...)) : nothing
-        return (; weights=z[1:nweights], locals, shape, concentration)
-    end
+    decode(z) = decode_training_parameters(z, nweights, nlocations, beta, fit_shape, fixed_japan_shape)
@@ -156 +161 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-        offset && push!(z, unbound(log((15.0, 5.0, 40.0)[mod1(i, 3)]), shape_bounds...))
+        fit_shape && push!(z, unbound(log((15.0, 5.0, 40.0)[mod1(i, 3)]), shape_bounds...))
@@ -219 +224 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                          configuration=nothing)
+                          configuration=nothing, fixed_japan_shape=nothing)
@@ -241 +246 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                                          l2_penalty=something(l2_penalty, 0),
+                                          fixed_japan_shape, l2_penalty=something(l2_penalty, 0),
@@ -270,0 +276 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
+    fixed_japan_shape !== nothing && (record["fixed_japan_shape"] = fixed_japan_shape)
@@ -274 +280 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                       "deviation_l2_penalty")
+                       "deviation_l2_penalty", "fixed_japan_shape")
```

</details>

<details>
<summary>refit.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function refit_at_common_shape(demography, training, weather, saved_fits, output, role)
    @assert role in ("harmonic", "linear")
    other_role = role == "harmonic" ? "linear" : "harmonic"
    original = read_pilot_tuning_fit(joinpath(saved_fits, role))
    other = read_pilot_tuning_fit(joinpath(saved_fits, other_role))
    recipe = original.fit_record
    @assert recipe["lag_days"] == 0 && recipe["history_max"] == 0.02
    @assert recipe["japan_law"] == "nb2_offset" && recipe["pcr_law"] == "beta_binomial"
    @assert recipe["locations"] == collect(IDS) && recipe["training_observations_sha256"] == digest(training)
    @assert recipe["seed"] == 20261209 && recipe["starts"] == (role == "harmonic" ? 24 : 8)
    inputs = RetainedObservationFiles(demography, training, nothing)
    shape = other.parameters["japan_nb2_shape"]
    run_training_fit(inputs, weather, output; variant=recipe["variant"], japan_law=recipe["japan_law"],
        pcr_law=recipe["pcr_law"], lag=recipe["lag_days"], locations=recipe["locations"],
        starts=recipe["starts"], iterations=recipe["maximum_iterations"], seed=recipe["seed"],
        screen=recipe["screen"], history_max=recipe["history_max"], fixed_japan_shape=shape)
end

BLAS.set_num_threads(1)
refit_at_common_shape(ARGS...)

```

</details>

<details>
<summary>check.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function check_at_saved_parameters(demography, training, weather, saved_fits, output)
    start_time = now(UTC)
    observations = RetainedObservationFiles(demography, training, nothing)
    inputs = fit_observations(observations, "baseline", collect(IDS))
    raw_panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, collect(IDS))
    diagnostics = Dict{String,Any}()
    for role in ("harmonic", "linear")
        recipe, parameters = read_pilot_tuning_fit(joinpath(saved_fits, role))
        @assert recipe["training_observations_sha256"] == digest(training)
        panel = training_fit_panel(raw_panel, recipe["variant"]; reference=reference.standardised)
        nweights = length(parameters["weights"])
        nloc = length(panel)
        encoded_locals = map(panel) do row
            local_param = parameters["locations"][row.id]
            history = local_param["daily_prehistory_fraction"]
            susceptible = local_param["opening_susceptible_fraction"] /
                          (1 - history * mean_delay(MODEL.recovery))
            physical = [local_param["log_intercept"], susceptible, log(history),
                        log(local_param["reporting_scale"])]
            fraction = (physical .- LOCAL_LOWER) ./ (LOCAL_UPPER .- LOCAL_LOWER)
            # Preserve the saved near-boundary intercepts rather than using the start clamp.
            [log(x) - log1p(-x) for x in fraction]
        end
        concentration = unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...)
        reduced = vcat(parameters["weights"], encoded_locals..., concentration)
        shape = parameters["japan_nb2_shape"]
        shape_coordinate = unbound(log(shape), log.(JAPAN_SHAPE_BOUNDS)...)
        decoded_full(z) = decode_training_parameters(vcat(z[1:end-1], shape_coordinate, z[end]),
                                                      nweights, nloc, true, true, nothing)
        decoded_fixed(z) = decode_training_parameters(z, nweights, nloc, true, false, shape)
        full_objective(z) = training_objective(panel, decoded_full(z), true)
        fixed_objective(z) = training_objective(panel, decoded_fixed(z), true)
        recorded = recipe["selected_fit"]["objective"]
        fixed_value, full_value = fixed_objective(reduced), full_objective(reduced)
        @show role fixed_value full_value recorded
        @assert isapprox(fixed_value, recorded; atol=1e-6, rtol=0)
        @assert isapprox(fixed_value, full_value; atol=1e-8, rtol=0)
        direction = [(-1.0)^i for i in eachindex(reduced)] / sqrt(length(reduced))
        nearby = reduced .+ 1e-3 .* direction
        fixed_path(t) = fixed_objective(nearby .+ t .* direction)
        full_path(t) = full_objective(nearby .+ t .* direction)
        fixed_derivative = ForwardDiff.derivative(fixed_path, 0.0)
        full_derivative = ForwardDiff.derivative(full_path, 0.0)
        step = 1e-6
        finite_difference = (fixed_path(step) - fixed_path(-step)) / (2step)
        @assert isapprox(fixed_derivative, full_derivative; atol=1e-7, rtol=0)
        @assert isapprox(fixed_derivative, finite_difference; atol=1e-3, rtol=0)
        diagnostics[role] = Dict("shape" => shape, "fixed_objective" => fixed_value,
            "free_objective" => full_value, "saved_objective" => recorded,
            "fixed_directional_derivative" => fixed_derivative, "free_directional_derivative" => full_derivative,
            "finite_difference" => finite_difference, "finite_difference_step" => step,
            "saved_run_sha256" => digest(joinpath(saved_fits, role, "run.toml")),
            "saved_parameters_sha256" => digest(joinpath(saved_fits, role, "parameters.toml")))
    end
    record = Dict{String,Any}("commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
        "training_observations_sha256" => digest(training), "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in raw_panel),
        "first_training_day" => string(first(Geo.REFERENCE)), "last_training_day" => string(last(Geo.REFERENCE)),
        "start_utc" => start_time, "end_utc" => now(UTC), "fits" => diagnostics)
    open(io -> TOML.print(io, record; sorted=true), output, "w")
    TOML.print(stdout, diagnostics; sorted=true)
end

BLAS.set_num_threads(1)
check_at_saved_parameters(ARGS...)

```

</details>
