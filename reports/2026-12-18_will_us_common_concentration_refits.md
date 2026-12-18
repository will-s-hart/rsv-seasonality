# Common US PCR concentration after refitting

Empirical. Linear weather still led harmonics in both US regions on 52 complete 2017 weeks at either common beta-binomial concentration. At 175.474, its gains fell from +13.83 to +12.54 log units in Region 1 and from +16.45 to +11.95 in Region 5 after refitting. At 84.044, the gains fell from +15.14 to +10.97 and from +14.39 to +8.30. The original model-specific dispersion comparison gave +48.76 and +21.91. This advances the M4 observation-law and score decision by following the common-dispersion comparison through training. [Fixed-forecast comparison](https://github.com/will-s-hart/rsv-seasonality/pull/451) · [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## 2017 tuning scores

The score is summed over complete native weeks within location. Positive gains favor linear weather. The named concentration applies to both roles and both US regions within each comparison.

| Location | Harmonics at 175.474 | Linear at 175.474 | Linear gain | Harmonics at 84.044 | Linear at 84.044 | Linear gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −395.29 | +133.57 | −528.86 | −396.33 | +132.53 |
| Okinawa | −222.46 | −217.41 | +5.05 | −222.46 | −216.52 | +5.94 |
| HHS Region 1 | −264.11 | −251.57 | +12.54 | −226.32 | −215.35 | +10.97 |
| HHS Region 5 | −291.19 | −279.24 | +11.95 | −277.59 | −269.28 | +8.30 |

## Design and checks

The two concentrations come from the configured temporal fits, 175.47405256654557 for harmonics and 84.04402311493487 for linear weather. Each comparison reuses the fit that supplied the concentration and refits the other model at that value. Japan keeps the sentinel-site offset, with a fitted NB2 shape. The refits use the baseline screen, zero-day lag, 0.02 opening cap, seed 20261209, a 1,000-iteration budget, 24 starts for harmonics and eight for linear weather. The fitting and scoring used the same isolated 830 complete training weeks and 208 complete tuning weeks as #432. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

The seeded harmonic refit at 84.044 had a maximum gradient below `1e-4`, yet lost 8.83 training log-likelihood units relative to the feasible starting point obtained by applying that concentration to the saved harmonic fit. Starting the same optimizer at that point improved the seeded fit by 13.04 log units and lowered the maximum absolute gradient to `1.04e-8`. The linear seeded and warm objectives agreed within `2e-12`. Scoring uses the warm harmonic endpoint and the tied seeded linear endpoint. Each choice used training objectives and the gradient cutoff.

| Refit | Saved training log likelihood | Swapped concentration with saved means | Seeded refit | Gradient | Saved-point warm refit | Gradient |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linear at 175.474 | −3333.47 | −3374.78 | −3372.66 | `4.35e-06` | −3372.66 | `1.99e-06` |
| Harmonic at 84.044 | −3054.59 | −3085.15 | −3093.97 | `7.21e-05` | −3080.93 | `1.04e-08` |

The reduced parameterization reconstructed both saved, unpenalized objectives at their own concentrations. At the alternate concentrations, the maximum directional derivative difference between the reduced and unrestricted parameterizations was `6.6e-13`. Centered finite differences agreed within `2.3e-6`. The tuning scorer reconstructed the training likelihoods and matched every paired location and native-week key.

The Japan scores describe the full refits with each fit’s estimated NB2 shape. The harmonic coefficients and nuisance parameters are location-specific, so its Japan scores can move when optimization selects a different local optimum. The linear model shares its weather coefficients across the locations, allowing the US concentration constraint to affect the fitted Japan forecasts through those coefficients. This diagnostic stops at the two 2017 tuning comparisons under concentrations estimated on training data. The M4 production score uses the role-specific estimated concentrations. [M4 approval](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502)

## Reproduction

Run at `6e95e31518a4534535db093591b65af12aad0b23` in a disposable checkout with the pinned Julia 1.12.6 fitting environment. Set `DEMOGRAPHY` and `WEATHER` to the staged pilot predictors. Use the isolated 2013–2016 `TRAINING` and 2017 `TUNING` exports, and set `SAVED_TEMPORAL` to the saved temporal directory with `harmonic/` and `linear/` from #432. Save the four fenced files below in a new `OUTPUT` directory. [Isolated exports and saved-fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Temporal recipe index](../configs/frozen/README.md)

```sh
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
git apply --unidiff-zero "$OUTPUT/fixed-concentration.patch"

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  "$OUTPUT/check.jl" "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$SAVED_TEMPORAL" \
  "$OUTPUT/objective-check.toml"

for role in linear harmonic; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/refit.jl" "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$SAVED_TEMPORAL" \
    "$OUTPUT/$role-refitted" "$role" || exit 1
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/warm.jl" "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$SAVED_TEMPORAL/$role" \
    "$OUTPUT/$role-refitted" "$OUTPUT/$role-warm" || exit 1
done

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY" "$TRAINING" "$TUNING" \
  "$WEATHER" "$OUTPUT/harmonic-concentration-scores" "$SAVED_TEMPORAL/harmonic" "$OUTPUT/linear-refitted"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY" "$TRAINING" "$TUNING" \
  "$WEATHER" "$OUTPUT/linear-concentration-scores" "$OUTPUT/harmonic-warm" "$SAVED_TEMPORAL/linear"

for role in harmonic linear; do
  awk -F, 'NR > 1 && $1 == 1 { score[$6] = $10 }
           NR > 1 && $1 == 2 { printf "%s %d %.5f %.5f %+.5f\n", $6, $9, score[$6], $10, $10 - score[$6] }' \
    "$OUTPUT/$role-concentration-scores/locations.csv"
done

git apply --unidiff-zero -R "$OUTPUT/fixed-concentration.patch"
```

The per-fit run records include the fixed concentration, input digests, and objective and gradient for every start. The scoring records also identify both saved fit records and parameter digests.

<details>
<summary>fixed-concentration.patch</summary>

```diff
diff --git a/scripts/pilot_training_fit.jl b/scripts/pilot_training_fit.jl
index 84b2aa5..35222e2 100644
--- a/scripts/pilot_training_fit.jl
+++ b/scripts/pilot_training_fit.jl
@@ -121,0 +122,7 @@ end
+function decode_training_parameters(z, nweights, nlocations, offset, fit_concentration, fixed_concentration)
+    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
+    shape = offset ? exp(bounded(z[nweights + 4nlocations + 1], log.(JAPAN_SHAPE_BOUNDS)...)) : nothing
+    concentration = fit_concentration ? exp(bounded(z[end], log.(KAPPA_BOUNDS)...)) : fixed_concentration
+    return (; weights=z[1:nweights], locals, shape, concentration)
+end
+
@@ -123 +130 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-                                   l2_penalty=0, deviation_l2_penalty=0)
+                                   l2_penalty=0, deviation_l2_penalty=0, fixed_concentration=nothing)
@@ -127,0 +135,3 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
+    fixed_concentration === nothing || (beta && first(KAPPA_BOUNDS) <= fixed_concentration <= last(KAPPA_BOUNDS)) ||
+        throw(ArgumentError("fixed concentration requires beta-binomial PCR and a value within bounds"))
+    fit_concentration = beta && fixed_concentration === nothing
@@ -130,6 +140 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-    function decode(z)
-        locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
-        shape = offset ? exp(bounded(z[nweights + 4nlocations + 1], shape_bounds...)) : nothing
-        concentration = beta ? exp(bounded(z[end], concentration_bounds...)) : nothing
-        return (; weights=z[1:nweights], locals, shape, concentration)
-    end
+    decode(z) = decode_training_parameters(z, nweights, nlocations, offset, fit_concentration, fixed_concentration)
@@ -157 +162 @@ function unrestricted_training_fit(panel, japan_law, pcr_law; starts, iterations
-        beta && push!(z, unbound(log((350.0, 20.0, 5000.0)[mod1(i, 3)]), concentration_bounds...))
+        fit_concentration && push!(z, unbound(log((350.0, 20.0, 5000.0)[mod1(i, 3)]), concentration_bounds...))
@@ -219 +224 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                          configuration=nothing)
+                          configuration=nothing, fixed_concentration=nothing)
@@ -241 +246 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                                          l2_penalty=something(l2_penalty, 0),
+                                          fixed_concentration, l2_penalty=something(l2_penalty, 0),
@@ -270,0 +276 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
+    fixed_concentration !== nothing && (record["fixed_pcr_concentration"] = fixed_concentration)
@@ -274 +280 @@ function run_training_fit(observations, weather, output; variant, japan_law, pcr
-                       "deviation_l2_penalty")
+                       "deviation_l2_penalty", "fixed_pcr_concentration")
```

</details>

<details>
<summary>refit.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function refit_at_common_concentration(demography, training, weather, saved_fits, output, role)
    @assert role in ("harmonic", "linear")
    other_role = role == "harmonic" ? "linear" : "harmonic"
    recipe, _ = read_pilot_tuning_fit(joinpath(saved_fits, role))
    _, other = read_pilot_tuning_fit(joinpath(saved_fits, other_role))
    @assert recipe["lag_days"] == 0 && recipe["history_max"] == 0.02
    @assert recipe["japan_law"] == "nb2_offset" && recipe["pcr_law"] == "beta_binomial"
    @assert recipe["locations"] == collect(IDS) && recipe["training_observations_sha256"] == digest(training)
    @assert recipe["seed"] == 20261209 && recipe["starts"] == (role == "harmonic" ? 24 : 8)
    inputs = RetainedObservationFiles(demography, training, nothing)
    concentration = other["pcr_concentration"]
    return run_training_fit(inputs, weather, output; variant=recipe["variant"], japan_law=recipe["japan_law"],
        pcr_law=recipe["pcr_law"], lag=recipe["lag_days"], locations=recipe["locations"],
        starts=recipe["starts"], iterations=recipe["maximum_iterations"], seed=recipe["seed"],
        screen=recipe["screen"], history_max=recipe["history_max"], fixed_concentration=concentration)
end

BLAS.set_num_threads(1)
refit_at_common_concentration(ARGS...)
```

</details>

<details>
<summary>check.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function encode_saved_nuisance(panel, parameters)
    encoded_locals = map(panel) do row
        local_param = parameters["locations"][row.id]
        history = local_param["daily_prehistory_fraction"]
        susceptible = local_param["opening_susceptible_fraction"] /
                      (1 - history * mean_delay(MODEL.recovery))
        physical = [local_param["log_intercept"], susceptible, log(history),
                    log(local_param["reporting_scale"])]
        fraction = (physical .- LOCAL_LOWER) ./ (LOCAL_UPPER .- LOCAL_LOWER)
        # Keep the original near-boundary parameters without the optimizer's start clamp.
        [log(x) - log1p(-x) for x in fraction]
    end
    shape = unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...)
    return vcat(parameters["weights"], encoded_locals..., shape)
end

function check_constrained_objective(demography, training, weather, saved_fits, output)
    started_at = now(UTC)
    observations = RetainedObservationFiles(demography, training, nothing)
    inputs = fit_observations(observations, "baseline", collect(IDS))
    raw_panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, collect(IDS))
    diagnostics = Dict{String,Any}()
    for (role, other_role) in (("harmonic", "linear"), ("linear", "harmonic"))
        recipe, parameters = read_pilot_tuning_fit(joinpath(saved_fits, role))
        _, other_parameters = read_pilot_tuning_fit(joinpath(saved_fits, other_role))
        @assert recipe["training_observations_sha256"] == digest(training)
        panel = training_fit_panel(raw_panel, recipe["variant"]; reference=reference.standardised)
        nweights = length(parameters["weights"])
        nlocations = length(panel)
        reduced = encode_saved_nuisance(panel, parameters)
        concentration = parameters["pcr_concentration"]
        alternate = other_parameters["pcr_concentration"]
        coordinate(kappa) = unbound(log(kappa), log.(KAPPA_BOUNDS)...)
        fixed(z, kappa) = training_objective(
            panel, decode_training_parameters(z, nweights, nlocations, true, false, kappa), true)
        unrestricted(z, kappa) = training_objective(
            panel, decode_training_parameters(vcat(z, coordinate(kappa)), nweights, nlocations, true, true, nothing), true)
        saved_objective = recipe["selected_fit"]["objective"]
        fixed_value = fixed(reduced, concentration)
        @assert isapprox(fixed_value, saved_objective; atol=1e-6, rtol=0)
        @assert isapprox(fixed_value, unrestricted(reduced, concentration); atol=1e-8, rtol=0)

        direction = [(-1.0)^i for i in eachindex(reduced)] / sqrt(length(reduced))
        nearby = reduced .+ 1e-3 .* direction
        fixed_path(t) = fixed(nearby .+ t .* direction, alternate)
        unrestricted_path(t) = unrestricted(nearby .+ t .* direction, alternate)
        derivative = ForwardDiff.derivative(fixed_path, 0.0)
        unrestricted_derivative = ForwardDiff.derivative(unrestricted_path, 0.0)
        step = 1e-6
        finite_difference = (fixed_path(step) - fixed_path(-step)) / (2step)
        @assert isapprox(derivative, unrestricted_derivative; atol=1e-7, rtol=0)
        @assert isapprox(derivative, finite_difference; atol=1e-3, rtol=0)
        diagnostics[role] = Dict("original_concentration" => concentration, "alternate_concentration" => alternate,
            "saved_objective" => saved_objective, "reconstructed_objective" => fixed_value,
            "alternate_concentration_saved_means_objective" => fixed(reduced, alternate),
            "fixed_directional_derivative" => derivative, "unrestricted_directional_derivative" => unrestricted_derivative,
            "finite_difference" => finite_difference, "finite_difference_step" => step,
            "source_run_sha256" => digest(joinpath(saved_fits, role, "run.toml")),
            "source_parameters_sha256" => digest(joinpath(saved_fits, role, "parameters.toml")))
    end
    record = Dict{String,Any}("commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
        "synthetic" => false, "training_observations_sha256" => digest(training), "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in raw_panel),
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC), "fits" => diagnostics)
    open(io -> TOML.print(io, record; sorted=true), output, "w")
    TOML.print(stdout, diagnostics; sorted=true)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    check_constrained_objective(ARGS...)
end
```

</details>

<details>
<summary>warm.jl</summary>

```julia
include(joinpath(@__DIR__, "check.jl"))

function warm_refit(demography, training, weather, saved_fit, seeded_fit, output)
    started_at = now(UTC)
    record, seeded = read_pilot_tuning_fit(seeded_fit)
    saved_record, saved = read_pilot_tuning_fit(saved_fit)
    @assert record["variant"] == saved_record["variant"]
    @assert record["training_observations_sha256"] == saved_record["training_observations_sha256"] == digest(training)
    concentration = record["fixed_pcr_concentration"]
    @assert concentration == seeded["pcr_concentration"] != saved["pcr_concentration"]
    inputs = fit_observations(RetainedObservationFiles(demography, training, nothing), record["screen"], record["locations"])
    raw_panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), record["lag_days"], record["locations"])
    panel = training_fit_panel(raw_panel, record["variant"]; reference=reference.standardised)
    nweights, nlocations = length(saved["weights"]), length(panel)
    decode(z) = decode_training_parameters(z, nweights, nlocations, true, false, concentration)
    objective(z) = training_objective(panel, decode(z), true)
    point = encode_saved_nuisance(panel, saved)
    feasible = objective(point)
    fit, runs = fit_model(objective, decode, [point]; iterations=record["maximum_iterations"])
    @assert -fit.score <= feasible + 1e-7
    record["starts"] = 1
    record["started_at_utc"] = started_at
    record["finished_at_utc"] = now(UTC)
    record["warm_start_objective"] = feasible
    record["warm_start_fit_sha256"] = digest(joinpath(saved_fit, "run.toml"))
    record["warm_start_parameters_sha256"] = digest(joinpath(saved_fit, "parameters.toml"))
    record["run_configuration"]["starts"] = 1
    record["run_configuration"]["warm_start_parameters_sha256"] = record["warm_start_parameters_sha256"]
    mkdir(output)
    return write_training_fit(output, panel, fit, runs, record)
end

BLAS.set_num_threads(1)
warm_refit(ARGS...)
```

</details>
