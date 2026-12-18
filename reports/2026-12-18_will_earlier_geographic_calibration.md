# Same-country calibration on 2016 with fits through 2015

Empirical. HHS Region 1 repeated the 2017 model-ranking reversal. The linear minus harmonics score moved from −24.79 log units blind to +15.88 after calibration, with lower absolute scores for both models. Okinawa's calibrated pair was unavailable because the linear model's NB2 calibration score root was above the upper log-multiplier bound. This sensitivity informs the blind and calibrated fold scoring item in the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [2017 comparison](2026-12-17_will_same_country_calibration_tuning.md) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| 2016 target | Same-country donor | Common weeks | Blind harmonic | Blind linear | Blind gain | Calibrated harmonic | Calibrated linear | Calibrated gain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa | Hokkaido | 51 | −1,989.25 | −2,714.42 | −725.17 | Unavailable | Unavailable | Unavailable |
| HHS Region 1 | HHS Region 5 | 52 | −141.69 | −166.48 | −24.79 | −205.13 | −189.24 | +15.88 |

HHS Region 1's fitted odds multipliers were 0.41944 for harmonics and 0.38215 for linear weather. Both were interior to the log bounds `[-4, 4]`, with gaps to the beta-binomial calibration likelihood upper bound below `1e-6` log units. The corresponding 2016 score changes were −63.44 and −22.76 log units. The reversal follows from the larger loss in harmonics.

Okinawa's harmonic multiplier was 9.42641, with an individual calibrated score of −625.84. The linear fit's NB2 calibration derivative was +4,679.22 at log multiplier −4 and +210.95 at +4. The positive derivative at the upper bound rules out an interior maximum for this concave calibration objective. The approved rule requires both multipliers for a paired result. In the published 2017 comparison, both Okinawa roles had interior roots and the gain moved from −109.59 blind to +141.26 calibrated. The earlier comparison changes both the training endpoint and the scoring year, so it cannot attribute the difference to either change alone.

## Fit and calibration settings

Each fold fits 465 complete baseline native weeks through 2015, 155 per retained location. The three retained locations contribute equal numbers of training days to the weather reference. Both variants use zero weather lag, the 0.02 opening prehistory cap, NB2 with sentinel-site exposure and weekly beta-binomial PCR conditional on reported tests. Each fit uses eight seeded starts and the corresponding provisional fold recipe. The target contributes a separate 155 complete 2013–2015 weeks for calibration. Parameters and multipliers are then fixed on the complete 2016 target weeks. The comparison uses the same-country blind donor and reporting rules from the 2017 comparison. [Earlier temporal split](2026-12-17_will_early_temporal_score_sensitivity.md) · [Provisional settings](../configs/frozen/README.md)

| Held target | Fit | Retained training log likelihood | Selected maximum absolute gradient | Best-three seeded objective spread |
| --- | --- | ---: | ---: | ---: |
| Okinawa | Harmonics | −1,631.31 | `7.86e-5` | `1.97e-8` |
| Okinawa | Linear | −1,729.82 | `6.54e-11` | `1.29e-7` |
| HHS Region 1 | Harmonics | −1,845.17 | `8.37e-10` | `1.67e-6` |
| HHS Region 1 | Linear | −2,028.42 | `1.40e-10` | `9.52e-8` |

All four selected fits meet the `1e-4` gradient criterion. A second score pass reproduced the HHS Region 1 totals and all weekly log masses byte-for-byte. The experiment stops at the earlier 2016 comparison for the two targets where 2017 rankings reversed.

## Reproduction

Use Julia 1.12.6 with the pinned fitting environment from the repository root. Set `TRAINING_EXPORT` to the isolated baseline `--target none --purpose training` export for 2013–2016, `DEMOGRAPHY` and `WEATHER` to the pinned pilot inputs, and `REPLAY` and `OUTPUT` to new directories. The fit processes receive only their three retained locations through 2015. The scoring processes receive the single target's earlier calibration and separate 2016 scoring files after the fits have been saved. [Observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Input pins](../data/README.md#pilot-release-receipt-index)

<details>
<summary>Reproduction commands</summary>

