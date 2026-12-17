# Pilot temporal comparison with fits through 2014

Empirical. With both models fitted through 2014, linear weather led in Hokkaido and both US regions in all three score years. Harmonics led in Okinawa in 2015 and 2016 by 20.36 and 19.79 log units. Linear weather led there by 25.59 in 2017 with the same parameters. In HHS Region 1, moving the training cutoff from 2014 to 2015 reversed the ranking on the same 52 complete 2016 weeks, moving the linear gain from +26.90 to −23.46. [Through-2015 comparison](https://github.com/will-s-hart/rsv-seasonality/pull/449) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Fixed-fit scores

Each model fitted the same 412 complete native weeks (103 per location) and used a weather reference with 730 days per location and equal location weights. Eight native weeks straddling the 2014/2015 or 2015/2016 boundaries are excluded, with two per location. The original training and tuning exports already exclude the Japan weeks straddling the 2016/2017 boundary. The daily model propagates across the omitted weeks and between score years using the original opening state and fit. Each gain compares linear weather with harmonics on the same weeks.

| Score year | Location | Weeks | Harmonic score | Linear score | Linear gain |
| --- | --- | ---: | ---: | ---: | ---: |
| 2015 | Hokkaido | 51 | −373.85 | −266.30 | +107.55 |
| 2015 | Okinawa | 51 | −207.96 | −228.32 | −20.36 |
| 2015 | HHS Region 1 | 51 | −148.80 | −146.69 | +2.11 |
| 2015 | HHS Region 5 | 51 | −308.01 | −244.02 | +63.99 |
| 2016 | Hokkaido | 51 | −489.00 | −308.32 | +180.67 |
| 2016 | Okinawa | 51 | −206.88 | −226.68 | −19.79 |
| 2016 | HHS Region 1 | 52 | −235.81 | −208.90 | +26.90 |
| 2016 | HHS Region 5 | 52 | −718.16 | −306.92 | +411.25 |
| 2017 | Hokkaido | 52 | −981.99 | −575.99 | +406.00 |
| 2017 | Okinawa | 52 | −278.65 | −253.06 | +25.59 |
| 2017 | HHS Region 1 | 52 | −638.80 | −287.91 | +350.89 |
| 2017 | HHS Region 5 | 52 | −734.76 | −299.11 | +435.65 |

The 2017 ranking favored linear weather everywhere at both early cutoffs and in the official comparison trained through 2016. The size of that gain varies across training origins. The 2016 and 2017 comparisons share native-week support across origins, and updating the cutoff jointly changes the fitted parameters and the weather reference. These earlier forecasts inform interpretation of the M4 score comparison. The 6.14 benchmark pertains to the official tuning design. [Official 2017 scores](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Through-2015 scores](https://github.com/will-s-hart/rsv-seasonality/pull/449)

## Fits and convergence

Both model fits use the baseline screen, Japan NB2 with the sentinel-site offset, US beta-binomial with reported tests, zero weather lag and a 0.02 opening prehistory cap. Eight starts use seed `20261209` and the standard fitting routine. Both selected fits met the `1e-4` gradient cutoff. The linear fit qualified after the routine's polish. Its eight individual start endpoints exceeded the gradient cutoff before that polish. [Provisional defaults](../notes/decisions.md#provisional-defaults-before-the-freeze)

| Model | Training log likelihood | Selected maximum absolute gradient | Best-three seeded objective spread |
| --- | ---: | ---: | ---: |
| Harmonics | −1291.91 | `4.76e-7` | `2.36e-11` |
| Linear weather | −1524.05 | `6.15e-11` | `1.47e-7` |

## Reproduction

Use Julia 1.12.6 from the repository root. Set `TRAINING_EXPORT` and `TUNING_EXPORT` to the isolated, baseline-screened all-location 2013–2016 and 2017 exports. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned daily inputs, `REPLAY` to a new scratch file and `OUTPUT` to a new scratch directory. The command writes both fit records and an aggregate score record. The optional `--score-only` pass reuses the saved fits and writes the aggregate separately. [Fit export conventions](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Demography and weather pins](../data/README.md#pilot-release-receipt-index)

<details>
<summary>Julia command</summary>

```sh
cat > "$REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

@assert length(ARGS) in (5, 6)
demography, source_path, tuning_path, weather_path, output = ARGS[1:5]
score_only = length(ARGS) == 6
@assert !score_only || ARGS[6] == "--score-only"
fit_period = Date(2013, 1, 1):Day(1):Date(2014, 12, 31)
year_period(year) = Date(year, 1, 1):Day(1):Date(year, 12, 31)
period_bounds(period) = string.([first(period), last(period)])
starts, iterations = 8, 1000
@assert HISTORY_MAX == 0.02

inputs = fit_observations(RetainedObservationFiles(demography, source_path, tuning_path),
                          "baseline", IDS; tuning=true)
complete_week(row, period) =
    first(period) <= Date(row["week_start"]) <= Date(row["week_end"]) <= last(period)
training_rows = filter(row -> complete_week(row, fit_period), inputs.rows)
years = 2015:2017
score_periods = Tuple(year_period(year) for year in years)
score_rows = map(period -> filter(row -> complete_week(row, period), inputs.rows), score_periods)
periods = (fit_period, score_periods...)
omitted = filter(row -> !any(period -> complete_week(row, period), periods), inputs.rows)
omitted_keys = [Dict(k => row[k] for k in ("location_id", "week_start", "week_end")) for row in omitted]
for row in omitted
    @assert any(period -> Date(row["week_start"]) < first(period) <= Date(row["week_end"]), score_periods)
end

weather = Geo.read_weather(weather_path)
# One equal-length daily weather series per location.
reference = reduce(hcat, [Geo.weather_matrix(weather[id], fit_period) for id in IDS])
centre, scale = mean(reference; dims=2), std(reference; dims=2, corrected=false)
ref = (; centre, scale, standardised=(reference .- centre) ./ scale)

function early_panel(rows, through)
    map(IDS) do id
        selected = filter(row -> row["location_id"] == id, rows)
        days = Geo.opening(id):Day(1):through
        weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"])
                 for row in selected]
        predictor = pilot_predictor_row(id, days, weeks, weather, ref, 0, demography)
        counts = (parse(Int, row["count"]) for row in selected)
        exposures = (parse(Int, row["denominator"]) for row in selected)
        if Geo.is_japan(id)
            observations = [JapanObservation(count, SentinelSites(sites, ReportingUnknown))
                            for (count, sites) in zip(counts, exposures)]
            # The primary NB2 training mass evaluates the fitted shape directly.
            constants = zeros(length(observations))
        else
            observations = [USObservation(PCR, positives, ReportedTests(PCR, tests))
                            for (positives, tests) in zip(counts, exposures)]
            constants = [observation_loglikelihood(obs, BinomialPositivity(0.5)) +
                         obs.denominator.tests * log(2) for obs in observations]
        end
        (; predictor..., observations, constants, rows=selected)
    end
end

training_panel = early_panel(training_rows, last(fit_period))
started = now(UTC)
settings = Dict{String,Any}(
    "commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
    "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
    inputs.digests..., "omitted_crossing_weeks" => omitted_keys,
    "weather_sha256" => Geo.REGIONAL_SHA, "demography_sha256" =>
        Dict(row.id => row.demography_sha256 for row in training_panel),
    "training_bounds" => period_bounds(fit_period),
    "weather_mean" => vec(centre), "weather_sd" => vec(scale), "locations" => collect(IDS),
    "synthetic" => false, "training_only" => true, "starts" => starts, "seed" => SEED,
    "maximum_iterations" => iterations, "threads" => Threads.nthreads(),
    "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "pcr_background" => "reported_tests",
    "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
    "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
    "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
    "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
    "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
    "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
    "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
    "prehistory_days" => HISTORY_DAYS, "gradient_tolerance" => 1e-4,
    "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
)
variants = ("no_climate", "linear")
if !score_only
    mkpath(dirname(output))
    mkdir(output)
    for variant in variants
        panel = training_fit_panel(training_panel, variant)
        println("Fitting ", variant, " with ", starts, " starts and ", iterations, " iterations")
        fit_started = now(UTC)
        fit, runs = unrestricted_training_fit(panel, settings["japan_law"], settings["pcr_law"];
                                               starts, iterations, seed=SEED)
        objectives = sort([-run.score for run in runs])
        record = merge(settings, Dict(
            "started_at_utc" => fit_started, "finished_at_utc" => now(UTC), "variant" => variant,
            "best_three_objective_spread" => objectives[min(3, length(objectives))] - objectives[1],
        ))
        total = write_training_fit(mkdir(joinpath(output, variant)), panel, fit, runs, record)
        println("Training log likelihood = ", total, ", maximum gradient = ", fit.gradient_maximum)
    end
end

score_output = mkdir(joinpath(output, score_only ? "score-replay" : "scores"))
fit_records = map(variants) do variant
    fit_dir = joinpath(output, variant)
    run_path = joinpath(fit_dir, "run.toml")
    parameters_path = joinpath(fit_dir, "parameters.toml")
    record = TOML.parsefile(run_path)
    parameters = TOML.parsefile(parameters_path)
    for field in ("training_bounds", "training_observations_sha256", "weather_mean", "weather_sd",
                  "weather_sha256", "demography_sha256", "japan_law", "pcr_law", "lag_days")
        @assert record[field] == settings[field]
    end
    (; record, parameters, run_sha256=digest(run_path), parameters_sha256=digest(parameters_path))
end

score_keys(scores) = [(row.location_id, week.week_start, week.week_end)
                      for row in scores for week in row.tuning]
location_path = joinpath(score_output, "locations.csv")
open(location_path, "w") do totals
    csv(totals, "year", "location", "training_weeks", "harmonic_training_ll",
        "linear_training_ll", "score_weeks", "harmonic_score", "linear_score", "linear_gain")
    for (year, period, rows) in zip(years, score_periods, score_rows)
        tuning_rows = [merge(row, Dict("strict_period" => "tune")) for row in rows]
        scoring_panel = early_panel(vcat(training_rows, tuning_rows), last(period))
        yearly = map(variants, fit_records) do variant, fit
            scores = tuning_score_rows(training_fit_panel(scoring_panel, variant), fit.parameters, fit.record)
            @assert isapprox(sum(row.training_log_likelihood for row in scores),
                             fit.record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0)
            scores
        end
        @assert score_keys(yearly[1]) == score_keys(yearly[2])
        for (harmonic, linear) in zip(yearly...)
            @assert harmonic.location_id == linear.location_id
            h = sum(week -> week.log_score, harmonic.tuning)
            l = sum(week -> week.log_score, linear.tuning)
            csv(totals, year, harmonic.location_id, harmonic.training_weeks, harmonic.training_log_likelihood,
                linear.training_log_likelihood, length(linear.tuning), h, l, l-h)
        end
    end
end
record = merge(settings, Dict(
    "training_only" => false, "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "score_bounds" => collect(period_bounds.(score_periods)),
    "locations_sha256" => digest(location_path),
    "fits" => [Dict("variant" => variant, "run_sha256" => fit.run_sha256,
                    "parameters_sha256" => fit.parameters_sha256,
                    "selected_fit" => fit.record["selected_fit"],
                    "start_diagnostics" => fit.record["start_diagnostics"],
                    "best_three_objective_spread" => fit.record["best_three_objective_spread"])
               for (variant, fit) in zip(variants, fit_records)],
))
open(io -> TOML.print(io, record; sorted=true), joinpath(score_output, "run.toml"), "w")
JULIA
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$REPLAY" "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$TUNING_EXPORT" "$REGIONAL_WEATHER" "$OUTPUT"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$REPLAY" "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$TUNING_EXPORT" "$REGIONAL_WEATHER" "$OUTPUT" --score-only
cmp "$OUTPUT/scores/locations.csv" "$OUTPUT/score-replay/locations.csv"
```

</details>

The fixed-fit replay reproduced the aggregate scores byte for byte. Each model's scoring path reproduced its saved training likelihood and verified the same native-week keys for the two roles. The score CSV SHA-256 is `c525bc0a589c9b9d8dac34b017a61ef16d52d0739ee6cdab26945ae9cf3c5e7d`. The record includes both input digests, the omitted week keys, settings and full start diagnostics. The comparison uses the isolated 2013–2016 and 2017 exports and ends at the 2017 score.
