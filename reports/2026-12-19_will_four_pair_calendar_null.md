# Linear-weather gains under a four-pair calendar null

Synthetic. Linear weather exceeded the descriptive 6.14-log-unit benchmark in zero of nine qualified draws from the four-pair calendar generator. The largest gain was −10.93 log units in Hokkaido, compared with −6.19 in the saved two-pair control. Both batches favored the ordinary two-pair harmonic comparator at every qualified location.

| Calendar generator | Qualified draws | Linear location wins | Draws with a gain above 6.14 | Largest location gain |
| --- | ---: | ---: | ---: | ---: |
| Four pairs, seed 202612173 | 9/10 | 0/36 | 0/9 | −10.93 |
| Two pairs, same seed | 10/10 | 0/40 | 0/10 | −6.19 |

| Location | Four-pair median gain | Four-pair largest gain | Two-pair median gain | Two-pair largest gain |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | −13.38 | −10.93 | −16.93 | −6.19 |
| Okinawa | −25.67 | −18.56 | −25.72 | −16.48 |
| HHS Region 1 | −15.80 | −12.34 | −18.98 | −14.70 |
| HHS Region 5 | −24.28 | −13.37 | −24.03 | −17.19 |

The four-pair generator's draw 7 is excluded from the qualified counts. Its selected harmonic fit had a maximum absolute gradient of `3.67e-4`. The largest selected gradient for linear weather across all ten draws was `3.36e-7`.

