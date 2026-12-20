# Omitting a target calibration year at common dispersion

Harmonics retained the empirical 2017 lead in Okinawa after every year omission at both common NB2 shapes. The smallest lead was 0.50 log units. In HHS Region 1, linear weather led after three of eight omissions, by 0.16 to 1.41 log units. Both Region 1 models scored below their blind forecasts in every calibrated comparison. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Target and common dispersion | Blind | All 2013–2016 | Omit 2013 | Omit 2014 | Omit 2015 | Omit 2016 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa, NB2 shape 7.82488 | −845.58 | −37.88 | −72.12 | −35.80 | −23.92 | −18.12 |
| Okinawa, NB2 shape 4.66377 | −649.47 | −13.64 | −35.89 | −13.11 | −3.89 | −0.50 |
| HHS Region 1, PCR concentration 134.61088 | −25.84 | −2.35 | −4.43 | −1.80 | −5.05 | +0.53 |
| HHS Region 1, PCR concentration 91.67035 | −19.19 | −0.51 | −1.94 | +0.16 | −2.65 | +1.41 |

Entries are the linear-minus-harmonic log scores on the same 52 complete native weeks per target in 2017. Each pair uses the original donor fit at its own dispersion and the saved refit of the other model at that same dispersion. Hokkaido and Region 5 remain the respective donors. The trajectories and dispersions stay fixed, and each omission drops complete target calibration weeks that touch the named calendar year. That leaves 154–155 of 207 Okinawa weeks and 155–156 of 208 Region 1 weeks. Only the target NB2 report or beta-binomial PCR odds multiplier is estimated again. [Okinawa refits](2026-12-18_will_okinawa_common_shape_refits.md) · [Region 1 refits](2026-12-18_will_hhs1_common_concentration_refits.md) · [Year omission rule](2026-12-17_will_calibration_year_influence.md)

