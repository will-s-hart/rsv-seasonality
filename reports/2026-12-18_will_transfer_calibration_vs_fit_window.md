# Donor fit and target calibration windows in 2017

**Ready for review.** This M4 sensitivity advances same-country fold eligibility and paired scoring. It stacks on the fixed-origin comparison in #458 at `3484fa0`. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Base PR](https://github.com/will-s-hart/rsv-seasonality/pull/458)

Empirical. Adding Okinawa’s 2016 target calibration weeks leaves the early linear fit’s NB2 likelihood increasing at the upper log-multiplier bound of +4. The derivative drops from +210.95 to +177.85, so the paired calibrated score remains unavailable. With the later donor fit, the same target weeks through 2015 give an interior linear root at log multiplier 3.00760. The corresponding calibrated gain is +159.11 log units. Using target weeks through 2016 gives an interior root at 2.96885 and a gain of +141.26. Changing the fitted donor parameters and their weather reference is sufficient to recover eligibility on the earlier target window for these fitted solutions.

For the early donor fit, locating the root on a wider bracket gives log multipliers of 4.23719 for calibration through 2015 and 4.15665 through 2016. These are multipliers of 69.21 and 63.86, respectively, against the configured maximum of 54.60. The wider bracket is a calibration-only diagnostic. Both calibrated pairs remain unavailable under the configured rule.

## Paired 2017 scores

Each gain sums linear minus harmonics log predictive mass on the same 52 complete 2017 weeks for the target. The blind gain depends on the donor fit. The calibrated gain uses the named target window and is available when both roles qualify.

| Target | Donor fitted through | Blind gain | Calibrated through 2015 | Calibrated through 2016 |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 2015 | +394.57 | +472.85 | +440.69 |
| Hokkaido | 2016 | +274.40 | +359.74 | +334.59 |
| Okinawa | 2015 | −1,568.45 | Unavailable | Unavailable |
| Okinawa | 2016 | −109.59 | +159.11 | +141.26 |
| HHS Region 1 | 2015 | +2.01 | +68.33 | +51.37 |
| HHS Region 1 | 2016 | −18.72 | +22.21 | +15.26 |
| HHS Region 5 | 2015 | +397.12 | +216.01 | +195.56 |
| HHS Region 5 | 2016 | +88.15 | +62.25 | +58.28 |

In Region 1, calibration improves the linear-minus-harmonic gap with either donor fit and either target window. The ranking reverses under both target windows when the donor fit uses training through 2016. The same blind and calibrated rankings hold across both donor fits in Hokkaido and Region 5. The experiment compares the existing fitted donor solutions. The later fit can differ in its renewal parameters, reporting scale, dispersion and training weather reference.

## Settings and verification

Each target uses its own native calendar, baseline-screened exposures, daily weather and demography. The fit supplies the other same-country location’s saved dynamics and fitted observation dispersion, with weather scaling based on each fold’s three retained locations and fitting period. All 16 saved fits meet the gradient criterion. The earlier calibration window has 155 complete target weeks. The later window has 207 per Japan prefecture and 208 per US region. Both windows use the existing NB2 or beta-binomial calibration dispatch with log bounds `[-4, 4]` and US score tolerance `1e-6`. Only the target multiplier is newly fitted. [Configured fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Earlier donor fits](2026-12-18_will_fixed_origin_transfer_years.md)

The replay matches the earlier donor and earlier calibration scores from #458 and the later donor scores from #452 with full calibration and with 2016 omitted, within `1e-9` log units in each available case. It also matches the saved multipliers and the earlier Okinawa bound derivatives to that numeric tolerance. With the wider-bracket diagnostic enabled, both score tables match the original crossed-window replay byte for byte. The run checks the pinned fit and parameter digests and weather references. This comparison stops at the four combinations on 2017 scores, two training origins and the existing calibration rule. [Calendar year omission](https://github.com/will-s-hart/rsv-seasonality/pull/452)

## Reproduction

