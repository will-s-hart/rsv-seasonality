# 2017 US PCR scores after refitting the concentration split

Empirical. Jointly refitting the mean trajectories and the July 2016 PCR concentration split changed linear weather's 2017 gains from +28.93 to +26.59 log units in Region 1 and from +14.61 to +17.63 in Region 5. Both comparisons use 52 complete native weeks per region. Both joint US gains exceeded the 6.14-log-unit descriptive benchmark. This sensitivity informs temporal score interpretation for the first M4 freeze checklist item. [M4 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Paired 2017 scores

Scores are summed weekly log predictive masses. The gain is linear weather minus two-pair harmonics. The saved and fixed-mean gains reproduce the constant and model-specific late rows of #489. The joint refit propagates both model trajectories into 2017 using each model's training-estimated late concentration. Japan's rows show how the paired scores change in the same joint fits, with one training-estimated NB2 shape per model and the sentinel-site offset. [Fixed-forecast comparison](2026-12-19_will_pcr_concentration_epoch.md) · [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Saved gain | Fixed-mean late gain | Joint harmonic score | Joint linear score | Joint gain |
| --- | ---: | ---: | ---: | ---: | ---: |
| HHS Region 1 | +48.76 | +28.93 | −239.27 | −212.68 | +26.59 |
| HHS Region 5 | +21.91 | +14.61 | −287.75 | −270.12 | +17.63 |
| Hokkaido | +132.53 | +132.53 | −528.86 | −395.90 | +132.95 |
| Okinawa | +5.94 | +5.94 | −222.46 | −216.56 | +5.90 |

## Training fits

Training uses 830 complete native weeks across the four locations in 2013–2016. The US locations share a concentration within each epoch. The late epoch begins at the first native week starting on or after 1 July 2016, yielding 182 early and 26 late weeks in each US region. Both fits retain lag zero, the baseline screen, reported-test PCR exposures, and the configured opening-state bounds. The two-pair harmonic and linear fits use the original 24 and eight seeded starts, respectively, and one extra start at the saved mean with the two conditional concentrations from #489. Seeded starts begin with equal early and late concentrations. Selection uses training likelihood and a maximum absolute gradient cutoff of `1e-4`.

| Variant | Fixed mean early / late concentration | Joint early / late concentration | Joint training log likelihood | Fixed mean gain over saved | Joint gain over saved | Maximum absolute gradient |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Harmonics | 195.45 / 117.63 | 209.06 / 104.42 | −3050.98 | +2.51 | +3.61 | `8.63e-06` |
| Linear weather | 85.40 / 76.25 | 85.99 / 74.80 | −3333.33 | +0.11 | +0.13 | `1.06e-06` |

The selected harmonic fit came from the saved-mean start. Its three best start objectives before the selected-fit polish spanned 23.2 log units, and 14 of 25 start endpoints met the gradient cutoff. The selected linear fit came from seeded start 1. Its three best start objectives before the selected-fit polish spanned 1.95e-07 log units, and 1 of 9 start endpoints met the gradient cutoff. At equal early and late concentrations the split objective reproduced the saved constant-concentration objective exactly. The maximum coordinate-wise ForwardDiff discrepancy from centered finite differences at the encoded saved-mean starts with step `1e-6` was `5.95e-06`. Both final fits met the gradient cutoff. The package's recurrence likelihood reproduced their optimizer objectives within `1e-6` log units. Scoring verified population balance and matched all 52 native week keys per location.

The empirical comparison stops at this cutoff and the two fitted model families. The score contrast describes the 2017 tuning year, with any mean and dispersion changes estimated on 2013–2016 alone.

## Reproduction

Use Julia 1.12.7 and the pinned profile environment. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, and `REGIONAL_WEATHER` to the staged inputs for the temporal fold. Set `HARMONIC_FIT` and `LINEAR_FIT` to the configured temporal fits from #432 and `OUTPUT` to a new directory. The command writes `scores.csv` and `run.toml` with the input and fit digests, likelihoods and per-start diagnostics. [Fit reproduction and input pins](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Fit epoch concentrations and score the 2017 tuning weeks</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
recipe=$(mktemp)
trap 'rm -f "$recipe"' EXIT
cat > "$recipe" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

