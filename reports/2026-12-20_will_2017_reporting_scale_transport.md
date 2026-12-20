# Reporting-scale transport into the 2017 tuning year

Empirical. When each fixed donor trajectory got its own multiplier fitted to the same 52 weeks used to score it, linear weather still led in Okinawa by 115.37 log units. Harmonics led in HHS Region 1 by 17.84 log units, close to their 18.72-unit blind lead. The 2013–2016 multipliers gave linear weather the lead in both targets. This result informs the same-country calibration and scoring interpretation in the first M4 checklist item. It stops at two targets in the 2017 tuning year. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Original reversals](https://github.com/will-s-hart/rsv-seasonality/pull/448)

| 2017 target | Fit | Blind score | Score with 2013–2016 multiplier | Score with 2017 multiplier | Gain over 2013–2016 multiplier | 2013–2016 multiplier | 2017 multiplier |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa | Harmonics | −2587.75 | −625.64 | −584.55 | +41.08 | 10.42183 | 16.67995 |
| Okinawa | Linear weather | −2697.34 | −484.37 | −469.19 | +15.19 | 19.46944 | 27.90367 |
| HHS Region 1 | Harmonics | −172.84 | −241.84 | −171.99 | +69.85 | 0.42122 | 1.08841 |
| HHS Region 1 | Linear weather | −191.56 | −226.58 | −189.83 | +36.75 | 0.39051 | 0.87107 |

Within each target, scores sum weekly log predictive mass on the same 52 complete native weeks. The gains over the 2013–2016 multipliers measure the log-score cost of transporting each role's training-fitted scale into 2017, relative to adapting it to those outcomes. In Region 1, the adapted scores improved on blind by only 0.85 and 1.74 log units for harmonics and linear weather, respectively. The larger harmonic gain over its earlier multiplier was enough to restore its blind rank. In Okinawa the larger harmonic gain narrowed the linear lead from 141.26 to 115.37 log units. The differences use unrounded scores.

Each role uses its #437 donor fit (Hokkaido for Okinawa, Region 5 for Region 1), measured target weather at zero lag, target demography and reported exposure, and its fitted dispersion throughout. The multiplier acts on the NB2 expected number of reports in Okinawa and on beta-binomial PCR positivity odds conditional on reported tests in Region 1. The earlier multiplier uses 207 and 208 complete 2013–2016 target weeks, respectively. The 2017 fit maximizes the score on all 52 tuning weeks. This differs from the December 18 profiles, which varied multipliers within a 1.92 log-likelihood drop on the earlier calibration weeks. The 2017-fitted scores are optimistic in-sample diagnostics and enter neither forecasting nor promotion. The resulting rank still compares two full distributions with different trajectories and dispersions. [Fit provenance](https://github.com/will-s-hart/rsv-seasonality/pull/437) · [Earlier calibration profiles](https://github.com/will-s-hart/rsv-seasonality/blob/3f18572e3aba097ef8b1d8fd45cd954479a50ef3/reports/2026-12-18_will_calibration_profile_tuning.md)

Both 2017 NB2 roots were interior to the open log-multiplier interval `(-4, 4)`. The score derivatives at −4 were positive and at +4 were negative, and their absolute values at the roots were below `7e-9`. The concavity-based upper bounds on remaining tuning log-score gain were at most `8.15e-9`. Both beta-binomial solutions were interior to the closed interval `[-4, 4]`. Their remaining gains were bounded by `3.27e-7` for harmonics and `5.71e-7` for linear weather, within the `1e-6` objective tolerance. All four earlier multipliers were interior and met the same objective tolerance.

## Reproduction

Run at `f192918` or the stacked PR head with Julia 1.12.7. Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs, and `EXPORTS` to the isolated baseline observation exports containing the temporal training and tuning CSVs and both retained training CSVs. Set `FITS` to the #437 output containing the `hold-okinawa/` and `hold-hhs1/` fit pairs, `RSV_JULIA` to Julia 1.12.7, and `OUTPUT` to a fresh scratch directory. The replay checks the saved fit pins and qualifications, observed native weeks, retained training sample, weather and demography pins, and all eight #448 scores and four rank gaps at their published precision. It writes disposable `scores.csv` (SHA-256 `1a21272920c01b35b61178e82c2614e97cec9ac19bc7e8d4d480ef32a3ab4dca`) and `run.toml` with the input and configuration digests and selected and per-start fit diagnostics. [Original scoring recipe](2026-12-17_will_same_country_calibration_tuning.md) · [Observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 "$RSV_JULIA" --startup-file=no --threads=1 \
    --project=environments/pilot-profile - "$DEMOGRAPHY" "$EXPORTS" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

adjust(model::NB2, x) = scale_observation(model, exp(x))
adjust(model::BetaBinomialPositivity, x) = scale_beta_binomial_odds(model, x)
adjusted_score(obs, models, x) = total_loglikelihood(obs, adjust.(models, x))

function fit_scale(obs, models; log_bounds, score_atol)
    lower, upper = log_bounds
    nb2 = first(models) isa NB2
    slope(x) = sum(RSVSeasonality._observation_scale_score(obs[i], models[i], exp(x))
                   for i in eachindex(obs, models))
    if nb2
        lower_slope, upper_slope = slope.(log_bounds)
        if lower_slope <= 0 || upper_slope >= 0
            x = lower_slope <= 0 ? lower : upper
            return (; log_multiplier=x, log_likelihood=adjusted_score(obs, models, x),
                    status="unattained NB2 supremum", objective_gap_upper=0.0,
                    lower_slope, upper_slope, slope=slope(x))
        end
    end
    fit = PilotTargetCalibration.fit_multiplier(obs, models; log_bounds, score_atol)
    x = fit.log_multiplier
    @assert isapprox(adjusted_score(obs, models, x), fit.log_likelihood; atol=score_atol, rtol=0)
    status = x in log_bounds ? "attained endpoint" : "interior"
    # The tangent to the concave NB2 log likelihood bounds any remaining gain.
    gap = nb2 ? max(slope(x) * (lower - x), slope(x) * (upper - x)) :
                fit.log_likelihood_upper_bound - fit.log_likelihood
    @assert 0 <= gap <= score_atol
    diagnostics = nb2 ? (; lower_slope, upper_slope, slope=slope(x)) : (;)
    return (; fit..., status, objective_gap_upper=gap, diagnostics...)
end

demography, exports, weather_file, fits, output = ARGS
@assert !ispath(output)
started = now(UTC)
root_configs = joinpath(ROOT, "configs", "frozen")
training = joinpath(exports, "temporal", "training.csv")
tuning = joinpath(exports, "temporal", "tuning.csv")
panel = fit_observations(RetainedObservationFiles(demography, training, tuning),
                         "baseline", IDS; tuning=true)
@assert panel.digests["training_observations_sha256"] ==
    "5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae"
@assert panel.digests["tuning_observations_sha256"] ==
    "582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9"
weather = Geo.read_weather(weather_file)
inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
demography_pins = inventory["pilot_demography"]["sha256"]
environment_pin = digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml"))
folds = (
    ("okinawa", "JP-47", (
        ("harmonic", "0a07d7b6f85e295fbfd43e5fe343d958841f97148d7f972738d9f3494da737ec",
         "3d245ef29415465124faae0bba90171f45b3782d0475a8417f4a1c69111c8fc3", (-2587.75, -625.64)),
        ("linear", "628d073d96d51ccafe4d07d3dcfbc952dc64341211d77f0723ceac315011da12",
         "92b99f00784cb1f976fcf20628c1a6db9a8570a8e5487b1f7c4237ff90dfda6a", (-2697.34, -484.37)),
    )),
    ("hhs1", "hhs1", (
        ("harmonic", "d19d753be97a8f5c7d697a2ec8984ee6ec20ad2201b613a0526dde84c1ced236",
         "88c8210cd31d593f7cf045bccfde05e07842db71aceb9235c77c766a04be5184", (-172.84, -241.84)),
        ("linear", "c8e4c31a620c612679e13612562a4e8258d48fe32d19c6b051a8d1d81150054c",
         "8e973eefa09cee6fd01d0908849bc9ee862b25eb15b6f35db757937152835d98", (-191.56, -226.58)),
    )),
)
records = map(folds) do (fold, target, candidates)
    locations = Geo.retained_locations(target)
    japan = Geo.is_japan(target)
    donor = only(filter(id -> Geo.is_japan(id) == japan, locations))
    retained_training = joinpath(exports, "hold-$fold", "training.csv")
    retained = fit_observations(RetainedObservationFiles(demography, retained_training, nothing),
                                "baseline", locations)
    @assert retained.rows == filter(row -> row["strict_period"] == "train" &&
                                     row["location_id"] in locations, panel.rows)
    rows = filter(row -> row["location_id"] == target, panel.rows)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    reference = Geo.weather_reference(weather, locations)
    predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert predictor.demography_sha256 == demography_pins[target]
    exposure = [parse(Int, row["denominator"]) for row in rows]
    counts = [parse(Int, row["count"]) for row in rows]
    observations = japan ? JapanObservation.(counts, SentinelSites.(exposure, ReportingUnknown)) :
                           USObservation.(PCR, counts, ReportedTests.(PCR, exposure))
    train = findall(row -> row["strict_period"] == "train", rows)
    tune = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(train) == (japan ? 207 : 208) && length(tune) == 52
    @assert issorted(first.(weeks)) && allunique(first.(weeks)) && last(days) <= last(TUNING_PERIOD)
    calibration_path = joinpath(root_configs, "calibration-$fold.toml")
    calibration = TOML.parsefile(calibration_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    log_bounds, score_atol = Tuple(calibration["log_bounds"]), calibration["score_atol"]
    @assert log_bounds == (-4.0, 4.0) && score_atol == 1e-6
    results = map(candidates) do (model, run_pin, parameters_pin, published_scores)
        directory = joinpath(fits, "hold-$fold", model)
        config_path = joinpath(root_configs, "$model-hold-$fold.toml")
        configured = read_training_fit_configuration(config_path)
        fit = TOML.parse(read_prediction_pinned(joinpath(directory, "run.toml"), run_pin))
        params = TOML.parse(read_prediction_pinned(joinpath(directory, "parameters.toml"), parameters_pin))
        check_pilot_tuning_fit(directory, fit, params; expected_config=configured)
        check_tuning_training_input(fit, retained.digests)
        role = blind_fit_role(fit, locations)
        @assert fit["run_configuration_sha256"] == configured.sha256
        @assert fit["weather_sha256"] == Geo.REGIONAL_SHA && fit["environment_sha256"] == environment_pin
        @assert fit["history_max"] == HISTORY_MAX
        @assert vec(reference.centre) ≈ fit["weather_mean"] && vec(reference.scale) ≈ fit["weather_sd"]
        model_row = only(training_fit_panel([predictor], fit["variant"]))
        pred = fixed_fit_predictions(model_row, params, fit; site_counts=exposure, fitted_location=donor)
        @assert length(pred.means) == length(weeks)
        @assert population_balance_error(pred.trajectory, model_row.demo) < 1e-10
        dispersion = params[japan ? "japan_nb2_shape" : "pcr_concentration"]
        models = japan ? NB2.(pred.means, dispersion) :
            BetaBinomialPositivity.(conditional_test_positivity.(pred.means, exposure), dispersion)
        past = fit_scale(observations[train], models[train]; log_bounds, score_atol)
        @assert past.status == "interior"
        @assert past.log_likelihood >= total_loglikelihood(observations[train], models[train])
        local_fit = fit_scale(observations[tune], models[tune]; log_bounds, score_atol)
        blind = total_loglikelihood(observations[tune], models[tune])
        calibrated = adjusted_score(observations[tune], models[tune], past.log_multiplier)
        @assert round.((blind, calibrated); digits=2) == published_scores
        adapted = adjusted_score(observations[tune], models[tune], local_fit.log_multiplier)
        @assert adapted >= max(blind, calibrated) - score_atol
        table = (; target, donor, role, train_weeks=length(train), tune_weeks=length(tune), dispersion,
                 train_log_multiplier=past.log_multiplier, tune_log_multiplier=local_fit.log_multiplier,
                 train_multiplier=exp(past.log_multiplier), tune_multiplier=exp(local_fit.log_multiplier),
                 blind, calibrated, adapted, regret=adapted-calibrated, gain_over_blind=adapted-blind,
                 tune_status=local_fit.status)
        settings = Dict("scores" => Dict(pairs(table)), "training_scale" => Dict(pairs(past)),
                        "tuning_scale" => Dict(pairs(local_fit)), "fit_record" => fit,
                        "fit_run_sha256" => run_pin, "fit_parameters_sha256" => parameters_pin)
        return (; table, settings)
    end
    @assert [entry.table.role for entry in results] == ["baseline", "comparison"]
    harmonic, linear = [result.table for result in results]
    gaps = Dict(string(key) => linear[key] - harmonic[key] for key in (:blind, :calibrated, :adapted))
    @assert round.((gaps["blind"], gaps["calibrated"]); digits=2) ==
        (japan ? (-109.59, 141.26) : (-18.72, 15.26))
    return (; results, target, donor, gaps, calibration, calibration_sha256=digest(calibration_path),
            demography_sha256=predictor.demography_sha256,
            retained_training_sha256=retained.digests["training_observations_sha256"])
end

mkdir(output)
tables = [result.table for record in records for result in record.results]
scores_path = joinpath(output, "scores.csv")
open(scores_path, "w") do io
    csv(io, keys(first(tables))...)
    for table in tables
        csv(io, values(table)...)
    end
end
run = Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "synthetic" => false, "purpose" => "descriptive in-sample tuning-year scale fit",
    "environment_sha256" => environment_pin, "weather_sha256" => Geo.REGIONAL_SHA, panel.digests...,
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "screen" => "baseline",
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "scores_sha256" => digest(scores_path),
    "folds" => [Dict("target" => record.target, "donor" => record.donor, "gaps" => record.gaps,
                     "calibration" => record.calibration, "calibration_sha256" => record.calibration_sha256,
                     "demography_sha256" => record.demography_sha256,
                     "retained_training_sha256" => record.retained_training_sha256,
                     "roles" => [result.settings for result in record.results]) for record in records],
)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>