All 40 multiplier fits were interior under the approved rule. Across the omissions at both anchors, Okinawa’s multipliers ranged from 9.44 to 12.13 for harmonics and 17.49 to 22.35 for linear weather. Region 1’s ranged from 0.348 to 0.523 and from 0.332 to 0.517, respectively. The largest PCR likelihood bound gap was **7.36 × 10⁻⁷** log units. The full-window replay matched the previous blind and calibrated totals within **1.82 × 10⁻¹¹** log units. The eight saved fit endpoints met the `1e-4` gradient criterion, with a maximum of **6.24 × 10⁻⁵**. The run record includes each fit’s selected objective, gradient, start diagnostics, and source and input digests. [Approved calibration rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

The same omissions previously left linear weather ahead after calibration in both targets when each model used its own dispersion. At common dispersion, the Okinawa ranking holds at both anchors, with a narrow lower-shape margin after omitting 2016. Region 1’s calibrated ranking depends on the calibration years and anchor. In its three linear wins, both models still lost 36–88 log units relative to their respective blind scores. These overlapping subsets use one tuning year. They inform interpretation of the separate blind and calibrated comparisons under the approved rule. The sensitivity stops at 2017. [Model-specific dispersion comparison](2026-12-17_will_calibration_year_influence.md)

## Reproduction

Run the block from the repository root with Julia 1.12.7 and the pinned pilot-profile environment. The run used source commit [6186ef2](https://github.com/will-s-hart/rsv-seasonality/tree/6186ef2d6f67f77b8703c92e2bac77a64d9ed613). Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs and `TRAINING` and `TUNING` to the isolated all-location baseline exports for 2013–2016 and 2017. Set `FITS` to the #432 configured fit root containing the `hold-okinawa` and `hold-hhs1` directories. Set `OKINAWA_REFITS` and `HHS1_REFITS` to the saved #464 and #465 roots containing the `comparison` summaries and the fitted parameter files. The Region 1 harmonic replay uses `harmonic-warm`. Set `OUTPUT` to a new directory with an existing parent. The command writes `scores.csv` and `run.toml`. Subtract the harmonics score from the linear score for each target, anchor and omission. The `omitted_year=0` rows use all calibration years. [Configured fit exports](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Input | SHA-256 |
| --- | --- |
| Isolated 2013–2016 observations | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |
| Isolated 2017 observations | `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Pilot-profile manifest | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |

<details>
<summary>Reproduction command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OKINAWA_REFITS" "$HHS1_REFITS" \
    "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

function keep_week(row, year)
    year == 0 && return true
    return Date(row["week_end"]) < Date(year, 1, 1) || Date(row["week_start"]) > Date(year, 12, 31)
end

adjust(model::NB2, logm) = scale_observation(model, exp(logm))
adjust(model::BetaBinomialPositivity, logm) = scale_beta_binomial_odds(model, logm)

function calibrate(observations, laws, tuning, kept, log_bounds, score_atol)
    fit = try
        PilotTargetCalibration.fit_multiplier(observations[kept], laws[kept]; log_bounds, score_atol)
    catch err
        err isa ArgumentError || rethrow()
        return (; status=err.msg, multiplier=missing, log_multiplier=missing, at_bound=missing,
                likelihood=missing, upper_bound_gap=missing, calibrated=missing)
    end
    logm = fit.log_multiplier
    gap = get(fit, :log_likelihood_upper_bound, fit.log_likelihood) - fit.log_likelihood
    @assert 0 <= gap <= score_atol
    @assert fit.log_likelihood >= total_loglikelihood(observations[kept], laws[kept]) - score_atol
    calibrated = total_loglikelihood(observations[tuning], adjust.(laws[tuning], logm))
    return (; status="eligible", multiplier=exp(logm), log_multiplier=logm, at_bound=logm in log_bounds,
            likelihood=fit.log_likelihood, upper_bound_gap=gap, calibrated)
end

function score_fold(name, refits, demography, obs, weather, fits)
    prior_dir = joinpath(refits, "comparison")
    prior_run = TOML.parsefile(joinpath(prior_dir, "run.toml"))
    prior_scores = plain_csv(read(joinpath(prior_dir, "scores.csv"), String))
    @assert all(prior_run[key] == value for (key, value) in obs.digests)
    target, donor = prior_run["target"], prior_run["donor"]
    retained = Geo.retained_locations(target)
    @assert donor == only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    rows = filter(row -> row["location_id"] == target, obs.rows)
    training = findall(row -> row["strict_period"] == "train", rows)
    tuning = findall(row -> row["strict_period"] == "tune", rows)
    japan = Geo.is_japan(target)
    @assert length(training) == (japan ? 207 : 208) && length(tuning) == 52
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    @assert last(days) <= last(TUNING_PERIOD)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    exposure = [parse(Int, row["denominator"]) for row in rows]
    counts = [parse(Int, row["count"]) for row in rows]
    observations = japan ? [JapanObservation(k, SentinelSites(n, ReportingUnknown)) for (k, n) in zip(counts, exposure)] :
                           [USObservation(PCR, k, ReportedTests(PCR, n)) for (k, n) in zip(counts, exposure)]
    reference = Geo.weather_reference(weather, retained)
    model_input = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert model_input.demography_sha256 == prior_run["target_demography_sha256"]
    configuration_path = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    configuration = TOML.parsefile(configuration_path)
    @assert configuration == prior_run["calibration"]
    log_bounds, score_atol = Tuple(configuration["log_bounds"]), configuration["score_atol"]
    family_key = japan ? "japan_nb2_shape" : "pcr_concentration"
    refit_directories = japan ? ("harmonic-refit", "linear-refit") : ("harmonic-warm", "linear-seeded")
    forecasts = Dict()
    pins = Dict()
    for (model, refit_directory) in zip(("harmonic", "linear"), refit_directories)
        for (role, directory) in ((model, joinpath(fits, "hold-$name", model)),
                                  ("$model-refit", joinpath(refits, refit_directory)))
            (; fit_record, parameters) = read_pilot_tuning_fit(directory)
            @assert blind_fit_role(fit_record, retained) == (model == "harmonic" ? "baseline" : "comparison")
            @assert fit_record["history_max"] == 0.02
            @assert fit_record["weather_sha256"] == prior_run["weather_sha256"] == Geo.REGIONAL_SHA
            @assert fit_record["training_observations_sha256"] == prior_run["retained_training_observations_sha256"]
            @assert vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"]
            pin = Dict(key => fit_record[key] for key in
                ("commit", "variant", "locations", "seed", "starts", "selected_fit", "start_diagnostics",
                 "training_observations_sha256", "demography_sha256"))
            for file in ("run", "parameters")
                pin[file * "_sha256"] = digest(joinpath(directory, file * ".toml"))
                @assert pin[file * "_sha256"] == prior_run["forecasts"][role][file * "_sha256"]
            end
            row = only(training_fit_panel([model_input], fit_record["variant"]))
            prediction = fixed_fit_predictions(row, parameters, fit_record; site_counts=exposure, fitted_location=donor)
            @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
            dispersion = parameters[family_key]
            laws = japan ? NB2.(prediction.means, dispersion) :
                           BetaBinomialPositivity.(conditional_test_positivity.(prediction.means, exposure), dispersion)
            forecasts[role] = (; laws, dispersion)
            pins[role] = pin
        end
    end
    suffix = japan ? "shape" : "concentration"
    anchors = (("harmonic", ("harmonic", "linear-refit")), ("linear", ("harmonic-refit", "linear")))
    results = NamedTuple[]
    full_differences = Float64[]
    for (anchor, roles) in anchors
        dispersion = forecasts[anchor].dispersion
        for (model, role) in zip(("harmonic", "linear"), roles)
            @assert forecasts[role].dispersion == dispersion
            laws = forecasts[role].laws
            blind = total_loglikelihood(observations[tuning], laws[tuning])
            prior = only(filter(row -> row["scenario"] == "refit_$(anchor)_$suffix" &&
                                       row["model"] == model, prior_scores))
            for year in (0, 2013, 2014, 2015, 2016)
                kept = filter(i -> keep_week(rows[i], year), training)
                result = calibrate(observations, laws, tuning, kept, log_bounds, score_atol)
                if year == 0
                    for (key, score) in (("blind", blind), ("calibrated", result.calibrated))
                        push!(full_differences, abs(score - parse(Float64, prior[key])))
                    end
                    @assert isapprox(result.log_multiplier, parse(Float64, prior["log_multiplier"]); rtol=0, atol=1e-8)
                end
                push!(results, (; target, anchor, dispersion, model, role, omitted_year=year,
                                calibration_weeks=length(kept), tuning_weeks=length(tuning), blind, result...))
            end
        end
    end
    @assert maximum(full_differences) <= 1e-8
    record = Dict("target" => target, "donor" => donor, "target_demography_sha256" => model_input.demography_sha256,
        "calibration" => configuration, "calibration_config_sha256" => digest(configuration_path),
        "prior_comparison_sha256" => digest(joinpath(prior_dir, "scores.csv")),
        "full_window_max_score_difference" => maximum(full_differences), "fits" => pins)
    return (; results, record)
end

demography, training, tuning, weather_path, fits, okinawa, hhs1, output = ARGS
started = now(UTC)
@assert !ispath(output)
obs = fit_observations(RetainedObservationFiles(demography, training, tuning), "baseline", IDS; tuning=true)
weather = Geo.read_weather(weather_path)
folds = [score_fold(name, refits, demography, obs, weather, fits)
         for (name, refits) in (("okinawa", okinawa), ("hhs1", hhs1))]
results = vcat((fold.results for fold in folds)...)
mkdir(output)
scores = joinpath(output, "scores.csv")
open(scores, "w") do io
    csv(io, keys(first(results))...)
    foreach(result -> csv(io, values(result)...), results)
end
run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "synthetic" => false, "screen" => "baseline", "blas_threads" => BLAS.get_num_threads(),
    "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
    "weather_sha256" => Geo.REGIONAL_SHA, obs.digests...,
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "omission_rule" => "Drop each complete native calibration week that touches the omitted calendar year.",
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "scores_sha256" => digest(scores),
    "folds" => [fold.record for fold in folds])
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>