Run at the #458 head `3484fa07212c649d1e6e54faef9b67b7ff4bef0f` with Julia 1.12.6 and the pinned pilot-profile environment. Set `TRAINING` and `TUNING` to the isolated all-location baseline exports used in #432. Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs. Use `EARLY_A` and `EARLY_B` for the through-2015 saved fit directories from #458, containing Okinawa and Region 1 in the first and Hokkaido and Region 5 in the second. Use `LATER_FITS` for the #432 output with `hold-*/` fit directories. Set `EARLIER_REFERENCE` to the #458 result directory with `run.toml` and `weeks.csv`, and `LATER_REFERENCE` to the #452 result directory with `run.toml` and `scores.csv`. Set `OUTPUT` to a fresh output directory. [Artifact reproduction for #458](2026-12-18_will_fixed_origin_transfer_years.md#reproduction) · [Artifact reproduction for #452](2026-12-17_will_calibration_year_influence.md#reproduction)

<details>
<summary>Reproduction command</summary>

```sh
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
  julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$WEATHER" "$TRAINING" "$TUNING" "$EARLY_A" "$EARLY_B" \
    "$LATER_FITS" "$EARLIER_REFERENCE" "$LATER_REFERENCE" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration
const FOLDS = (("JP-01", "hokkaido"), ("JP-47", "okinawa"), ("hhs1", "hhs1"), ("hhs5", "hhs5"))
const ROLES = (("harmonic", "baseline"), ("linear", "comparison"))
const END_YEARS = (2015, 2016)

function weather_reference_at_origin(weather, retained, year)
    year == 2016 && return Geo.weather_reference(weather, retained)
    period = first(Geo.REFERENCE):Day(1):Date(year, 12, 31)
    matrix = reduce(hcat, [Geo.weather_matrix(weather[id], period) for id in retained])
    centre = mean(matrix; dims=2)
    scale = std(matrix; dims=2, corrected=false)
    return (; centre, scale, standardised=(matrix .- centre) ./ scale)
end

function observation_models(japan, fitted, exposures)
    if japan
        return NB2.(fitted.prediction.means, fitted.parameters["japan_nb2_shape"])
    end
    probabilities = conditional_test_positivity.(fitted.prediction.means, exposures)
    return BetaBinomialPositivity.(probabilities, fitted.parameters["pcr_concentration"])
end

function calibration_score(observations, models, calibration, tuning, configuration)
    train_observations, train_models = observations[calibration], models[calibration]
    bounds = Tuple(configuration["log_bounds"])
    tolerance = configuration["score_atol"]
    japan = first(models) isa NB2
    derivatives = japan ? [sum(RSVSeasonality._observation_scale_score(observation, model, exp(bound))
                              for (observation, model) in zip(train_observations, train_models)) for bound in bounds] : Float64[]
    result = Dict{String,Any}("score_at_log_bounds" => derivatives, "calibration_weeks" => length(calibration))
    fit = try
        Cal.fit_multiplier(train_observations, train_models; log_bounds=bounds, score_atol=tolerance)
    catch error
        japan && error isa ArgumentError &&
            error.msg == "the calibration score root lies outside the open log-scale bounds" || rethrow()
        @assert all(>=(0), derivatives) || all(<=(0), derivatives)
        result["available"] = false
        return result
    end
    logm = fit.log_multiplier
    if japan
        @assert first(bounds) < logm < last(bounds)
        adjusted = scale_observation.(models[tuning], exp(logm))
    else
        @assert 0 <= fit.log_likelihood_upper_bound - fit.log_likelihood <= tolerance
        adjusted = scale_beta_binomial_odds.(models[tuning], logm)
    end
    @assert fit.log_likelihood >= total_loglikelihood(train_observations, train_models) - tolerance
    result["available"] = true
    result["calibrated"] = total_loglikelihood(observations[tuning], adjusted)
    merge!(result, Dict(string(key) => value for (key, value) in pairs(fit)))
    return result
end

close_to(value, reference) = isapprox(value, reference; atol=1e-9, rtol=0)

function compare_windows(demography, weather_csv, training_csv, tuning_csv, early_a, early_b,
                         later_fits, earlier_reference, later_reference, output)
    @assert !ispath(output)
    started = now(UTC)
    observations_file = RetainedObservationFiles(demography, training_csv, tuning_csv)
    input = fit_observations(observations_file, "baseline", IDS; tuning=true)
    weather = Geo.read_weather(weather_csv)
    early_record = TOML.parsefile(joinpath(earlier_reference, "run.toml"))
    late_record = TOML.parsefile(joinpath(later_reference, "run.toml"))
    early_week_file = joinpath(earlier_reference, "weeks.csv")
    late_score_file = joinpath(later_reference, "scores.csv")
    @assert digest(early_week_file) == early_record["weekly_scores_sha256"]
    @assert digest(late_score_file) == late_record["scores_sha256"]
    @assert all(late_record[key] == value for (key, value) in input.digests)
    early_weeks = plain_csv(read(early_week_file, String))
    late_scores = plain_csv(read(late_score_file, String))
    pair_rows = []
    role_rows = []
    records = []
    for (target, name) in FOLDS
        retained = Geo.retained_locations(target)
        japan = Geo.is_japan(target)
        donor = only(filter(id -> Geo.is_japan(id) == japan, retained))
        rows = filter(row -> row["location_id"] == target, input.rows)
        all_cal = findall(row -> row["strict_period"] == "train", rows)
        early_cal = filter(i -> rows[i]["week_end"] <= "2015-12-31", all_cal)
        tuning = findall(row -> row["strict_period"] == "tune", rows)
        @assert length(early_cal) == 155 && length(all_cal) == (japan ? 207 : 208) && length(tuning) == 52
        exposures = [parse(Int, row["denominator"]) for row in rows]
        counts = [parse(Int, row["count"]) for row in rows]
        observations = japan ? JapanObservation.(counts, SentinelSites.(exposures, ReportingUnknown)) :
                               USObservation.(PCR, counts, ReportedTests.(PCR, exposures))
        weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
        days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
        configuration_path = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
        configuration = TOML.parsefile(configuration_path)
        @assert configuration["target"] == target && configuration["screen"] == "baseline"
        early_pin = early_record["targets"][target]
        late_pin = only(filter(fold -> fold["target"] == target, late_record["folds"]))
        @assert early_pin["donor"] == late_pin["donor"] == donor
        @assert digest(configuration_path) == late_pin["calibration_configuration_sha256"]
        for donor_year in END_YEARS
            reference = weather_reference_at_origin(weather, retained, donor_year)
            predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
            @assert predictor.demography_sha256 == early_pin["demography_sha256"] == late_pin["demography_sha256"]
            scored = map(ROLES) do (model, role)
                prior = if donor_year == 2015
                    only(filter(row -> row["model"] == model, early_pin["roles"]))
                else
                    only(filter(row -> row["role"] == role, late_pin["roles"]))
                end
                early_fits = target in ("JP-47", "hhs1") ? early_a : early_b
                fitdir = donor_year == 2015 ? joinpath(early_fits, target, model) : joinpath(later_fits, "hold-$name", model)
                run_path, params_path = joinpath(fitdir, "run.toml"), joinpath(fitdir, "parameters.toml")
                @assert digest(run_path) == prior["fit"]["run_sha256"]
                @assert digest(params_path) == prior["fit"]["parameters_sha256"]
                fit, parameters = TOML.parsefile(run_path), TOML.parsefile(params_path)
                @assert fit["training_only"] && !fit["synthetic"] && fit["history_max"] == HISTORY_MAX == 0.02
                @assert fit["training_bounds"] == ["2013-01-01", "$donor_year-12-31"]
                @assert fit["weather_sha256"] == Geo.REGIONAL_SHA
                @assert fit["weather_mean"] == vec(reference.centre) && fit["weather_sd"] == vec(reference.scale)
                @assert blind_fit_role(fit, retained) == role
                row = only(training_fit_panel([predictor], fit["variant"]))
                prediction = fixed_fit_predictions(row, parameters, fit; site_counts=exposures, fitted_location=donor)
                @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
                models = observation_models(japan, (; prediction, parameters), exposures)
                blind = total_loglikelihood(observations[tuning], models[tuning])
                window_scores = map((early_cal, all_cal), END_YEARS) do calibration, cal_year
                    score = calibration_score(observations, models, calibration, tuning, configuration)
                    if target == "JP-47" && donor_year == 2015 && model == "linear"
                        bounds = Tuple(configuration["log_bounds"])
                        @assert !score["available"] && last(score["score_at_log_bounds"]) > 0
                        scale = fit_observation_scale(observations[calibration], models[calibration];
                                                      log_bounds=(last(bounds), 8.0))
                        score["diagnostic_log_root"] = log(scale)
                        @assert 4 < score["diagnostic_log_root"] < 8
                    end
                    if donor_year == 2015 && cal_year == 2015
                        expected = filter(row -> row["target"] == target && row["year"] == "2017" && row["model"] == model, early_weeks)
                        @assert [(r["week_start"], r["week_end"]) for r in expected] ==
                            [(rows[i]["week_start"], rows[i]["week_end"]) for i in tuning]
                        @assert close_to(blind, sum(parse(Float64, row["blind"]) for row in expected))
                        @assert score["available"] == prior["calibration"]["available"]
                        if score["available"]
                            @assert close_to(score["log_multiplier"], prior["calibration"]["log_multiplier"])
                            @assert close_to(score["calibrated"], sum(parse(Float64, row["calibrated"]) for row in expected))
                        else
                            @assert all(close_to.(score["score_at_log_bounds"], prior["calibration"]["score_at_log_bounds"]))
                        end
                    elseif donor_year == 2016
                        omission = cal_year == 2015 ? "2016" : "0"
                        expected = only(filter(row -> row["target"] == target && row["role"] == role &&
                                                      row["omitted_year"] == omission, late_scores))
                        @assert score["available"] && close_to(blind, parse(Float64, expected["blind"]))
                        @assert close_to(score["log_multiplier"], parse(Float64, expected["log_multiplier"]))
                        @assert close_to(score["calibrated"], parse(Float64, expected["calibrated"]))
                    end
                    push!(role_rows, (target, donor, donor_year, cal_year, model, length(calibration), length(tuning), blind,
                        score["available"], get(score, "log_multiplier", ""), get(score, "calibrated", ""),
                        japan ? first(score["score_at_log_bounds"]) : "", japan ? last(score["score_at_log_bounds"]) : ""))
                    return merge(score, Dict("calibration_through" => cal_year))
                end
                push!(records, Dict("target" => target, "donor" => donor, "fit_through" => donor_year, "model" => model,
                                   "fit_run_sha256" => digest(run_path), "fit_parameters_sha256" => digest(params_path),
                                   "blind" => blind, "windows" => collect(window_scores)))
                return (; blind, window_scores)
            end
            for (idx, cal_year) in enumerate(END_YEARS)
                harmonic, linear = [entry.window_scores[idx] for entry in scored]
                paired = harmonic["available"] && linear["available"]
                push!(pair_rows, (target, donor, donor_year, cal_year, harmonic["calibration_weeks"], length(tuning),
                                  scored[2].blind - scored[1].blind, paired,
                                  paired ? linear["calibrated"] - harmonic["calibrated"] : ""))
            end
        end
    end
    mkdir(output)
    open(joinpath(output, "pairs.csv"), "w") do io
        csv(io, "target", "donor", "fit_through", "calibration_through", "calibration_weeks", "tuning_weeks",
            "blind_gain", "pair_available", "calibrated_gain")
        foreach(row -> csv(io, row...), pair_rows)
    end
    open(joinpath(output, "roles.csv"), "w") do io
        csv(io, "target", "donor", "fit_through", "calibration_through", "model", "calibration_weeks", "tuning_weeks",
            "blind", "available", "log_multiplier", "calibrated", "score_at_lower_bound", "score_at_upper_bound")
        foreach(row -> csv(io, row...), role_rows)
    end
    run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION), "synthetic" => false,
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "screen" => "baseline",
        "weather_sha256" => Geo.REGIONAL_SHA, input.digests...,
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "pairs_sha256" => digest(joinpath(output, "pairs.csv")), "roles_sha256" => digest(joinpath(output, "roles.csv")),
        "reference_early_record_sha256" => digest(joinpath(earlier_reference, "run.toml")),
        "reference_late_record_sha256" => digest(joinpath(later_reference, "run.toml")), "roles" => records)
    open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
end

BLAS.set_num_threads(1)
compare_windows(ARGS...)
JULIA
```

</details>

The command writes `pairs.csv` with the eligible paired scores, `roles.csv` with each model’s score, multiplier and Japan bound derivatives, and `run.toml` with the input, fit and score digests and calibration diagnostics. For the two ineligible Okinawa linear cases, the record also stores the root on the wider diagnostic bracket. It uses the same calibration observations and fixed predictions.

The original comparison ran at 07:00 London on 18 December 2026. The wider-bracket replay ran in the 10:00 London slot.