A separate 24-start harmonic refit qualified draw 7 with a maximum absolute gradient of `8.78e-6` and a selected objective of `3020.633750`. Against the saved eight-start linear forecast, the gains on 52 matched weeks were −20.72 in Hokkaido, −21.41 in Okinawa, −17.99 in HHS Region 1 and −24.24 in HHS Region 5. Including this targeted pair, zero of ten draws crossed 6.14 and harmonics led in all 40 location comparisons. The independent replay found a maximum difference of 38.64 log units across the first eight start objectives. Its selected fit passed the gradient cutoff and reproduced all four gains within `2.2e-7` log units. [Draw-7 reproduction](#reproduce-the-targeted-draw-7-refit) · [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/500#issuecomment-7867863907)

## Design

The synthetic generator uses the training-only four-pair calendar fit at the common observation dispersions from the two-pair harmonic fit. Its transmission forcing depends on annual through quarterly sine and cosine terms with eight coefficients per location. The 2013–2016 and 2017 observation designs preserve the native weeks, Japan sentinel-network sizes and US PCR test totals. Each draw has 830 synthetic training observations and 208 synthetic tuning observations. The NB2 shape is `8.697809862578271` and the US PCR beta-binomial concentration is `175.47405256654557` throughout both generating scenarios. [Four-pair fit](https://github.com/will-s-hart/rsv-seasonality/pull/496) · [Two-pair fit](https://github.com/will-s-hart/rsv-seasonality/pull/432)

For each draw, the standard M3 eight-start recipe refits the ordinary two-pair harmonic and zero-lag linear-weather models to synthetic 2013–2016 counts. Both refits estimate dispersion from those counts. The daily renewal state advances into 2017, where each location gain is linear minus harmonic summed log predictive mass on the same 52 complete native weeks. A draw qualifies when both selected fits have maximum absolute gradients at or below `1e-4`. A gain crosses the descriptive benchmark when it exceeds 6.14 log units. [M3 recipe and benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The saved constant-dispersion two-pair control uses the same generator seed `202612173`, training and tuning designs, and dispersions. The two calendar fits supply separately estimated epidemic trajectories and reporting means. Changing those means can change how the sampler consumes the random stream, so comparisons use batch summaries. The two-pair control ran on Julia 1.12.6 and the four-pair experiment used 1.12.7, with the same fitting environment manifest. One fitted four-pair generator and ten draws describe the sensitivity of the benchmark to this omitted calendar forcing. The experiment advances score interpretation for the first M4 freeze checklist item. [Two-pair control](https://github.com/will-s-hart/rsv-seasonality/pull/457) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

The generator reproduced the saved four-pair training objective within `1.14e-11` log units. Rerunning it produced the same synthetic weekly table byte-for-byte. The refitter checked that synthetic keys and exposures matched the retained design and replayed each training objective from the scores within `1e-6`. The aggregation checked the 52 tuning weeks per location and the convergence diagnostics for both batches.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned fitting environment. Set `RSV_JULIA` to the executable and `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV` and `REGIONAL_WEATHER` to the staged four-location inputs with separate 2013–2016 and 2017 observation exports. Set `COMMON_DISPERSION` to the saved #496 output directory with the top-level `run.toml` and the nested `four_pairs/` fit. Set `ANCHOR_FIT` to the saved #432 temporal `harmonic/` fit and `TWO_PAIR_CONTROL` to the saved two-pair constant-dispersion experiment root, with `scenario/run.toml` and `refits/`. Set `OUTPUT` to a new scratch directory. The command writes the four-pair scenario, its refit scores and run records, and one combined table of location gains and qualification. [Common-dispersion recipe](2026-12-19_will_four_harmonics_common_dispersion.md#reproduction) · [Two-pair control recipe](https://github.com/will-s-hart/rsv-seasonality/blob/e53759e6c13cf80ac80e91cb543833ecd4f0f161/reports/2026-12-17_will_us_pcr_unshifted_control.md#reproduction)

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
report=reports/2026-12-19_will_four_pair_calendar_null.md
mkdir "$OUTPUT"
for block in 1 2; do
    awk -v requested="$block" '
        /^```julia$/ { block++; body = (block == requested); next }
        body && /^```$/ { exit }
        body { print }
    ' "$report" > "$OUTPUT/recipe-$block.jl"
done
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/recipe-1.jl" "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$COMMON_DISPERSION" "$ANCHOR_FIT" "$OUTPUT/scenario"

for range in 1:3 4:6 7:8 9:10; do
    "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
        scripts/pilot_recovery_null_refit.jl --retained-observations \
        "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUTPUT/scenario" \
        "$OUTPUT/refits/${range%:*}-${range#*:}" "${range%:*}" "${range#*:}"
done
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/recipe-2.jl" "$OUTPUT" "$TWO_PAIR_CONTROL"
```

<details>
<summary>Generate the four-pair scenario</summary>

```julia
include(joinpath(pwd(), "scripts/pilot_recovery_scenarios.jl"))
BLAS.set_num_threads(1)

function four_pairs(panel)
    map(enumerate(panel)) do (i, row)
        phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / 365.25 for day in row.days]
        extra = permutedims(hcat(sin.(3 .* phase), cos.(3 .* phase), sin.(4 .* phase), cos.(4 .* phase)))
        (; row..., features=vcat(row.features, extra), weights=(8i - 7):8i)
    end
end

fit_pin(path) = Dict("run_sha256" => digest(joinpath(path, "run.toml")),
                     "parameters_sha256" => digest(joinpath(path, "parameters.toml")))

started = now(UTC)
demography, training, tuning, weather, archive, anchor, output = ARGS
@assert !ispath(output)
observations = RetainedObservationFiles(demography, training, tuning)
source = joinpath(archive, "four_pairs")
parent = TOML.parsefile(joinpath(archive, "run.toml"))
@assert fit_pin(source) == parent["refit_four_pairs"]
@assert fit_pin(anchor) == Dict(key => parent["anchor"][key] for key in ("run_sha256", "parameters_sha256"))
anchor_parameters = TOML.parsefile(joinpath(anchor, "parameters.toml"))
(; fit_record, parameters) = read_pilot_tuning_fit(source)
@assert fit_record["variant"] == "no_climate" && fit_record["harmonic_pairs"] == 4
@assert fit_record["selected_fit"]["gradient_maximum"] <= 1e-4 && fit_record["selected_fit"]["converged"]
@assert fit_record["locations"] == collect(IDS) && fit_record["lag_days"] == 0
@assert fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial"

japan_shape = parameters["japan_nb2_shape"]
pcr_concentration = parameters["pcr_concentration"]
@assert japan_shape == fit_record["fixed_japan_nb2_shape"] == anchor_parameters["japan_nb2_shape"] ==
        parent["anchor"]["japan_nb2_shape"]
@assert pcr_concentration == fit_record["fixed_pcr_concentration"] == anchor_parameters["pcr_concentration"] ==
        parent["anchor"]["pcr_concentration"]
loaded = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
@assert all(key -> parent[key] == loaded.observation_digests[key], keys(loaded.observation_digests))
panel = four_pairs(loaded.panel)
scores = tuning_score_rows(panel, parameters, fit_record)
objective_error = abs(sum(row -> row.training_log_likelihood, scores) + fit_record["selected_fit"]["objective"])
@assert objective_error <= 1e-6
@assert sum(row -> row.training_weeks, scores) == 830
for row in scores
    first_week = Geo.is_japan(row.location_id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    starts = first_week:Week(1):first_week+Week(51)
    @assert [week.week_start for week in row.tuning] == collect(starts)
    @assert all(week -> week.week_end == week.week_start + Day(6), row.tuning)
end
design = fitted_recovery_design(panel, parameters, fit_record)
@assert length(design) == 1038
seed, replicates = 202612173, 10
draws = draw_pilot_recovery_observations(seed, design; japan_shape, pcr_concentration, replicates)
@assert all(draw -> count(week -> week.strict_period == "train", draw) == 830 &&
                   count(week -> week.strict_period == "tune", draw) == 208, draws)
source_fit = merge(fit_pin(source), Dict(key => fit_record[key] for key in
    ("commit", "tracked_changes", "variant", "harmonic_pairs", "seed", "starts", "selected_fit", "start_diagnostics")))
record = merge(loaded.observation_digests, Dict(key => fit_record[key] for key in
    ("training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law", "weather_sha256", "demography_sha256")))
merge!(record, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "synthetic" => true, "scenario" => "fitted", "seed" => seed, "replicates" => replicates,
    "weeks_per_replicate" => length(design), "source_fit" => source_fit,
    "anchor_fit" => parent["anchor"], "source_comparison_run_sha256" => digest(joinpath(archive, "run.toml")),
    "japan_nb2_shape" => japan_shape, "pcr_concentration" => pcr_concentration,
    "tuning_bounds" => parent["tuning_bounds"], "source_objective_error" => objective_error,
    "run_configuration" => Dict(
        "scenario" => "fitted", "source_variant" => "no_climate", "harmonic_pairs" => 4,
        "seed" => seed, "replicates" => replicates),
    "started_at_utc" => started,
))
mkpath(output)
weeks = joinpath(output, "weeks.csv")
write_recovery_weeks(weeks, draws)
record["weeks_sha256"] = digest(weeks)
record["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
println("Generated ", length(draws), " draws with ", length(design), " weeks each; teacher objective error ", objective_error)
```

</details>

<details>
<summary>Summarize the paired gains</summary>

```julia
include(joinpath(pwd(), "scripts/pilot_training_profile.jl"))

read_scenario(root) = TOML.parsefile(joinpath(root, "scenario", "run.toml"))

function paired_scores(root, generator)
    scenario = read_scenario(root)
    rows = NamedTuple[]
    for folder in readdir(joinpath(root, "refits"); join=true)
        record = TOML.parsefile(joinpath(folder, "run.toml"))
        @assert record["starts"] == 8 && record["optimizer_seed"] == 20261209
        @assert record["maximum_iterations"] == 1000 && record["history_max"] == 0.02
        @assert record["scenario_weeks_sha256"] == scenario["weeks_sha256"]
        diagnostics = Dict((fit["replicate"], fit["variant"]) => fit for fit in record["fit_diagnostics"])
        scores = plain_csv(read(joinpath(folder, "locations.csv"), String))
        @assert length(scores) == 8 * length(record["replicates"])
        for draw in record["replicates"]
            gradients = map(("no_climate", "linear")) do variant
                fit = diagnostics[(draw, variant)]
                @assert length(fit["starts"]) == 8
                @assert fit["converged"] == (fit["gradient_maximum"] <= 1e-4)
                fit["gradient_maximum"]
            end
            for location in IDS
                two_scores = map(zip(("no_climate", "linear"), gradients)) do (variant, gradient)
                    score = only(row for row in scores if row["replicate"] == string(draw) &&
                                 row["location_id"] == location && row["variant"] == variant)
                    @assert score["tuning_weeks"] == "52"
                    @assert parse(Float64, score["training_gradient_maximum"]) == gradient
                    parse(Float64, score["tuning_log_score"])
                end
                gain = two_scores[2] - two_scores[1]
                @assert isfinite(gain)
                push!(rows, (; generator, draw, location, tuning_weeks=52, gain,
                             harmonic_gradient=gradients[1], linear_gradient=gradients[2],
                             qualified=all(<=(1e-4), gradients)))
            end
        end
    end
    @assert length(rows) == 40
    @assert Set((row.draw, row.location) for row in rows) == Set(Iterators.product(1:10, IDS))
    return rows
end

four, two = ARGS
four_record, two_record = map(read_scenario, (four, two))
@assert four_record["source_fit"]["harmonic_pairs"] == 4
@assert all(key -> four_record["anchor_fit"][key] == two_record["source_fit"][key],
            ("run_sha256", "parameters_sha256"))
for key in ("seed", "replicates", "locations", "training_bounds", "tuning_bounds", "weather_sha256",
            "demography_sha256", "training_observations_sha256", "tuning_observations_sha256",
            "weeks_per_replicate", "screen", "lag_days", "japan_law", "pcr_law", "japan_nb2_shape", "pcr_concentration")
    @assert four_record[key] == two_record[key]
end
batches = (paired_scores(four, "four_pairs"), paired_scores(two, "two_pairs"))
open(joinpath(four, "paired.csv"), "w") do io
    csv(io, keys(first(first(batches)))...)
    for rows in batches, row in rows
        csv(io, values(row)...)
    end
end
for rows in batches
    qualified = filter(row -> row.qualified, rows)
    qualified_draws = unique(row.draw for row in qualified)
    println(first(rows).generator, " qualified draws ", length(qualified_draws), "/10",
            ", location wins ", count(row -> row.gain > 0, qualified),
            ", draws with a win ", length(unique(row.draw for row in qualified if row.gain > 0)),
            ", draws crossing 6.14 ", length(unique(row.draw for row in qualified if row.gain > 6.14)),
            ", maximum gradients ", maximum(row.harmonic_gradient for row in rows), ", ",
            maximum(row.linear_gradient for row in rows))
    for location in IDS
        scores = filter(row -> row.location == location, qualified)
        gains = [row.gain for row in scores]
        println(location, " median ", median(gains), ", range ", extrema(gains),
                ", wins ", count(>(0), gains), ", crossings ", count(>(6.14), gains))
    end
    println("Largest qualified gain ", findmax(row -> row.gain, qualified))
    println("Excluded draws ", setdiff(1:10, qualified_draws))
end
```

</details>

## Reproduce the targeted draw-7 refit

Use the same observed input paths as above. Set `ORIGINAL` to the four-pair run directory containing `scenario/` and `refits/7-8/`. Set `DRAW7_OUTPUT` to a new scratch directory. This recipe reuses the saved synthetic counts and eight-start linear score. [24-start harmonic procedure](2026-12-19_will_us_pcr_dispersion_draw3.md#reproduction)

The replay records each of the first eight objective differences in `run.toml` and checks the selected objective and gains against the retained 24-start result. The absolute objective tolerance of `1e-6` log units follows the training score replay check. The absolute gain tolerance of `1e-5` log units per location allows for the observed replay drift of `2.2e-7` and is well below the `0.01`-log-unit reporting precision. The selected fit must satisfy the `1e-4` gradient cutoff. Both scores use the 52 complete native weeks of the same saved synthetic draw at each location.

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
report=reports/2026-12-19_will_four_pair_calendar_null.md
mkdir "$DRAW7_OUTPUT"
awk '
    /^```julia$/ { block++; body = (block == 3); next }
    body && /^```$/ { exit }
    body { print }
' "$report" > "$DRAW7_OUTPUT/refit-harmonics.jl"
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$DRAW7_OUTPUT/refit-harmonics.jl" --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$ORIGINAL/scenario" "$ORIGINAL/refits/7-8" "$DRAW7_OUTPUT/refit"
```

<details>
<summary>Refit draw 7 harmonics and pair the scores</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
BLAS.set_num_threads(1)

function refit_draw_7(observations, weather, scenario_directory, prior_directory, output)
    started = now(UTC)
    @assert !ispath(output) && HISTORY_MAX == 0.02
    draw, variant, starts = 7, "no_climate", 24
    draws, scenario = load_null_replicates(scenario_directory, draw:draw)
    prior_run = joinpath(prior_directory, "run.toml")
    prior_scores = joinpath(prior_directory, "locations.csv")
    prior = TOML.parsefile(prior_run)
    @assert scenario["source_fit"]["harmonic_pairs"] == 4 && prior["scenario_weeks_sha256"] == scenario["weeks_sha256"]
    @assert scenario["weeks_sha256"] == "2c31b590cc19efa41e2e4fd89750da7235bae48a41968c2f00f9400ac89dfc9f"
    @assert length(draws[draw]) == 1038 && prior["starts"] == NULL_REFIT_STARTS
    seed, iterations = prior["optimizer_seed"], prior["maximum_iterations"]
    @assert seed == SEED && iterations == NULL_REFIT_ITERATIONS
    @assert prior["history_max"] == HISTORY_MAX && prior["gradient_tolerance"] == NULL_REFIT_GRADIENT
    diagnostics = Dict(row["variant"] => row for row in prior["fit_diagnostics"] if row["replicate"] == draw)
    @assert !diagnostics[variant]["converged"] && diagnostics["linear"]["converged"]

    inputs = fit_observations(observations, scenario["screen"], IDS; tuning=true)
    @assert all(field -> inputs.digests[field] == scenario[field], keys(inputs.digests))
    @assert scenario["weather_sha256"] == Geo.REGIONAL_SHA
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), scenario["lag_days"], IDS; tuning=true)
    @assert all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)
    synthetic = substitute_null_observations(panel, draws[draw])
    complete = training_fit_panel(synthetic, variant; reference=ref.standardised)
    training = training_fit_panel(recovery_training_row.(synthetic), variant; reference=ref.standardised)
    @assert sum(row -> length(row.rows), training) == 830
    for row in complete
        first_week = Geo.is_japan(row.id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
        tuning_weeks = [recovery_week_key(week)[2:3] for week in row.rows if week["strict_period"] == "tune"]
        @assert tuning_weeks == [(day, day + Day(6)) for day in first_week:Week(1):first_week+Week(51)]
    end
    japan_law, pcr_law = scenario["japan_law"], scenario["pcr_law"]
    println("Refitting draw 7 harmonics with 24 starts and optimizer seed ", seed)
    flush(stdout)
    fit, runs = unrestricted_training_fit(training, japan_law, pcr_law; starts, iterations, seed)
    saved_starts = diagnostics[variant]["starts"]
    @assert length(runs) == starts && length(saved_starts) == NULL_REFIT_STARTS
    start_drift = map(enumerate(saved_starts)) do (i, saved)
        @assert saved["start"] == i
        difference = -runs[i].score - saved["objective"]
        println("Start ", i, " objective difference (refit minus saved): ", difference)
        Dict("start" => i, "objective_difference" => difference)
    end
    first_eight_error = maximum(row -> abs(row["objective_difference"]), start_drift)
    reference_objective, objective_tolerance, gain_tolerance = 3020.6337501683242, 1e-6, 1e-5
    selected_error = abs(-fit.score - reference_objective)
    @assert selected_error <= objective_tolerance "Selected training objective drift: $selected_error"
    @assert fit.gradient_maximum <= NULL_REFIT_GRADIENT "Selected fit gradient: $(fit.gradient_maximum)"
    scores = recovery_scores(complete, fit, variant)
    objective_error = abs(sum(row -> row.training_log_likelihood, scores) - fit.score)
    @assert objective_error <= objective_tolerance

    rows = plain_csv(read(prior_scores, String))
    linear = Dict(row["location_id"] => row for row in rows
                  if row["replicate"] == string(draw) && row["variant"] == "linear")
    @assert Set(keys(linear)) == Set(IDS)
    paired = map(scores) do harmonic
        saved = linear[harmonic.location_id]
        @assert harmonic.tuning_weeks == parse(Int, saved["tuning_weeks"]) == 52
        @assert parse(Float64, saved["training_gradient_maximum"]) == diagnostics["linear"]["gradient_maximum"]
        linear_score = parse(Float64, saved["tuning_log_score"])
        harmonic_score = harmonic.tuning_log_score
        (; location_id=harmonic.location_id, tuning_weeks=harmonic.tuning_weeks,
           linear_score, harmonic_score, gain=linear_score - harmonic_score)
    end
    reference_gains = Dict("JP-01" => -20.722985896428526, "JP-47" => -21.40761696395944,
                           "hhs1" => -17.993004159376426, "hhs5" => -24.240668808279224)
    gain_error = maximum(paired) do row
        difference = abs(row.gain - reference_gains[row.location_id])
        @assert difference <= gain_tolerance "Gain drift at $(row.location_id): $difference"
        difference
    end

    record = merge(copy(inputs.digests), Dict(field => scenario[field] for field in (
        "screen", "lag_days", "locations", "training_bounds", "tuning_bounds", "weather_sha256", "demography_sha256")))
    merge!(record, Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "recipe_sha256" => digest(@__FILE__), "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "synthetic" => true, "training_only" => true, "replicate" => draw, "variant" => variant,
        "harmonic_pairs" => 2, "japan_law" => japan_law, "pcr_law" => pcr_law,
        "scenario_seed" => scenario["seed"], "source_fit" => scenario["source_fit"],
        "scenario_run_sha256" => digest(joinpath(scenario_directory, "run.toml")),
        "scenario_weeks_sha256" => scenario["weeks_sha256"],
        "prior_run_sha256" => digest(prior_run), "prior_locations_sha256" => digest(prior_scores),
        "prior_harmonic_fit" => diagnostics[variant], "prior_linear_fit" => diagnostics["linear"],
        "run_configuration" => Dict("replicate" => draw, "variant" => variant, "starts" => starts,
                                    "maximum_iterations" => iterations, "optimizer_seed" => seed,
                                    "history_max" => HISTORY_MAX),
        "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "first_eight_objective_drift" => start_drift,
        "first_eight_objective_maximum_error" => first_eight_error, "training_objective_error" => objective_error,
        "selected_objective_error" => selected_error, "objective_tolerance" => objective_tolerance,
        "gain_maximum_error" => gain_error, "gain_tolerance" => gain_tolerance,
        "started_at_utc" => started,
    ))
    mkdir(output)
    open(joinpath(output, "paired.csv"), "w") do io
        csv(io, keys(first(paired))...)
        for row in paired
            csv(io, values(row)...)
        end
    end
    record["paired_sha256"] = digest(joinpath(output, "paired.csv"))
    record["finished_at_utc"] = now(UTC)
    write_training_fit(output, training, fit, runs, record)
    println(record["selected_fit"])
    println("Maximum eight-start objective drift ", first_eight_error,
            ", selected objective error ", selected_error, ", maximum gain error ", gain_error)
    foreach(println, paired)
end

observations, args = fit_observation_args(ARGS; tuning=true)
refit_draw_7(observations, args...)
```

</details>