const CUTOFF = Date(2016, 7, 1)
const LOG_KAPPA_BOUNDS = log.(KAPPA_BOUNDS)
const LOG_SHAPE_BOUNDS = log.(JAPAN_SHAPE_BOUNDS)

epoch(row) = Date(row["week_start"]) < CUTOFF ? 1 : 2
encode_concentration(k) = unbound(log(k), LOG_KAPPA_BOUNDS...)

function conditional_concentration(rows)
    loss(log_k) = -sum(observation_loglikelihood(obs, BetaBinomialPositivity(p, exp(log_k)))
                       for (obs, p) in rows)
    grid = range(LOG_KAPPA_BOUNDS...; length=121)
    index = argmin(loss.(grid))
    @assert 1 < index < length(grid)
    result = Optim.optimize(loss, grid[index - 1], grid[index + 1], Optim.Brent();
                            rel_tol=1e-9, abs_tol=1e-9)
    @assert Optim.converged(result)
    return exp(Optim.minimizer(result))
end

function fit_mass(panel, epochs, fit; exact=false)
    score = zero(first(fit.weights))
    for (row, phase, nuisance) in zip(panel, epochs, fit.locals)
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        if exact
            @assert population_balance_error(trajectory, row.demo) < 1e-10
            score += sum(exact_training_mass(obs, mean, (; fit.shape,
                                concentration=fit.concentrations[e]))
                         for (obs, mean, e) in zip(row.observations, means, phase))
        else
            score += sum(training_logmass(obs, mean, constant, fit.shape, fit.concentrations[e])
                         for (obs, mean, constant, e) in zip(row.observations, means, row.constants, phase))
        end
    end
    return score
end

function decode_epoch_parameters(z, nweights, nlocations)
    weights = z[1:nweights]
    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
    shape = exp(bounded(z[end-2], LOG_SHAPE_BOUNDS...))
    concentrations = (exp(bounded(z[end-1], LOG_KAPPA_BOUNDS...)),
                      exp(bounded(z[end], LOG_KAPPA_BOUNDS...)))
    return (; weights, locals, shape, concentrations)
end

