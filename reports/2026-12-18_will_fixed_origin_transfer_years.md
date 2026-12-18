# Same-country transfer in 2016 and 2017 with fits through 2015

Empirical. With the donor fits and target reporting multipliers held fixed, HHS Region 1’s linear-weather gain changed from −24.79 log units blind in 2016 to +2.01 in 2017. The calibrated gain increased from +15.88 to +68.33. Calibration reversed the ranking in 2016. In 2017 linear weather led in both modes. Okinawa favored harmonics in both years and its calibrated pair was unavailable because the saved linear NB2 root falls above the upper bound. This comparison informs the paired scoring and calibration eligibility choices for M4. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Target scores

Each gain is linear minus harmonics in summed weekly log predictive mass on the complete native weeks shared by the two roles within that year. Japan has 51 such weeks in 2016 and 52 in 2017. Each US region has 52 in both years.

| Same-country target | 2016 blind | 2016 calibrated | 2017 blind | 2017 calibrated |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +866.41 | +1,033.18 | +394.57 | +472.85 |
| Okinawa | −725.17 | Unavailable | −1,568.45 | Unavailable |
| HHS Region 1 | −24.79 | +15.88 | +2.01 | +68.33 |
| HHS Region 5 | +405.93 | +114.70 | +397.12 | +216.01 |

