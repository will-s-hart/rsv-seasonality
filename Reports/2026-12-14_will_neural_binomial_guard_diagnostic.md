# Neural binomial fit at the climate weight guard

The flagged four-unit shared neural binomial fit from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408) had free-coordinate derivatives as large as 1.26935 while the first temperature weight was within `5.31e-10` of its lower guard at −10. Fixing that weight at −10 and refitting the remaining coordinates from the saved solution reduced their maximum absolute derivative to `1.97e-7`. The full maximum remained 0.13666 on the fixed weight, so the result still fails the current M2 convergence criterion of `1e-4` on the full transformed-coordinate gradient. Torkel can use the comparison to assess a bound-aware optimization method.

## Empirical training and tuning diagnostic

The clean [shared-neural implementation](https://github.com/will-s-hart/rsv-seasonality/commit/c42ae3f) reproduced the saved 830-week objective to `2e-12`. Before refitting, the largest derivative was on unit 4's readout (−1.26935), followed by unit 2's readout (+1.15589) and unit 2's temperature weight (+0.81769). At −10 the guarded temperature weight's derivative was +0.0284642, agreeing with a second-order inward finite difference of +0.0284658. The downhill direction in that coordinate leaves the permitted range. An outward step of `1e-6` returned the objective guard penalty near `1e12`. Okinawa's fitted log intercept was also within `3.80e-12` of its upper bound at `log(6)`. Its derivative was −223.42 in the intercept coordinate and `−8.48e-10` in the logistic optimizer coordinate.

The single fixed-weight start reused the existing L-BFGS and selected-fit polishing sequence. The penalized training objective fell from 4320.26891 to 4319.44824. At the refit the fixed coordinate's derivative was positive, so moving inward would increase the objective to first order. All other transformed-coordinate derivatives had absolute values below `2e-7`. The Okinawa intercept remained at its upper bound to working precision.

| Location | Saved binomial 2017 log mass | Fixed-weight binomial 2017 log mass | Difference |
| --- | ---: | ---: | ---: |
| Hokkaido | −319.173 | −319.901 | −0.727 |
| Okinawa | −316.896 | −322.097 | −5.201 |
| HHS Region 1 | −1630.618 | −1625.368 | +5.250 |
| HHS Region 5 | −4118.053 | −4061.304 | +56.749 |

All comparisons use the same 52 complete tuning weeks per location. Both US binomial scores are far below the matched shared-neural beta-binomial scores of −226.39 and −271.84. The fixed-weight experiment provides local evidence about the gradient flag using the same model and likelihood. [M2 comparison](https://github.com/will-s-hart/rsv-seasonality/pull/410)

### Reproduce the one-start boundary diagnostic

Use the pinned Julia 1.12.6 environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the staged panel and daily weather. Set `BINOMIAL_16_FIT` to the saved sixteen-start fit directory from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408).

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile - "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$BINOMIAL_16_FIT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)
bundle, weather, source = ARGS
record = TOML.parsefile(joinpath(source, "run.toml"))
saved = TOML.parsefile(joinpath(source, "parameters.toml"))
locations = record["locations"]
panel, reference, _ = load_panel(bundle, weather, record["screen"], record["lag_days"]; locations)
width = record["hidden_units"]
panel = training_fit_panel(panel, record["variant"]; hidden_units=width, reference=reference.standardised)
weights = saved["weights"]
nweights = length(weights)
shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
inverse_bound(p, lo, hi) = (fraction = (p - lo) / (hi - lo); log(fraction / (1 - fraction)))
nuisance = map(locations) do location
    p = saved["locations"][location]
    history = p["daily_prehistory_fraction"]
    susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
    inverse_bound.([p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])],
                   LOCAL_LOWER, LOCAL_UPPER)
end
start = vcat(weights, nuisance..., inverse_bound(log(saved["japan_nb2_shape"]), shape_bounds...))
decode(z) = (; weights=z[1:nweights],
    locals=[decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in eachindex(locations)],
    shape=exp(bounded(z[end], shape_bounds...)), concentration=nothing)
objective(z) = training_objective(panel, decode(z), true; l2_penalty=record["l2_penalty"])
g = ForwardDiff.gradient(objective, start)
println((objective=objective(start), weight_one=g[1], free_max=maximum(abs, g[2:end])))
fixed_decode(z) = decode(vcat(-CLIMATE_GUARD, z))
fixed_objective(z) = objective(vcat(-CLIMATE_GUARD, z))
fit, _ = fit_model(fixed_objective, fixed_decode, [start[2:end]]; iterations=record["maximum_iterations"])
g = ForwardDiff.gradient(objective, vcat(-CLIMATE_GUARD, fit.z))
println((objective=-fit.score, weight_one=g[1], free_max=maximum(abs, g[2:end])))
local_fits = Dict(location => Dict("weights" => fit.weights, "log_intercept" => p[1],
    "opening_susceptible_fraction" => opening_susceptible_fraction(p),
    "daily_prehistory_fraction" => exp(p[3]), "reporting_scale" => exp(p[4]))
    for (location, p) in zip(locations, fit.locals))
refit_saved = Dict("weights" => fit.weights, "japan_nb2_shape" => fit.shape, "locations" => local_fits)
scorer = load_pilot_tuning_fit(bundle, weather, source)
known = tuning_score_rows(scorer.panel, scorer.parameters, record)
comparison = tuning_score_rows(scorer.panel, refit_saved, record)
for (a, b) in zip(known, comparison)
    println((location=b.location_id, weeks=length(b.tuning),
        gain=sum(w -> w.log_score, b.tuning) - sum(w -> w.log_score, a.tuning)))
end
JULIA
```