function fit_epochs(raw_panel, ref, directory, variant, input_digests)
    (; fit_record, parameters) = read_pilot_tuning_fit(directory)
    @assert fit_record["variant"] == variant && fit_record["locations"] == collect(IDS)
    @assert fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial"
    @assert fit_record["lag_days"] == 0 && fit_record["screen"] == "baseline"
    @assert fit_record["history_max"] == HISTORY_MAX == 0.02
    @assert fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
    @assert vec(ref.centre) ≈ fit_record["weather_mean"] && vec(ref.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert all(row -> fit_record["demography_sha256"][row.id] == row.demography_sha256, raw_panel)
    check_tuning_training_input(fit_record, input_digests)

    panel = training_fit_panel(raw_panel, variant)
    epochs = [epoch.(row.rows) for row in panel]
    @assert sum(row -> length(row.rows), panel) == 830
    pcr = [Tuple{USObservation,Float64}[] for _ in 1:2]
    for (row, phase) in zip(panel, epochs)
        Geo.is_japan(row.id) && continue
        @assert count(==(1), phase) == 182 && count(==(2), phase) == 26
        means = fixed_fit_predictions(row, parameters, fit_record).means
        for (obs, mean, e) in zip(row.observations, means, phase)
            push!(pcr[e], (obs, conditional_test_positivity(mean, obs.denominator.tests)))
        end
    end
    starts, iterations, seed = (fit_record[key] for key in ("starts", "maximum_iterations", "seed"))
    weights = parameters["weights"]
    nweights = length(weights)
    locals = map(panel) do row
        local_fit = parameters["locations"][row.id]
        history = local_fit["daily_prehistory_fraction"]
        susceptible = local_fit["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        [local_fit["log_intercept"], susceptible, log(history), log(local_fit["reporting_scale"])]
    end
    shape, saved_k = (parameters[key] for key in ("japan_nb2_shape", "pcr_concentration"))
    saved_fit = (; weights, locals, shape, concentration=saved_k)
    prefix = vcat(weights, reduce(vcat, encode_local.(locals)),
                  unbound(log(shape), LOG_SHAPE_BOUNDS...))
    decode(z) = decode_epoch_parameters(z, nweights, length(panel))
    function objective(z)
        fit = decode(z)
        maximum(abs, fit.weights) > CLIMATE_GUARD && return 1e12 + sum(abs2, fit.weights)
        return -fit_mass(panel, epochs, fit)
    end

    same_concentration = (; saved_fit..., concentrations=(saved_k, saved_k))
    original_loss = training_objective(panel, saved_fit, true)
    nested_error = abs(fit_mass(panel, epochs, same_concentration) + original_loss)
    @assert nested_error <= 1e-7
    original_mass = fit_mass(panel, epochs, same_concentration; exact=true)
    @assert isapprox(original_mass, fit_record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0)

    fixed_k = conditional_concentration.(pcr)
    @assert isapprox(saved_k, conditional_concentration(vcat(pcr...)); rtol=1e-4)
    warm = vcat(prefix, encode_concentration.(fixed_k))
    fixed_mass = fit_mass(panel, epochs, (; saved_fit..., concentrations=Tuple(fixed_k)); exact=true)
    warm_encoding_error = abs(objective(warm) + fixed_mass)
    @assert warm_encoding_error <= 1e-4
    h = 1e-6
    finite_difference = map(eachindex(warm)) do i
        plus, minus = copy(warm), copy(warm)
        plus[i] += h
        minus[i] -= h
        (objective(plus) - objective(minus)) / (2h)
    end
    gradient_error = maximum(abs, ForwardDiff.gradient(objective, warm) - finite_difference)
    @assert gradient_error <= 2e-5
    println(variant, ": nested error ", nested_error, ", finite-difference error ", gradient_error)
    flush(stdout)

    # Match unrestricted_training_fit's two simple-model starts. Each starts
    # with the same concentration in both epochs.
    rng = Xoshiro(seed)
    initial = map(1:starts) do i
        start_weights = i == 1 ? zeros(nweights) : 0.2 .* randn(rng, nweights)
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        z = copy(start_weights)
        for row in panel
            nuisance = [log(1.8), susceptible, log(history), -5.0]
            means, _ = fit_expected_reports(row, start_weights, nuisance, true)
            observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
            nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
            append!(z, encode_local(nuisance))
        end
        push!(z, unbound(log((15.0, 5.0, 40.0)[mod1(i, 3)]), LOG_SHAPE_BOUNDS...))
        k = encode_concentration((350.0, 20.0, 5000.0)[mod1(i, 3)])
        push!(z, k, k)
    end
    push!(initial, warm)
    best, runs = fit_model(objective, decode, initial; iterations)
    @assert best.gradient_maximum <= 1e-4
    joint_mass = fit_mass(panel, epochs, best; exact=true)
    @assert isapprox(joint_mass, best.score; atol=1e-6, rtol=0)
    @assert joint_mass >= fixed_mass - 1e-7

    record = Dict(
        "variant" => variant, "saved_parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
        "saved_run_sha256" => digest(joinpath(directory, "run.toml")), "saved_concentration" => saved_k,
        "saved_training_mass" => original_mass, "nested_error" => nested_error,
        "warm_encoding_error" => warm_encoding_error,
        "fixed_concentrations" => fixed_k, "fixed_training_mass" => fixed_mass,
        "forwarddiff_maximum_error" => gradient_error, "finite_difference_step" => h,
        "seed" => seed, "seeded_starts" => starts, "initial_iteration_budget" => iterations,
        "joint_concentrations" => collect(best.concentrations), "joint_japan_shape" => best.shape,
        "joint_training_mass" => joint_mass, "selected_start" => argmax([run.score for run in runs]),
        "selected_gradient_maximum" => best.gradient_maximum, "selected_iterations" => best.iterations,
        "encoded_endpoint" => best.z, "saved_settings" => fit_record["run_configuration"],
        "start_diagnostics" => [Dict("start" => i, "objective" => -run.score,
                                    "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations)
                                for (i, run) in enumerate(runs)])
    println(variant, ": joint training mass ", joint_mass, ", gradient ", best.gradient_maximum)
    flush(stdout)
    return (; best, record, fit_record, parameters, fixed_k)
end

function temporal_scores(observations, weather, fit)
    (; best, record, fit_record, parameters, fixed_k) = fit
    (; panel, observation_digests) = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    rows = map(zip(panel, best.locals)) do (row, nuisance)
        original = fixed_fit_predictions(row, parameters, fit_record)
        means, trajectory = fit_expected_reports(row, best.weights, nuisance, true)
        @assert population_balance_error(trajectory, row.demo) < 1e-10
        tuning = findall(r -> r["strict_period"] == "tune", row.rows)
        @assert length(tuning) == 52
        weeks = [(row.id, Date(row.rows[i]["week_start"]), Date(row.rows[i]["week_end"])) for i in tuning]
        k = record["saved_concentration"]
        shape = parameters["japan_nb2_shape"]
        function score(means, shape, concentration)
            sum(exact_training_mass(row.observations[i], means[i], (; shape, concentration)) for i in tuning)
        end
        return (; id=row.id, weeks, saved=score(original.means, shape, k),
                fixed=score(original.means, shape, fixed_k[2]),
                joint=score(means, best.shape, best.concentrations[2]))
    end
    return (; rows, observation_digests)
end

started = now(UTC)
observations, (weather, harmonic, linear, output) = fit_observation_args(ARGS; tuning=true)
@assert observations isa RetainedObservationFiles && !ispath(output)
training = fit_observations(observations, "baseline", IDS)
raw_panel, ref = build_pilot_panel(training, Geo.read_weather(weather), 0, IDS)
l = fit_epochs(raw_panel, ref, linear, "linear", training.digests)
h = fit_epochs(raw_panel, ref, harmonic, "no_climate", training.digests)
hs = temporal_scores(observations, weather, h)
ls = temporal_scores(observations, weather, l)
@assert hs.observation_digests == ls.observation_digests

mkdir(output)
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, "location", "comparison", "harmonic_log_score", "linear_log_score", "linear_gain", "weeks")
    for (harmonic, linear) in zip(hs.rows, ls.rows)
        @assert harmonic.weeks == linear.weeks
        for comparison in (:saved, :fixed, :joint)
            a, b = getproperty(harmonic, comparison), getproperty(linear, comparison)
            csv(io, harmonic.id, comparison, a, b, b - a, length(harmonic.weeks))
        end
    end
end
open(joinpath(output, "run.toml"), "w") do io
    TOML.print(io, Dict{String,Any}(hs.observation_digests..., "synthetic" => false,
        "commit" => readchomp(`git rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in raw_panel),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "locations" => collect(IDS), "training_weeks" => 830, "tuning_weeks_per_location" => 52,
        "pcr_training_weeks_by_epoch_per_location" => [182, 26], "cutoff" => string(CUTOFF),
        "japan_nb2_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_bounds" => collect(KAPPA_BOUNDS),
        "gradient_tolerance" => 1e-4,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish using ForwardDiff",
        "fits" => [h.record, l.record], "scores_sha256" => digest(joinpath(output, "scores.csv")),
        "started_at_utc" => started, "finished_at_utc" => now(UTC)); sorted=true)
end
JULIA
julia --startup-file=no --threads=4 --project=environments/pilot-profile "$recipe" \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"
cat "$OUTPUT/scores.csv"
```

</details>
