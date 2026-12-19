# 2017 US PCR scores at late-training concentrations

On the 52 complete 2017 tuning weeks in each US region, linear weather led by +28.93 log units in Region 1 and +14.61 in Region 5 when each saved model used its own late-2016 PCR concentration. The gains with the original constant concentrations were +48.76 and +21.91. At either common late-2016 concentration, gains ranged from +14.21 to +15.47 in Region 1 and +14.33 to +14.93 in Region 5. This empirical sensitivity informs the score interpretation in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Configured fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

## Training estimates

Fit one beta-binomial concentration to PCR positives in the two US locations, with each native week's test denominator and fitted positivity fixed. Use the first native week starting on or after 1 July 2016 as the cutoff, matching the synthetic variance sensitivity. There are 182 earlier and 26 later complete weeks per region in training. The separate concentration estimates are conditional on each model's saved mean trajectory. [Synthetic cutoff and design](https://github.com/will-s-hart/rsv-seasonality/pull/488)

| Fixed mean trajectory | Full training concentration | Early training concentration | Late training concentration | Training log-likelihood gain from split |
| --- | ---: | ---: | ---: | ---: |
| Harmonics | 175.47 | 195.45 | 117.63 | +2.51 |
| Linear weather | 84.04 | 85.40 | 76.25 | +0.11 |

The fitted concentration fell more with the harmonic mean trajectory. The synthetic shift from 175.47 to 84.04 is larger than the corresponding estimated drop for either fixed trajectory. The split describes residual dispersion at one cutoff. Serial dependence and remaining mean error can affect those estimates.

## 2017 scores

All comparisons keep predicted positivity, native week keys and test counts fixed. The model-specific late row applies each model's late-training concentration. The common rows apply the named model's late concentration to both forecasts.

| Concentration rule | Region 1 harmonic | Region 1 linear | Region 1 gain | Region 5 harmonic | Region 5 linear | Region 5 gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved model-specific | −264.11 | −215.35 | +48.76 | −291.19 | −269.28 | +21.91 |
| Late model-specific | −241.76 | −212.83 | +28.93 | −284.41 | −269.81 | +14.61 |
| Late harmonic, common | −241.76 | −227.55 | +14.21 | −284.41 | −269.48 | +14.93 |
| Late linear, common | −228.30 | −212.83 | +15.47 | −284.13 | −269.81 | +14.33 |

The late-training comparison stops at one cutoff and these two fixed fitted mean trajectories. The concentration search uses only 2013–2016 observations, and the score uses only complete 2017 tuning weeks. All gains remain above the descriptive 6.14-log-unit benchmark. [Benchmark and approved comparison](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.7 and the pinned profile environment. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV` and `REGIONAL_WEATHER` to the staged temporal-fold inputs, `HARMONIC_FIT` and `LINEAR_FIT` to the configured #432 temporal fits, and `OUTPUT` to a new output directory. The score arrays preserve the reported native-week order. The command writes the score table and a run record with both fit pins, the concentration estimates, the likelihood gain and the interval counts. [Fit reproduction and input pins](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Fit the concentration and score the fixed trajectories</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1
recipe=$(mktemp)
trap 'rm -f "$recipe"' EXIT
cat > "$recipe" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function estimate_concentration(rows)
    score(log_concentration) = sum(
        row -> observation_loglikelihood(row.observation,
            BetaBinomialPositivity(row.p, exp(log_concentration))), rows)
    grid = range(log(0.05), log(1e6); length=121)
    index = argmax(score.(grid))
    @assert 1 < index < length(grid)
    result = Optim.optimize(x -> -score(x), grid[index - 1], grid[index + 1],
                            Optim.Brent(); rel_tol=1e-9, abs_tol=1e-9)
    @assert Optim.converged(result)
    return Dict("concentration" => exp(Optim.minimizer(result)),
                "log_mass" => -Optim.minimum(result))
end

function profile_saved_fit(observations, weather, directory, variant, cutoff)
    (; panel, parameters, fit_record, observation_digests) =
        load_pilot_tuning_fit(observations, weather, directory)
    @assert fit_record["variant"] == variant && fit_record["lag_days"] == 0
    @assert fit_record["pcr_law"] == "beta_binomial" && fit_record["screen"] == "baseline"
    @assert fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
    saved = parameters["pcr_concentration"]
    rows = NamedTuple[]
    for location in panel
        location.id in ("hhs1", "hhs5") || continue
        prediction = fixed_fit_predictions(location, parameters, fit_record)
        @assert population_balance_error(prediction.trajectory, location.demo) < 1e-10
        for (interval, observation, mean) in zip(location.rows, location.observations, prediction.means)
            period = interval["strict_period"]
            @assert period in ("train", "tune")
            key = (location.id, Date(interval["week_start"]), Date(interval["week_end"]),
                   observation.positives, observation.denominator.tests)
            push!(rows, (; key, period, observation,
                         p=conditional_test_positivity(mean, observation.denominator.tests)))
        end
    end
    early = filter(r -> r.period == "train" && r.key[2] < cutoff, rows)
    late = filter(r -> r.period == "train" && r.key[2] >= cutoff, rows)
    tuning = filter(r -> r.period == "tune", rows)
    @assert all(count(r -> r.key[1] == location, block) == expected
        for location in ("hhs1", "hhs5") for (block, expected) in
        ((early, 182), (late, 26), (tuning, 52)))
    early_fit, late_fit, full_fit = estimate_concentration.((early, late, vcat(early, late)))
    @assert isapprox(saved, full_fit["concentration"]; rtol=1e-4)
    return (; tuning, late=late_fit["concentration"], saved, inputs=observation_digests,
        record=Dict("variant" => variant, "saved_concentration" => saved,
                    "weather_sha256" => fit_record["weather_sha256"],
                    "demography_sha256" => fit_record["demography_sha256"],
                    "fit_run_sha256" => digest(joinpath(directory, "run.toml")),
                    "fit_parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
                    "fit_selected" => fit_record["selected_fit"],
                    "fit_start_diagnostics" => fit_record["start_diagnostics"],
                    "early" => early_fit, "late" => late_fit, "full" => full_fit,
                    "split_gain" => early_fit["log_mass"] + late_fit["log_mass"] - full_fit["log_mass"]))
end

function us_score(rows, location, concentration)
    return sum(observation_loglikelihood(r.observation, BetaBinomialPositivity(r.p, concentration))
               for r in rows if r.key[1] == location)
end

started = now(UTC)
observations, args = fit_observation_args(ARGS; tuning=true)
weather, harmonic, linear, output = args
cutoff = Date(2016, 7, 1)
h = profile_saved_fit(observations, weather, harmonic, "no_climate", cutoff)
l = profile_saved_fit(observations, weather, linear, "linear", cutoff)
@assert h.inputs == l.inputs
@assert getproperty.(h.tuning, :key) == getproperty.(l.tuning, :key)

mkdir(output)
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, "location", "concentration_rule", "harmonic_concentration", "linear_concentration",
        "harmonic_log_mass", "linear_log_mass", "linear_gain", "tuning_weeks")
    for location in ("hhs1", "hhs5")
        for (label, hc, lc) in (("saved", h.saved, l.saved), ("late", h.late, l.late),
                ("late_harmonic_common", h.late, h.late), ("late_linear_common", l.late, l.late))
            harmonic_score = us_score(h.tuning, location, hc)
            linear_score = us_score(l.tuning, location, lc)
            csv(io, location, label, hc, lc, harmonic_score, linear_score, linear_score - harmonic_score, 52)
        end
    end
end
open(joinpath(output, "run.toml"), "w") do io
    TOML.print(io, Dict{String,Any}(h.inputs...,
        "empirical" => true, "commit" => readchomp(`git rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "pcr_law" => "beta_binomial", "screen" => "baseline", "lag_days" => 0,
        "locations" => ["hhs1", "hhs5"], "cutoff" => string(cutoff),
        "training_week_counts_per_location" => [182, 26], "tuning_weeks_per_location" => 52,
        "concentration_bracket" => [0.05, 1e6], "grid_points" => 121,
        "optimizer" => "grid bracketing and bounded Brent refinement of log concentration",
        "fits" => [h.record, l.record], "scores_sha256" => digest(joinpath(output, "scores.csv")),
        "started_at_utc" => started, "finished_at_utc" => now(UTC)); sorted=true)
end
for fit in (h, l)
    println(fit.record["variant"], " ", [fit.record[key]["concentration"] for key in ("full", "early", "late")],
            " splitting gain ", fit.record["split_gain"])
end
JULIA
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$recipe" \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"
cat "$OUTPUT/scores.csv"
```

</details>