```sh
set -eu
mkdir "$REPLAY" "$OUTPUT"

cat > "$REPLAY/fit.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
BLAS.set_num_threads(1)

const EARLY_TRAINING = Date(2013, 1, 1):Day(1):Date(2015, 12, 31)
const EARLY_SCORING = Date(2016, 1, 1):Day(1):Date(2016, 12, 31)
early_bounds(period) = string.([first(period), last(period)])

function early_weather_reference(weather, retained)
    reference = reduce(hcat, [Geo.weather_matrix(weather[id], EARLY_TRAINING) for id in retained])
    centre = mean(reference; dims=2)
    scale = std(reference; dims=2, corrected=false)
    return (; centre, scale, standardised=(reference .- centre) ./ scale)
end

function early_predictor(id, rows, through, weather, reference, demography)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(id):Day(1):through
    return pilot_predictor_row(id, days, weeks, weather, reference, 0, demography)
end

function early_observation(id, row)
    count = parse(Int, row["count"])
    exposure = parse(Int, row["denominator"])
    return Geo.is_japan(id) ? JapanObservation(count, SentinelSites(exposure, ReportingUnknown)) :
                              USObservation(PCR, count, ReportedTests(PCR, exposure))
end

function early_training_panel(rows, retained, weather, reference, demography)
    map(retained) do id
        selected = filter(row -> row["location_id"] == id, rows)
        @assert length(selected) == 155
        predictor = early_predictor(id, selected, last(EARLY_TRAINING), weather, reference, demography)
        observations = [early_observation(id, row) for row in selected]
        constants = if Geo.is_japan(id)
            zeros(length(observations))
        else
            [observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
             for obs in observations]
        end
        return (; predictor..., observations, constants)
    end
end

function early_fit(demography, training_path, weather_path, target, output)
    @assert !ispath(output) && HISTORY_MAX == 0.02
    name = Dict("JP-47" => "okinawa", "hhs1" => "hhs1")[target]
    retained = Geo.retained_locations(target)
    rows = retained_observation_rows(read(training_path, String), retained, "train", EARLY_TRAINING)
    weather = Geo.read_weather(weather_path)
    reference = early_weather_reference(weather, retained)
    panel = early_training_panel(rows, retained, weather, reference, demography)
    mkdir(output)
    for model in ("harmonic", "linear")
        config_path = joinpath(ROOT, "configs", "frozen", "$model-hold-$name.toml")
        configuration = read_training_fit_configuration(config_path)
        settings = configuration.config
        (; variant, japan_law, pcr_law, starts, maximum_iterations, seed) =
            (; (Symbol(k) => v for (k, v) in settings)...)
        @assert settings["locations"] == collect(retained) && settings["lag_days"] == 0
        specialized = training_fit_panel(panel, variant)
        started = now(UTC)
        println("Fitting ", target, " ", variant, " on ", length(rows), " weeks")
        flush(stdout)
        fit, runs = unrestricted_training_fit(specialized, japan_law, pcr_law;
                                               starts, iterations=maximum_iterations, seed)
        objectives = sort!([-run.score for run in runs])
        record = merge(settings, Dict{String,Any}(
            "commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
            "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
            "started_at_utc" => started, "finished_at_utc" => now(UTC),
            "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
            "training_observations_sha256" => digest(training_path), "weather_sha256" => Geo.REGIONAL_SHA,
            "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
            "training_bounds" => early_bounds(EARLY_TRAINING), "training_only" => true,
            "synthetic" => false, "target" => target, "threads" => Threads.nthreads(),
            "recipe_source_sha256" => configuration.sha256,
            "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
            "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
            "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
            "pcr_concentration_bounds" => collect(KAPPA_BOUNDS), "pcr_background" => "reported_tests",
            "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
            "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
            "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
            "prehistory_days" => HISTORY_DAYS, "gradient_tolerance" => 1e-4,
            "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
            "best_three_objective_spread" => objectives[3] - objectives[1],
        ))
        total = write_training_fit(mkdir(joinpath(output, model)), specialized, fit, runs, record)
        println("Training log likelihood = ", total, ", maximum gradient = ", fit.gradient_maximum)
        flush(stdout)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    early_fit(ARGS...)
end
JULIA

cat > "$REPLAY/score.jl" <<'JULIA'
include(joinpath(@__DIR__, "fit.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration

function paired_target_scores(demography, weather_path, target, calibration_path, scoring_path, fit_path, output)
    @assert !ispath(output)
    started = now(UTC)
    name = Dict("JP-47" => "okinawa", "hhs1" => "hhs1")[target]
    calibration = retained_observation_rows(read(calibration_path, String), (target,), "train", EARLY_TRAINING)
    scoring = retained_observation_rows(read(scoring_path, String), (target,), "tune", EARLY_SCORING)
    @assert length(calibration) == 155 && length(scoring) == (Geo.is_japan(target) ? 51 : 52)
    rows = vcat(calibration, scoring)
    calibration_keys = 1:length(calibration)
    score_keys = length(calibration)+1:length(rows)
    observations = [early_observation(target, row) for row in rows]
    exposure = [parse(Int, row["denominator"]) for row in rows]
    retained = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    weather = Geo.read_weather(weather_path)
    reference = early_weather_reference(weather, retained)
    predictor = early_predictor(target, rows, last(EARLY_SCORING), weather, reference, demography)
    cal_config_path = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    cal_config = TOML.parsefile(cal_config_path)
    @assert cal_config["target"] == target && cal_config["screen"] == "baseline"
    bounds = Tuple(cal_config["log_bounds"])
    tolerance = cal_config["score_atol"]

    model_results = map(("harmonic", "linear")) do model
        run_path = joinpath(fit_path, model, "run.toml")
        parameters_path = joinpath(fit_path, model, "parameters.toml")
        run = TOML.parsefile(run_path)
        parameters = TOML.parsefile(parameters_path)
        @assert run["training_only"] && !run["synthetic"] && run["target"] == target
        @assert run["training_bounds"] == early_bounds(EARLY_TRAINING)
        @assert run["locations"] == collect(retained) && Set(keys(parameters["locations"])) == Set(retained)
        @assert run["weather_mean"] == vec(reference.centre) && run["weather_sd"] == vec(reference.scale)
        @assert run["weather_sha256"] == Geo.REGIONAL_SHA && run["history_max"] == HISTORY_MAX
        gradient = run["selected_fit"]["gradient_maximum"]
        if gradient <= 1e-4
            @assert blind_fit_role(run, retained) == (model == "harmonic" ? "baseline" : "comparison")
        else
            @warn "Transfer score uses a diagnostic fit outside the gradient cutoff" target model gradient
        end
        model_row = only(training_fit_panel([predictor], run["variant"]))
        prediction = fixed_fit_predictions(model_row, parameters, run;
                                           site_counts=exposure, fitted_location=donor)
        @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
        if Geo.is_japan(target)
            models = NB2.(prediction.means, parameters["japan_nb2_shape"])
            adjust = (law, logm) -> scale_observation(law, exp(logm))
        else
            probability = conditional_test_positivity.(prediction.means, exposure)
            models = BetaBinomialPositivity.(probability, parameters["pcr_concentration"])
            adjust = scale_beta_binomial_odds
        end
        observed_cal = observations[calibration_keys]
        models_cal = models[calibration_keys]
        train_blind = total_loglikelihood(observed_cal, models_cal)
        fit = try
            Cal.fit_multiplier(observed_cal, models_cal; log_bounds=bounds, score_atol=tolerance)
        catch error
            Geo.is_japan(target) && error isa ArgumentError &&
                error.msg == "the calibration score root lies outside the open log-scale bounds" || rethrow()
            nothing
        end
        blind_masses = observation_loglikelihood.(observations[score_keys], models[score_keys])
        blind = sum(blind_masses)
        if fit === nothing
            scores_at_bounds = [sum(RSVSeasonality._observation_scale_score(obs, law, exp(log_bound))
                                    for (obs, law) in zip(observed_cal, models_cal)) for log_bound in bounds]
            @assert all(>=(0), scores_at_bounds) || all(<=(0), scores_at_bounds)
            calibration_fit = Dict("available" => false, "score_at_log_bounds" => scores_at_bounds)
            logm = multiplier = train_calibrated = calibrated = change = ""
            calibrated_masses = fill("", length(scoring))
        else
            logm = fit.log_multiplier
            multiplier = exp(logm)
            adjusted = adjust.(models, logm)
            train_calibrated = total_loglikelihood(observed_cal, adjusted[calibration_keys])
            @assert train_calibrated >= train_blind
            @assert isapprox(train_calibrated, fit.log_likelihood; atol=tolerance, rtol=0)
            @assert !Geo.is_japan(target) || !(logm in bounds)
            @assert !hasproperty(fit, :log_likelihood_upper_bound) ||
                    0 <= fit.log_likelihood_upper_bound - fit.log_likelihood <= tolerance
            calibrated_masses = observation_loglikelihood.(observations[score_keys], adjusted[score_keys])
            calibrated = sum(calibrated_masses)
            change = calibrated - blind
            calibration_fit = merge(Dict{String,Any}("available" => true),
                                    Dict(string(key) => value for (key, value) in pairs(fit)))
        end
        table = (; target, donor, model, training_weeks=length(calibration), score_weeks=length(scoring),
                 log_multiplier=logm, multiplier, train_blind, train_calibrated, blind, calibrated,
                 change, gradient, training_log_likelihood=run["selected_fit"]["log_likelihood"],
                 best_three_spread=run["best_three_objective_spread"])
        pins = Dict("run_sha256" => digest(run_path), "parameters_sha256" => digest(parameters_path))
        return (; table, pins, calibration_fit, blind_masses, calibrated_masses)
    end

    mkdir(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, keys(first(model_results).table)...)
        for result in model_results
            csv(io, values(result.table)...)
            println(result.table)
        end
    end
    open(joinpath(output, "weeks.csv"), "w") do io
        csv(io, "model", "week_start", "week_end", "blind", "calibrated")
        for result in model_results, (row, blind, calibrated) in
            zip(scoring, result.blind_masses, result.calibrated_masses)
            csv(io, result.table.model, row["week_start"], row["week_end"], blind, calibrated)
        end
    end
    record = Dict(
        "commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
        "target" => target, "donor" => donor, "screen" => "baseline",
        "calibration_bounds" => early_bounds(EARLY_TRAINING), "scoring_bounds" => early_bounds(EARLY_SCORING),
        "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
        "calibration_observations_sha256" => digest(calibration_path),
        "scoring_observations_sha256" => digest(scoring_path), "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => predictor.demography_sha256, "calibration_config_sha256" => digest(cal_config_path),
        "scores_sha256" => digest(joinpath(output, "scores.csv")),
        "weekly_scores_sha256" => digest(joinpath(output, "weeks.csv")),
        "calibrated_pair_available" => all(result -> result.calibration_fit["available"], model_results),
        "roles" => [Dict("scores" => Dict(pairs(result.table)), "fit" => result.pins,
                         "calibration_fit" => result.calibration_fit) for result in model_results],
    )
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

paired_target_scores(ARGS...)
JULIA

export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
for target in JP-47 hhs1; do
  awk -F, -v target="$target" 'NR == 1 || ($1 != target && $6 <= "2015-12-31")' \
    "$TRAINING_EXPORT" > "$REPLAY/$target-retained.csv"
  awk -F, -v target="$target" 'NR == 1 || ($1 == target && $6 <= "2015-12-31")' \
    "$TRAINING_EXPORT" > "$REPLAY/$target-calibrate.csv"
  awk -F, -v target="$target" 'BEGIN { OFS="," } NR == 1 { print; next }
    $1 == target && $5 >= "2016-01-01" && $6 <= "2016-12-31" { $9="tune"; print }' \
    "$TRAINING_EXPORT" > "$REPLAY/$target-score.csv"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile "$REPLAY/fit.jl" \
    "$DEMOGRAPHY" "$REPLAY/$target-retained.csv" "$WEATHER" "$target" "$OUTPUT/$target"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile "$REPLAY/score.jl" \
    "$DEMOGRAPHY" "$WEATHER" "$target" "$REPLAY/$target-calibrate.csv" \
    "$REPLAY/$target-score.csv" "$OUTPUT/$target" "$OUTPUT/$target-scores"
done
```

</details>

Each fit writes its parameter file, training likelihoods, and run record with all seeded objectives and gradients. Each score directory has paired totals, weekly log masses and a run record with the fit and input digests. The code checks native-week dates and exposures, shared score weeks, population balance and the calibration likelihood criterion.

Run: 2026-12-18 01:00