The linear-weather rankings in Hokkaido and Region 5 persist across years and modes. Region 1’s calibration lowers both model scores in both years. The larger loss for harmonics raises the linear-minus-harmonics gain. In the comparison that fits and calibrates through 2016, Region 1 has a blind loss of −18.72 and a calibrated gain of +15.26 on the same 2017 weeks, and Okinawa has two eligible fitted multipliers. Holding the earlier fits and multipliers fixed shows which changes occur with the scoring year alone. The scoring-year difference includes a different forecast horizon, daily weather and demography, exposures and outcomes. [Comparison that changes the fitting and calibration windows](https://github.com/will-s-hart/rsv-seasonality/pull/456) · [Through-2016 comparison](https://github.com/will-s-hart/rsv-seasonality/pull/448)

## Settings and checks

The eight saved fits each use 465 complete retained 2013–2015 weeks and meet the `1e-4` gradient cutoff. Each target uses the other location in its country as the donor. The early weather standardization uses the same three retained locations and 2013–2015 days as the saved fits. The target multipliers come from the earlier calibration records, based on 155 complete target weeks through 2015. The procedure propagates daily states through the end of 2017 and applies the same model parameters, reporting rule and multiplier in both scoring years. No optimizer or multiplier search runs in this comparison.

The experiment checks that each fit and its parameters match the digests in the producing calibration record. It verifies the target’s early-calibration input digest, the complete 2016 input digest and the fitted weather reference. The saved 2016 native-week keys, finite weekly masses and per-model totals all reproduce exactly, including the available Okinawa harmonic scale as an individual result. The paired Okinawa calibrated score is unavailable in both years. A second run gives identical weekly and summary CSVs. This sensitivity stops after applying the fixed early fits to the two pre-freeze scoring years, and the freeze proposal defines the primary fold procedure for M5. [Earlier Okinawa and Region 1 fits](https://github.com/will-s-hart/rsv-seasonality/blob/2885fa34735246c32d62655eea529cdc4f120713/reports/2026-12-18_will_earlier_geographic_calibration.md) · [Earlier Hokkaido and Region 5 fits](https://github.com/will-s-hart/rsv-seasonality/blob/5c0f12026276978af7d64f638e1eb17c371b8e82/reports/2026-12-18_will_earlier_geographic_eligibility.md)

## Reproduction

Run from the repository root at `2409e8b320d89b2f9411be2ef62f035639aaaf03` with Julia 1.12.6 and the pinned pilot-profile environment. Set `TRAINING_EXPORT` and `TUNING_EXPORT` to the isolated all-location baseline exports used in #432. Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs. Set `FIRST_SAVED` to the earlier Okinawa and Region 1 output directory and `SECOND_SAVED` to the earlier Hokkaido and Region 5 output directory. Each directory contains the respective target’s saved harmonic and linear fits and its `<target>-scores/` calibration and scoring record. Set `RUN_SCRATCH` to a new scratch directory. [Training and tuning export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Reproduction commands</summary>

```sh
set -eu
mkdir "$RUN_SCRATCH"
EXPORTS="$RUN_SCRATCH/exports"
OUTPUT="$RUN_SCRATCH/output"
mkdir -p "$EXPORTS"
for target in JP-01 JP-47 hhs1 hhs5; do
  awk -F, -v target="$target" 'NR == 1 || ($1 == target && $6 <= "2015-12-31")' \
    "$TRAINING_EXPORT" > "$EXPORTS/$target-calibration.csv"
  awk -F, -v target="$target" 'BEGIN { OFS="," } NR == 1 { print; next }
    $1 == target && $5 >= "2016-01-01" && $6 <= "2016-12-31" { $9="tune"; print }' \
    "$TRAINING_EXPORT" > "$EXPORTS/$target-2016.csv"
  awk -F, -v target="$target" 'NR == 1 || $1 == target' \
    "$TUNING_EXPORT" > "$EXPORTS/$target-2017.csv"
done

cat > "$RUN_SCRATCH/score.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))

const CALIBRATION_PERIOD = Date(2013, 1, 1):Day(1):Date(2015, 12, 31)
const YEARS = (2016, 2017)
const TARGETS = ("JP-01", "JP-47", "hhs1", "hhs5")
const MODELS = ("harmonic", "linear")
const BOUNDS = string.([first(CALIBRATION_PERIOD), last(CALIBRATION_PERIOD)])

function target_rows(path, target, year)
    period = Date(year, 1, 1):Day(1):Date(year, 12, 31)
    rows = retained_observation_rows(read(path, String), (target,), "tune", period)
    n = (Geo.is_japan(target) && year == 2016) ? 51 : 52
    @assert length(rows) == n
    return rows
end

week_keys(rows) = [(row["week_start"], row["week_end"]) for row in rows]

function score_fixed_transfer(demography, weather_path, exports, first_saved, second_saved, output)
    started = now(UTC)
    @assert !ispath(output)
    weather = Geo.read_weather(weather_path)
    result = []
    weekly = []
    target_records = Dict{String,Any}()
    max_replay_error = 0.0
    for target in TARGETS
        saved = target in ("JP-47", "hhs1") ? first_saved : second_saved
        previous = joinpath(saved, "$target-scores")
        previous_record = TOML.parsefile(joinpath(previous, "run.toml"))
        retained = Geo.retained_locations(target)
        japan = Geo.is_japan(target)
        donor = only(filter(id -> Geo.is_japan(id) == japan, retained))
        @assert previous_record["donor"] == donor && previous_record["target"] == target
        @assert previous_record["calibration_bounds"] == BOUNDS && previous_record["screen"] == "baseline"
        @assert previous_record["scoring_bounds"] == ["2016-01-01", "2016-12-31"]
        calibration_path = joinpath(exports, "$target-calibration.csv")
        @assert digest(calibration_path) == previous_record["calibration_observations_sha256"]
        paths = [joinpath(exports, "$target-$year.csv") for year in YEARS]
        @assert digest(first(paths)) == previous_record["scoring_observations_sha256"]
        rows_by_year = target_rows.(paths, Ref(target), YEARS)
        rows = vcat(rows_by_year...)
        slices = (1:length(rows_by_year[1]), length(rows_by_year[1])+1:length(rows))
        original_csv = joinpath(previous, "weeks.csv")
        @assert digest(original_csv) == previous_record["weekly_scores_sha256"]
        old_rows = plain_csv(read(original_csv, String))
        @assert length(old_rows) == 2 * length(rows_by_year[1])
        reference_matrix = reduce(hcat, [Geo.weather_matrix(weather[id], CALIBRATION_PERIOD) for id in retained])
        centre = mean(reference_matrix; dims=2)
        scale = std(reference_matrix; dims=2, corrected=false)
        reference = (; centre, scale, standardised=(reference_matrix .- centre) ./ scale)
        days = Geo.opening(target):Day(1):Date(last(YEARS), 12, 31)
        weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
        predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
        @assert predictor.demography_sha256 == previous_record["demography_sha256"]
        @assert previous_record["weather_sha256"] == Geo.REGIONAL_SHA
        exposures = [parse(Int, row["denominator"]) for row in rows]
        counts = [parse(Int, row["count"]) for row in rows]
        observations = if japan
            JapanObservation.(counts, SentinelSites.(exposures, ReportingUnknown))
        else
            USObservation.(PCR, counts, ReportedTests.(PCR, exposures))
        end
        scores = map(enumerate(MODELS)) do (index, model)
            saved_role = only(filter(role -> role["scores"]["model"] == model, previous_record["roles"]))
            run_path = joinpath(saved, target, model, "run.toml")
            params_path = joinpath(saved, target, model, "parameters.toml")
            @assert digest(run_path) == saved_role["fit"]["run_sha256"]
            @assert digest(params_path) == saved_role["fit"]["parameters_sha256"]
            run, parameters = TOML.parsefile(run_path), TOML.parsefile(params_path)
            @assert run["training_only"] && !run["synthetic"] && run["target"] == target
            @assert run["training_bounds"] == BOUNDS && run["weather_sha256"] == Geo.REGIONAL_SHA
            @assert run["weather_mean"] == vec(centre) && run["weather_sd"] == vec(scale)
            @assert run["history_max"] == HISTORY_MAX == 0.02
            @assert blind_fit_role(run, retained) == (index == 1 ? "baseline" : "comparison")
            model_row = only(training_fit_panel([predictor], run["variant"]))
            prediction = fixed_fit_predictions(model_row, parameters, run;
                                               site_counts=exposures, fitted_location=donor)
            @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
            distributions = if japan
                NB2.(prediction.means, parameters["japan_nb2_shape"])
            else
                probability = conditional_test_positivity.(prediction.means, exposures)
                BetaBinomialPositivity.(probability, parameters["pcr_concentration"])
            end
            calibration = saved_role["calibration_fit"]
            adjusted = if !calibration["available"]
                nothing
            elseif japan
                scale_observation.(distributions, exp(calibration["log_multiplier"]))
            else
                scale_beta_binomial_odds.(distributions, calibration["log_multiplier"])
            end
            blind = observation_loglikelihood.(observations, distributions)
            calibrated = adjusted === nothing ? nothing : observation_loglikelihood.(observations, adjusted)
            @assert all(isfinite, blind) && (calibrated === nothing || all(isfinite, calibrated))
            previous_weeks = filter(row -> row["model"] == model, old_rows)
            @assert week_keys(previous_weeks) == week_keys(rows_by_year[1])
            for (i, row) in enumerate(previous_weeks)
                max_replay_error = max(max_replay_error, abs(blind[i] - parse(Float64, row["blind"])))
                if calibrated === nothing
                    @assert isempty(row["calibrated"])
                else
                    max_replay_error = max(max_replay_error, abs(calibrated[i] - parse(Float64, row["calibrated"])))
                end
            end
            @assert isapprox(sum(blind[slices[1]]), saved_role["scores"]["blind"]; rtol=0, atol=1e-9)
            if calibrated !== nothing
                @assert isapprox(sum(calibrated[slices[1]]), saved_role["scores"]["calibrated"]; rtol=0, atol=1e-9)
            end
            for (year, indices) in zip(YEARS, slices), i in indices
                push!(weekly, (target, year, model, rows[i]["week_start"], rows[i]["week_end"],
                               blind[i], calibrated === nothing ? "" : calibrated[i]))
            end
            return (; blind, calibrated)
        end
        pair_eligible = all(score -> score.calibrated !== nothing, scores)
        @assert pair_eligible == previous_record["calibrated_pair_available"]
        for (year, indices) in zip(YEARS, slices)
            harmonic_blind = sum(scores[1].blind[indices])
            linear_blind = sum(scores[2].blind[indices])
            harmonic_calibrated = pair_eligible ? sum(scores[1].calibrated[indices]) : ""
            linear_calibrated = pair_eligible ? sum(scores[2].calibrated[indices]) : ""
            gain = pair_eligible ? linear_calibrated - harmonic_calibrated : ""
            push!(result, (target, donor, year, length(indices), harmonic_blind, linear_blind,
                           linear_blind - harmonic_blind, harmonic_calibrated, linear_calibrated, gain))
        end
        target_records[target] = Dict("donor" => donor, "calibrated_pair_available" => pair_eligible,
            "calibration_observations_sha256" => digest(calibration_path),
            "scoring_observations_sha256" => Dict(string(y) => digest(p) for (y, p) in zip(YEARS, paths)),
            "source_calibration_record_sha256" => digest(joinpath(previous, "run.toml")),
            "source_2016_weeks_sha256" => digest(original_csv),
            "demography_sha256" => predictor.demography_sha256,
            "roles" => [Dict("model" => role["scores"]["model"], "fit" => role["fit"],
                             "calibration" => role["calibration_fit"]) for role in previous_record["roles"]])
    end
    @assert max_replay_error <= 1e-9
    mkdir(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, "target", "donor", "year", "weeks", "harmonic_blind", "linear_blind", "blind_gain",
            "harmonic_calibrated", "linear_calibrated", "calibrated_gain")
        foreach(row -> csv(io, row...), result)
    end
    open(joinpath(output, "weeks.csv"), "w") do io
        csv(io, "target", "year", "model", "week_start", "week_end", "blind", "calibrated")
        foreach(row -> csv(io, row...), weekly)
    end
    record = Dict("commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION), "synthetic" => false,
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "screen" => "baseline", "weather_sha256" => Geo.REGIONAL_SHA,
        "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"), "calibration_bounds" => BOUNDS,
        "scoring_years" => collect(YEARS), "max_2016_weekly_replay_error" => max_replay_error,
        "scores_sha256" => digest(joinpath(output, "scores.csv")), "weekly_scores_sha256" => digest(joinpath(output, "weeks.csv")),
        "targets" => target_records)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
    println("Maximum difference from the original 2016 weekly log masses: ", max_replay_error)
end

BLAS.set_num_threads(1)
score_fixed_transfer(ARGS...)
JULIA

OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
  julia --startup-file=no --threads=1 --project=environments/pilot-profile "$RUN_SCRATCH/score.jl" \
  "$DEMOGRAPHY" "$WEATHER" "$EXPORTS" "$FIRST_SAVED" "$SECOND_SAVED" "$OUTPUT"
```

</details>

The command writes per-year paired totals to `scores.csv`, per-week log masses to `weeks.csv` and the fit, calibration and input digests to `run.toml`. The score files have SHA-256 values `9467769e8bd241d6a1012f6604e13efa9cfbb7ff5ca9f263639675a882ad3cbb` and `7a03367356d385894b119f1d82817e0ea2276868d5cf8ff2382c62d939a03403`, respectively.
