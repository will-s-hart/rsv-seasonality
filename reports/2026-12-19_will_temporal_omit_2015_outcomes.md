# 2017 temporal scores after omitting 2015 outcomes from fitting

Empirical. Linear weather led harmonics at all four locations after excluding native weeks with a 2015 midpoint from both training likelihoods. On the same 52 complete 2017 weeks per location as the full-window comparison, the linear lead grew in Hokkaido and Okinawa and narrowed in both US regions. HHS Region 1’s lead fell from +48.76 to +37.19 log units. This sensitivity informs the score interpretation in the first M4 checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Full-window comparison](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Full harmonics | Full linear | Omit-2015 harmonics | Omit-2015 linear | Full lead | Omit-2015 lead | Change in lead |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −396.33 | −573.50 | −400.04 | +132.53 | +173.46 | +40.93 |
| Okinawa | −222.46 | −216.52 | −247.92 | −218.50 | +5.94 | +29.43 | +23.49 |
| HHS Region 1 | −264.11 | −215.35 | −254.84 | −217.65 | +48.76 | +37.19 | −11.57 |
| HHS Region 5 | −291.19 | −269.28 | −288.90 | −271.96 | +21.91 | +16.94 | −4.97 |

Each score sums weekly log predictive masses. The lead is linear minus harmonics, calculated before rounding. The linear scores fell at every location. The larger leads in Japan came from larger declines in the harmonic scores. In both US regions the harmonic scores improved.

## Design

The full-origin comparison fitted all 830 eligible native weeks in 2013–2016. The sensitivity excludes a week if its midpoint, defined as its start plus three days, falls in 2015. This removes 53 weeks each from Hokkaido and Okinawa and 52 each from HHS Regions 1 and 5. The remaining 620 observations include every baseline-eligible week with a midpoint in 2013, 2014 or 2016. The omitted weeks span 29 December 2014 to 3 January 2016 in Japan and 4 January 2015 to 2 January 2016 in the US. Weekly likelihoods use the original Japan sentinel offsets and US PCR tests. [Full-origin comparison](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Both models keep their original four-location 2013–2016 weather centring and scaling, zero lag, baseline screen, Japan NB2 with site offsets, US beta-binomial PCR law and the 0.02 daily opening prehistory cap. Each refit estimates its own dispersion and local intercept, opening state and reporting scale with the same likelihood laws and bounds. The standard seeded start rule uses 24 starts for harmonics and eight for linear weather, including its reporting-scale initialisation from the contributing observations. The renewal state advances from the original model opening on 31 December 2012 in Japan and 30 December 2012 in the US on the original daily predictor and demography series, including all of 2015. [Fit configurations](../configs/m4/README.md)

Adding 2015 to the shortened 2013–2014 training origin changed the HHS Region 1 linear gain for 2016 from +26.90 to −23.46 log units. The shortened-origin comparisons also changed the weather scaling and forecast horizon. This sensitivity holds both fixed and retains 2016 likelihood contributions. It measures how omitting this block affects the two refitted models’ ranking on the same 2017 outcomes as the full-window comparison. [2013–2014 origin](https://github.com/will-s-hart/rsv-seasonality/pull/454) · [2013–2015 origin](https://github.com/will-s-hart/rsv-seasonality/pull/449)

## Checks

| Omit-2015 fit | Training log likelihood | Selected maximum absolute gradient | Starts meeting the cutoff before final polish | Spread of best three start objectives |
| --- | ---: | ---: | ---: | ---: |
| Harmonics | −2237.05 | `7.94e-5` | 22 of 24 | 12.92 |
| Linear weather | −2467.88 | `4.23e-8` | 0 of 8 | `8.59e-8` |

Both selected fits met the `1e-4` cutoff. The selected linear fit qualified after the standard final polish. The shared Japan NB2 shapes were 9.58 for harmonics and 3.68 for linear. The shared US PCR concentrations were 167.18 and 78.41, respectively.

The full and masked panels had identical native daily date ranges, weather features, births and population. With the same parameters, the daily reports, infection history and renewal pools were identical through 2017. Both pairs passed the standard score checks for population balance and reproduction of their own training log likelihoods. All four fits used the same 208 location–week keys in 2017. The saved #432 fits were produced with Julia 1.12.6. The current replay and refits used Julia 1.12.7 with the same profile manifest. The recorded fixed recovery and Japan reporting-delay masses differed by at most `2.78e-17` from #432. The full-window replay agreed with the published values within `2.27e-12` across all 416 fit–week masses. A fresh repeat produced byte-identical fitted parameters, weekly tuning scores and comparison tables.

## Reproduction

Use Julia 1.12.7 with the pinned pilot-profile environment at `4539b97`. Export `RSV_JULIA`, `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` for the Julia executable and the staged daily inputs. Export `TRAINING_CSV` and `TUNING_CSV` for the separate baseline-screened all-location 2013–2016 and 2017 exports. Export `SAVED_TEMPORAL` for the #432 temporal result directory containing `harmonic/`, `linear/` and `tuning/`. Export `OUTPUT` for a new scratch directory. The recipe fits the omitted pair and replays the saved full-window pair. [Staged input and original fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Run the fit and score comparison</summary>

```bash
set -eu
export OPENBLAS_NUM_THREADS=1
mkdir "$OUTPUT"
cat > "$OUTPUT/prepare.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_training_profile.jl"))

training, output = ARGS
text = read(training, String)
rows = plain_csv(text)
lines = split(chomp(text), '\n')
midyear(row) = year(Date(row["week_start"]) + Day(3))
keep = map(row -> midyear(row) != 2015, rows)
retained = joinpath(output, "training-omit-2015.csv")
open(retained, "w") do io
    println(io, first(lines))
    foreach(line -> println(io, line), lines[2:end][keep])
end
counts = Dict(id => [count(row -> row["location_id"] == id && midyear(row) == y, rows)
                     for y in 2013:2016] for id in IDS)
println(counts)
original, masked = map(path -> fit_observations(RetainedObservationFiles("", path, nothing),
                                                "baseline", IDS), (training, retained))
@assert masked.rows == filter(row -> midyear(row) != 2015, original.rows)
@assert all(sum(counts[id]) == (Geo.is_japan(id) ? 207 : 208) for id in IDS)
@assert all(counts[id][3] == (Geo.is_japan(id) ? 53 : 52) for id in IDS)
record = Dict("training_years" => collect(2013:2016), "omitted_midpoint_year" => 2015,
              "midpoint_days_after_week_start" => 3, "baseline_weeks_by_midpoint_year" => counts,
              "source_training_observations_sha256" => original.digests["training_observations_sha256"],
              masked.digests...)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "mask.toml"), "w")
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$OUTPUT/prepare.jl" "$TRAINING_CSV" "$OUTPUT"
pids=()
for model in harmonic linear; do
  "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_training_fit.jl --retained-observations "$DEMOGRAPHY_DIR" \
    "$OUTPUT/training-omit-2015.csv" "$REGIONAL_WEATHER" "$OUTPUT/$model" \
    --config "configs/m4/$model-temporal.toml" > "$OUTPUT/$model.log" 2>&1 &
  pids+=("$!")
done
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
  "$REGIONAL_WEATHER" "$OUTPUT/full-tuning" --config configs/m4/score-temporal.toml \
  "$SAVED_TEMPORAL/harmonic" "$SAVED_TEMPORAL/linear" > "$OUTPUT/full-tuning.log" 2>&1 &
pids+=("$!")
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
if [[ $status != 0 ]]; then cat "$OUTPUT"/{harmonic,linear,full-tuning}.log; fi
test "$status" = 0
cat > "$OUTPUT/compare.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demo, training, tuning, weather, saved, output = ARGS
started = now(UTC)
masked_training = joinpath(output, "training-omit-2015.csv")
full_files = RetainedObservationFiles(demo, training, tuning)
masked_files = RetainedObservationFiles(demo, masked_training, tuning)
inputs = map(files -> fit_observations(files, "baseline", IDS), (full_files, masked_files))
weather_data = Geo.read_weather(weather)
full_train, full_ref = build_pilot_panel(inputs[1], weather_data, 0, IDS)
masked_train, masked_ref = build_pilot_panel(inputs[2], weather_data, 0, IDS)
@assert full_ref == masked_ref
rowkey(row) = (row["location_id"], Date(row["week_start"]), Date(row["week_end"]))

function check_design(full, masked)
    @assert full.days == masked.days
    @assert full.standardised_weather == masked.standardised_weather
    @assert full.features == masked.features
    @assert full.demo.population == masked.demo.population && full.demo.births == masked.demo.births
    keep = [year(Date(row["week_start"]) + Day(3)) != 2015 for row in full.rows]
    @assert masked.rows == full.rows[keep] && masked.weeks == full.weeks[keep]
end
foreach(check_design, full_train, masked_train)

fit_checks = Dict{String,Any}()
for model in ("harmonic", "linear")
    baseline_dir = joinpath(saved, model)
    omitted_dir = joinpath(output, model)
    baseline = read_pilot_tuning_fit(baseline_dir)
    omitted = read_pilot_tuning_fit(omitted_dir)
    ignored = ("commit", "julia", "tracked_changes", "started_at_utc", "finished_at_utc",
               "training_observations_sha256", "start_diagnostics", "selected_fit")
    kernels = ("generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass")
    stable_keys = setdiff(keys(baseline.fit_record), ignored, kernels)
    @assert all(key -> baseline.fit_record[key] == omitted.fit_record[key], stable_keys)
    kernel_roundoff = maximum(maximum(abs, baseline.fit_record[key] - omitted.fit_record[key])
                              for key in kernels)
    @assert kernel_roundoff <= 1e-15
    @assert all(f -> length(f.fit_record["start_diagnostics"]) == f.fit_record["starts"], (baseline, omitted))
    full = load_pilot_tuning_fit(full_files, weather, baseline.fit_record, baseline.parameters)
    masked = load_pilot_tuning_fit(masked_files, weather, omitted.fit_record, omitted.parameters)
    foreach(check_design, full.panel, masked.panel)
    for (a, b) in zip(full.panel, masked.panel)
        prediction = fixed_fit_predictions(a, omitted.parameters, omitted.fit_record)
        thinned = fixed_fit_predictions(b, omitted.parameters, omitted.fit_record)
        @assert prediction.daily == thinned.daily
        @assert all(field -> getproperty(prediction.trajectory, field) ==
                             getproperty(thinned.trajectory, field), propertynames(thinned.trajectory))
    end
    chosen = omitted.fit_record["selected_fit"]
    starts = omitted.fit_record["start_diagnostics"]
    objectives = sort([r["objective"] for r in starts])
    @assert all(r -> isfinite(r["objective"]) && isfinite(r["gradient_maximum"]), starts)
    @assert abs(chosen["objective"] + chosen["log_likelihood"]) < 1e-6
    fit_checks[model] = Dict(
        "gradient_maximum" => chosen["gradient_maximum"], "converged" => chosen["converged"],
        "qualified_starts" => count(r -> r["converged"], starts),
        "maximum_kernel_mass_roundoff" => kernel_roundoff,
        "best_three_objective_spread" => objectives[3] - objectives[1],
        "japan_nb2_shape" => omitted.parameters["japan_nb2_shape"],
        "pcr_concentration" => omitted.parameters["pcr_concentration"],
        "saved_japan_nb2_shape" => baseline.parameters["japan_nb2_shape"],
        "saved_pcr_concentration" => baseline.parameters["pcr_concentration"],
    )
end

readrows(path) = plain_csv(read(path, String))
weekmasses(folder) = Dict((parse(Int, r["fit"]), rowkey(r)) => parse(Float64, r["log_score"])
                          for r in readrows(joinpath(folder, "weeks.csv")))
published = weekmasses(joinpath(saved, "tuning"))
replay = weekmasses(joinpath(output, "full-tuning"))
omitted = weekmasses(joinpath(output, "omit-tuning"))
expected = [(fit, (id, day, day + Day(6))) for fit in 1:2 for id in IDS
            for day in (Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)):Week(1):Date(2017, 12, 25)]
@assert length(expected) == 416 && Set(expected) == keys(published) == keys(replay) == keys(omitted)
@assert all(isfinite, values(omitted))
replay_error = maximum(abs(replay[key] - published[key]) for key in expected)
@assert replay_error <= 1e-9

score_path = joinpath(output, "comparison.csv")
open(score_path, "w") do io
    csv(io, "location_id", "full_training_weeks", "omitted_weeks", "retained_weeks", "tuning_weeks",
        "harmonic_full", "linear_full", "harmonic_omit", "linear_omit", "gain_full", "gain_omit", "gain_change")
    for (a, b) in zip(full_train, masked_train)
        counts = map(length, (a.weeks, b.weeks))
        totals = [sum(table[key] for key in expected if key[1] == fit && key[2][1] == a.id)
                  for table in (replay, omitted) for fit in 1:2]
        full_gain = totals[2] - totals[1]
        omit_gain = totals[4] - totals[3]
        csv(io, a.id, counts[1], counts[1] - counts[2], counts[2], 52,
            totals..., full_gain, omit_gain, omit_gain - full_gain)
    end
end
record = TOML.parsefile(joinpath(output, "mask.toml"))
merge!(record, Dict("commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
                    "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
                    "maximum_published_week_replay_error" => replay_error, "fits" => fit_checks,
                    "comparison_sha256" => digest(score_path),
                    "published_weeks_sha256" => digest(joinpath(saved, "tuning", "weeks.csv")),
                    "score_run_sha256" => Dict(name => digest(joinpath(output, name, "run.toml"))
                                              for name in ("full-tuning", "omit-tuning"))))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
print(read(joinpath(output, "run.toml"), String))
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations "$DEMOGRAPHY_DIR" \
  "$OUTPUT/training-omit-2015.csv" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUTPUT/omit-tuning" \
  --config configs/m4/score-temporal.toml "$OUTPUT/harmonic" "$OUTPUT/linear"
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$OUTPUT/compare.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_TEMPORAL" "$OUTPUT"
```

</details>

Each fit record includes its configuration, input digests and all start diagnostics. The comparison record adds the mask definition, original training digest and score run digests. The masked export SHA-256 is `7ad364282cfc6f1b536a26cb04469cf42b7699e4d8bcad163e6adfa82f5126ae`. The `comparison.csv` SHA-256 is `e3cded78cfd42df34c09f4a6fa8f2d247dc51df45322847637f5720d04e85238`. The command uses only the isolated 2013–2016 and 2017 outcome exports and stops at scoring the 2017 weeks for this omission.
