# Pilot comparison on 2016 with fits through 2015

Empirical. In 2016, linear weather led harmonics in Hokkaido and HHS Region 5. Harmonics led in Okinawa and HHS Region 1, where linear weather lost 13.59 and 23.46 log units. Scoring the same saved fits on 2017 reversed the ranking in those two locations. The change in ranking occurs with the fit and weather reference fixed.

## Empirical scores

Both models fitted the same 620 complete 2013–2015 native weeks, with 155 per location. Each location drops one week that crosses 1 January 2016. The daily model propagates across that week. The table gives the sum of weekly log predictive masses and the paired difference, linear minus harmonics.

| Location | 2016 weeks | 2016 harmonic score | 2016 linear score | 2016 linear gain | 2017 linear gain, same fit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 51 | −289.26 | −281.00 | +8.26 | +212.76 |
| Okinawa | 51 | −192.89 | −206.48 | −13.59 | +10.52 |
| HHS Region 1 | 52 | −167.50 | −190.96 | −23.46 | +78.11 |
| HHS Region 5 | 52 | −332.04 | −281.71 | +50.33 | +54.33 |

The 2017 extension scores 52 complete weeks per location. It propagates across 2016 using the same fitted parameters and opening state. The official 2017 result also favors linear weather in all four locations and uses one more training year. This sensitivity informs the M4 score item and ends with the earlier split and fixed-fit extension. The 6.14 descriptive benchmark applies to the official tuning comparison. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Official 2017 comparison](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Okinawa 2017 tuning blocks](https://github.com/will-s-hart/rsv-seasonality/pull/446)

## Fit settings and convergence

Both models use the baseline screen, Japan NB2 with a sentinel-site exposure offset, US beta-binomial with reported tests, zero weather lag, and a daily opening prehistory cap of 0.02. The weather reference gives all four locations equal weight over 1,095 training days each. Eight starts use seed `20261209` with the standard optimizer and gradient cutoff of `1e-4`. [Provisional defaults](../notes/decisions.md#provisional-defaults-before-the-freeze)

| Model | Selected maximum absolute gradient | Best-three seeded objective spread |
| --- | ---: | ---: |
| Harmonics | `1.20e-5` | `7.42e-8` |
| Linear weather | `4.48e-8` | `5.02e-7` |

## Reproduction

Run from the repository root with Julia 1.12.6 and the pinned fitting environment. Set `TRAINING_EXPORT` to the already isolated, baseline-screened all-location 2013–2016 fit observations and `TUNING_EXPORT` to the separate 2017 export. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned pilot inputs, `REPLAY` to a new scratch file and `OUTPUT` to a fresh directory under `results/pilot_early_temporal/`. The first Julia invocation fits and scores 2016. The second reuses the saved fits and writes the 2017 scores under `score-2017/`. [Isolated input conventions](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Demography and weather pins](../data/README.md#pilot-release-receipt-index)

```sh
cat > "$REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

@assert length(ARGS) in (4, 5)
demography, source_path, weather_path, output = ARGS[1:4]
tuning_path = length(ARGS) == 5 ? ARGS[5] : nothing
fit_period = Date(2013, 1, 1):Day(1):Date(2015, 12, 31)
score_period = Date(2016, 1, 1):Day(1):Date(2016, 12, 31)
period_bounds(period) = string.([first(period), last(period)])
starts, iterations = 8, 1000
if get(ENV, "RSV_EARLY_TEMPORAL_SMOKE", "0") == "1"
    starts, iterations = 1, 1
end
@assert HISTORY_MAX == 0.02

inputs = fit_observations(RetainedObservationFiles(demography, source_path, nothing),
                          "baseline", IDS)
complete_week(row, period) =
    first(period) <= Date(row["week_start"]) <= Date(row["week_end"]) <= last(period)
training_rows = filter(row -> complete_week(row, fit_period), inputs.rows)
scoring_rows = filter(row -> complete_week(row, score_period), inputs.rows)
@assert length(inputs.rows) - length(training_rows) - length(scoring_rows) == length(IDS)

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
    "source_observations_sha256" => inputs.digests["training_observations_sha256"],
    "weather_sha256" => Geo.REGIONAL_SHA, "demography_sha256" =>
        Dict(row.id => row.demography_sha256 for row in training_panel),
    "training_bounds" => period_bounds(fit_period), "tuning_bounds" => period_bounds(score_period),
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
if tuning_path === nothing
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
    tuning_rows = [merge(Dict{String,String}(row), Dict("strict_period" => "tune"))
                   for row in scoring_rows]
    score_output = output
else
    score_period = TUNING_PERIOD
    tuning_rows = retained_observation_rows(read(tuning_path, String), IDS, "tune", score_period)
    settings["tuning_observations_sha256"] = digest(tuning_path)
    settings["tuning_bounds"] = period_bounds(score_period)
    score_output = mkdir(joinpath(output, "score-2017"))
end

scoring_panel = early_panel(vcat(training_rows, tuning_rows), last(score_period))
scored = map(variants) do variant
    fit_dir = joinpath(output, variant)
    run_path = joinpath(fit_dir, "run.toml")
    parameters_path = joinpath(fit_dir, "parameters.toml")
    record = TOML.parsefile(run_path)
    parameters = TOML.parsefile(parameters_path)
    for field in ("training_bounds", "source_observations_sha256", "weather_mean", "weather_sd",
                  "weather_sha256", "demography_sha256", "japan_law", "pcr_law", "lag_days")
        @assert record[field] == settings[field]
    end
    scores = tuning_score_rows(training_fit_panel(scoring_panel, variant), parameters, record)
    @assert isapprox(sum(row.training_log_likelihood for row in scores),
                     record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0)
    (; scores, run_sha256=digest(run_path), parameters_sha256=digest(parameters_path))
end
score_keys(scores) = [(row.location_id, week.week_start, week.week_end)
                      for row in scores for week in row.tuning]
@assert score_keys(scored[1].scores) == score_keys(scored[2].scores)
open(joinpath(score_output, "locations.csv"), "w") do totals
    open(joinpath(score_output, "weeks.csv"), "w") do weeks
        csv(totals, "model", "location", "training_weeks", "training_ll", "score_weeks", "score")
        csv(weeks, "model", "location", "week_start", "week_end", "score")
        for (variant, fit) in zip(variants, scored), row in fit.scores
            csv(totals, variant, row.location_id, row.training_weeks, row.training_log_likelihood,
                length(row.tuning), sum(week -> week.log_score, row.tuning))
            for week in row.tuning
                csv(weeks, variant, row.location_id, week.week_start, week.week_end, week.log_score)
            end
        end
    end
end
record = merge(settings, Dict(
    "training_only" => false, "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "fits" => [Dict("variant" => variant, "run_sha256" => fit.run_sha256,
                    "parameters_sha256" => fit.parameters_sha256)
               for (variant, fit) in zip(variants, scored)],
))
open(io -> TOML.print(io, record; sorted=true), joinpath(score_output, "run.toml"), "w")
JULIA
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
unset RSV_EARLY_TEMPORAL_SMOKE
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  "$REPLAY" "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$REGIONAL_WEATHER" "$OUTPUT"
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  "$REPLAY" "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$REGIONAL_WEATHER" "$OUTPUT" "$TUNING_EXPORT"
```

A reduced-start smoke exercised both fit and scoring paths before the full pair. Scoring checks that both models reproduce their saved training log likelihood and have the same score dates. The run records pin the input digests, settings and selected fits. They also retain an objective and gradient for each start. All observations came from the separate pre-freeze 2013–2016 and 2017 exports.
