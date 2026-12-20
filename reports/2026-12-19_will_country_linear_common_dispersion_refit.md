# Country-specific linear weather refits at shared dispersion

Empirical. Refitting Japan and US linear weather separately at the all-location fit’s dispersion preserved all four 2017 rankings. The shared fit led in Hokkaido and both US regions, and the Japan fit led in Okinawa. The largest change in a shared-fit gain was 0.31 log units in Hokkaido. This paired sensitivity informs the model set and interpretation of temporal tuning in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Parent comparison](https://github.com/will-s-hart/rsv-seasonality/pull/501)

## Matched 2017 scores

The saved joint linear fit estimated one temperature and specific-humidity slope pair across all four locations. Each country refit estimated its own pair and four opening and reporting coordinates per location on the same complete 2013–2016 weeks, using zero lag and the baseline screen. The Japan refit fixed the sentinel-offset NB2 shape at 3.718840 and the US refit fixed the beta-binomial PCR concentration at 84.044023. Both anchors came from the joint training fit, which already optimised the trajectories at those dispersions. The fixed country forecasts used their original trajectories and the joint dispersion in scoring. [Joint fit and input setup](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Positive gains favour the shared fit. All scores are weekly log predictive masses summed over the same 52 complete native weeks per location.

| Location | Shared | Country, fixed forecast | Country, refit | Shared gain over fixed forecast | Shared gain over refit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −396.33 | −424.79 | −424.48 | +28.46 | +28.15 |
| Okinawa | −216.52 | −211.81 | −211.67 | −4.71 | −4.85 |
| HHS Region 1 | −215.35 | −224.81 | −224.80 | +9.46 | +9.45 |
| HHS Region 5 | −269.28 | −270.96 | −270.94 | +1.68 | +1.66 |

## Training and checks

The affine transformation from #501 mapped the raw joint weather line and location intercepts onto each country’s training-weather coordinates. Both mapped points were interior to the country fit bounds. The exact training log likelihoods of the mapped and original joint points matched within 3.98e-12 log units per location. Each refit improved on its nested joint point and the country trajectory evaluated at fixed shared dispersion.

| Training contribution | Weeks | Mapped shared | Country, fixed forecast | Country, refit | Refit gain over mapped shared |
| --- | ---: | ---: | ---: | ---: | ---: |
| Japan | 414 | −1868.98205 | −1829.86435 | −1829.84842 | +39.13362 |
| US | 416 | −1464.48647 | −1450.78435 | −1450.78425 | +13.70221 |

Each fit used eight standard seeded starts (seed 20261209, 1,000 L-BFGS iterations) and two training-derived starts at the saved country trajectory and the mapped joint point. All ten initial endpoints in each country exceeded the P8 gradient cutoff. The final fitter polish brought seeded starts 7 (Japan) and 5 (US) below the cutoff, with maximum absolute free gradients of 2.29e-7 and 1.96e-6. The three best pre-polish objectives spanned 1.95e-8 and 5.70e-9 log units, respectively. Training objectives and P8 eligibility selected the endpoints before the tuning export was read. [P8 optimisation criterion](../notes/decisions.md#provisional-defaults-before-the-freeze)

The largest discrepancy between ForwardDiff and centred finite differences across all ten free coordinates at both saved starts was 1.59e-6 in Japan and 1.25e-5 in the US, at step 1e-6. Replaying the original saved fits recovered their 416 weekly tuning masses within 6.83e-13 log units. The shared and fixed-country masses agreed exactly with the #501 common-dispersion output. Both refits passed the population balance check and reproduced their location training likelihoods within 1e-8 log units during scoring.

The comparison covers one tuning year and locations that contributed to both fits. The training gains and the three shared-fit leads are consistent with a temporal pooling benefit at the joint dispersion anchors. Will and Torkel own the model-set decision.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned pilot-profile environment. Use the staged daily `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER`, the isolated baseline `TRAINING_CSV` (2013–2016) and `TUNING_CSV` (2017), and the `SAVED_TEMPORAL` and `SAVED_COUNTRY` fit directories from the #501 recipe. Set `RSV_JULIA` to the Julia executable and `OUTPUT` to a new scratch directory. The command makes the country exports byte-identically with the #501 selector and uses the same affine map of the shared weather line. [Parent comparison and input paths](2026-12-19_will_country_linear_pooling.md#reproduction)

<details>
<summary>Fit and score the country linear models at common dispersion</summary>

```bash
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
parent=reports/2026-12-19_will_country_linear_pooling.md
report=reports/2026-12-19_will_country_linear_common_dispersion_refit.md
awk '/^cat > .*<<.JULIA./ {body=1; next}
     body && /^demography, training, tuning, weather, temporal, countries, output = ARGS/ {exit}
     body {print}' "$parent" > "$scratch/parent.jl"
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
  "$report" > "$scratch/refit.jl"
"$RSV_JULIA" --startup-file=no --threads=2 --project=environments/pilot-profile "$scratch/refit.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_TEMPORAL" "$SAVED_COUNTRY" "$OUTPUT"
```

</details>

The command writes the per-location and weekly score tables and a run record with input and source digests. Each refit directory contains its saved fit and run record with the initial objectives, every start’s final objective and free gradient, and the final polish. Only isolated observation exports through 2017 enter the comparison.

<details>
<summary>Refit recipe</summary>

```julia
include(joinpath(@__DIR__, "parent.jl"))
BLAS.set_num_threads(1)

const COUNTRY_FOLDS = (("without-us", "japan_nb2_shape", ["JP-01", "JP-47"]),
                       ("without-japan", "pcr_concentration", ["hhs1", "hhs5"]))

function training_arm(files, weather, directory, locations; expected_config=nothing)
    saved = read_pilot_tuning_fit(joinpath(directory, "linear"); expected_config)
    (; fit_record, parameters) = saved
    @assert fit_record["locations"] == locations
    @assert (fit_record["variant"], fit_record["japan_law"], fit_record["pcr_law"],
             fit_record["lag_days"], fit_record["screen"], fit_record["history_max"]) ==
            ("linear", "nb2_offset", "beta_binomial", 0, "baseline", HISTORY_MAX) ==
            ("linear", "nb2_offset", "beta_binomial", 0, "baseline", 0.02)
    @assert fit_record["selected_fit"]["converged"] && fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
    @assert all(p -> p["weights"] == parameters["weights"], values(parameters["locations"]))
    inputs = fit_observations(files, "baseline", locations)
    check_tuning_training_input(fit_record, inputs.digests)
    panel, reference = build_pilot_panel(inputs, weather, 0, locations)
    panel = training_fit_panel(panel, "linear")
    @assert vec(reference.centre) == fit_record["weather_mean"] && vec(reference.scale) == fit_record["weather_sd"]
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], panel)
    return (; saved..., panel)
end

function endpoint_coordinates(parameters, panel)
    z = copy(parameters["weights"])
    for row in panel
        p = parameters["locations"][row.id]
        history = p["daily_prehistory_fraction"]
        susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]))
    end
    return z
end

function seeded_coordinates(panel, seed, starts, japan_offset)
    rng = Xoshiro(seed)
    return map(1:starts) do i
        weights = i == 1 ? zeros(2) : 0.2 .* randn(rng, 2)
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        z = copy(weights)
        for row in panel
            nuisance = [log(1.8), susceptible, log(history), -5.0]
            means, _ = fit_expected_reports(row, weights, nuisance, japan_offset)
            observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
            nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
            append!(z, encode_local(nuisance))
        end
        z
    end
end

function mapped_shared_parameters(shared, country, locations)
    raw_slopes = shared.parameters["weights"] ./ shared.fit_record["weather_sd"]
    mapped_weights = raw_slopes .* country.fit_record["weather_sd"]
    shift = dot(raw_slopes, country.fit_record["weather_mean"] - shared.fit_record["weather_mean"])
    mapped = Dict{String,Any}("weights" => mapped_weights, "locations" => Dict())
    for id in locations
        p = copy(shared.parameters["locations"][id])
        p["weights"] = mapped_weights
        p["log_intercept"] += shift
        mapped["locations"][id] = p
    end
    return mapped
end

function exact_training_score(row, parameters, record, dispersion)
    prediction = fixed_fit_predictions(row, parameters, record)
    @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
    masses = exact_training_mass.(row.observations, prediction.means, Ref(dispersion))
    @assert all(isfinite, masses)
    return sum(masses)
end

function refit_country(shared, country, dispersion_key, locations, output, started)
    panel = country.panel
    settings = country.fit_record
    fixed_settings = ("generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass",
                      "daily_waning", "daily_importation_fraction", "prehistory_days", "pcr_background",
                      "local_lower_bounds", "local_upper_bounds", "japan_shape_bounds", "pcr_concentration_bounds")
    @assert all(shared.fit_record[key] == settings[key] for key in fixed_settings)
    @assert settings["local_lower_bounds"] == LOCAL_LOWER && settings["local_upper_bounds"] == LOCAL_UPPER
    japan_offset = Geo.is_japan(first(locations))
    common = shared.parameters[dispersion_key]
    shape, concentration = japan_offset ? (common, nothing) : (nothing, common)
    dispersion = (; shape, concentration)
    mapped = mapped_shared_parameters(shared, country, locations)
    mapped[dispersion_key] = common
    check_bounds(mapped, settings, dispersion_key)
    check_bounds(country.parameters, settings, dispersion_key)
    decode(z) = (; weights=z[1:2], locals=[decode_local(view(z, 4i-1:4i+2)) for i in eachindex(panel)],
                   dispersion...)
    fixed_objective(z) = training_objective(panel, decode(z), japan_offset)
    exact_country(p) = sum(row -> exact_training_score(row, p, settings, dispersion), panel)
    nested = endpoint_coordinates(mapped, panel)
    saved = endpoint_coordinates(country.parameters, panel)
    own_dispersion = japan_offset ? (; shape=country.parameters[dispersion_key], concentration=nothing) :
                                    (; shape=nothing, concentration=country.parameters[dispersion_key])
    own_fit = (; decode(saved)..., own_dispersion...)
    saved_error = abs(training_objective(panel, own_fit, japan_offset) - settings["selected_fit"]["objective"])
    @assert saved_error < 1e-8
    nested_error = maximum(panel) do row
        shared_row = only(r for r in shared.panel if r.id == row.id)
        @assert shared_row.rows == row.rows && shared_row.weeks == row.weeks && shared_row.days == row.days
        shared_score = exact_training_score(shared_row, shared.parameters, shared.fit_record, dispersion)
        mapped_score = exact_training_score(row, mapped, settings, dispersion)
        abs(shared_score - mapped_score)
    end
    @assert nested_error < 1e-8
    nested_score = exact_country(mapped)
    saved_common_score = exact_country(country.parameters)
    @assert max(abs(fixed_objective(nested) + nested_score),
                abs(fixed_objective(saved) + saved_common_score)) < 1e-8

    step = 1e-6
    fd_error = maximum((nested, saved)) do z
        gradient = ForwardDiff.gradient(fixed_objective, z)
        maximum(eachindex(z)) do i
            delta = zeros(length(z))
            delta[i] = step
            abs(gradient[i] - (fixed_objective(z + delta) - fixed_objective(z - delta)) / (2step))
        end
    end
    @assert fd_error < 1e-4

    starts, iterations, seed = (settings[key] for key in ("starts", "maximum_iterations", "seed"))
    @assert (starts, iterations, seed) == (8, 1000, 20261209)
    initial = [seeded_coordinates(panel, seed, starts, japan_offset); [saved, nested]]
    println(join(locations, ", "), " nested score = ", nested_score, ", fixed forecast score = ",
            saved_common_score, ", derivative error = ", fd_error)
    flush(stdout)
    polished, runs = fit_model(fixed_objective, decode, initial; iterations)
    eligible = filter(r -> r.gradient_maximum <= 1e-4, [runs; polished])
    @assert !isempty(eligible)
    best = argmax(r -> r.score, eligible)
    @assert best.score + 1e-8 >= max(nested_score, saved_common_score)
    run_objectives = sort([-r.score for r in runs])
    polished_start = argmax(getproperty.(runs, :score))
    record = copy(settings)
    delete!(record, "run_configuration_sha256")
    record["run_configuration"] = Dict(
        "variant" => "linear", "locations" => locations, "screen" => "baseline", "lag_days" => 0,
        "history_max" => HISTORY_MAX, "japan_law" => settings["japan_law"], "pcr_law" => settings["pcr_law"],
        "maximum_iterations" => iterations, "seed" => seed, "seeded_starts" => starts,
        "starts" => length(initial), "fixed_dispersion_key" => dispersion_key, "fixed_dispersion" => common)
    merge!(record, provenance(@__FILE__, started), Dict(
        "seeded_starts" => starts, "starts" => length(initial),
        "start_labels" => [fill("seeded", starts); "saved country at common dispersion"; "mapped joint at common dispersion"],
        "initial_objectives" => fixed_objective.(initial),
        "polished_candidate" => Dict("start" => polished_start, "objective" => -polished.score,
                                    "gradient_maximum" => polished.gradient_maximum, "iterations" => polished.iterations),
        "selected_start" => best === polished ? polished_start : findfirst(==(best), runs),
        "best_three_objective_spread" => run_objectives[3] - run_objectives[1],
        "fixed_dispersion_key" => dispersion_key, "fixed_dispersion" => common,
        "finite_difference_step" => step, "maximum_gradient_check_error" => fd_error,
        "saved_country_objective_error" => saved_error, "nested_location_likelihood_error" => nested_error,
        "mapped_shared_training_log_likelihood" => nested_score,
        "fixed_country_training_log_likelihood" => saved_common_score,
    ))
    replayed = write_training_fit(mkdir(output), panel, best, runs, record)
    @assert abs(best.score - replayed) < 1e-8
    @assert replayed + 1e-8 >= max(nested_score, saved_common_score)
    println(join(locations, ", "), " selected = ", record["selected_fit"])
    flush(stdout)
    return record
end

function provenance(recipe, started)
    Dict("commit" => readchomp(Cmd(["git", "-C", ROOT, "rev-parse", "HEAD"])),
         "tracked_changes" => !isempty(readchomp(Cmd(["git", "-C", ROOT, "status", "--porcelain", "--untracked-files=no"]))),
         "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
         "recipe_sha256" => digest(recipe), "parent_recipe_sha256" => digest(joinpath(@__DIR__, "parent.jl")),
         "synthetic" => false, "julia" => string(VERSION), "threads" => Threads.nthreads(),
         "blas_threads" => BLAS.get_num_threads(), "started_at_utc" => started, "finished_at_utc" => now(UTC))
end

function score_refit(files, weather_file, old, shared, dispersion_key, locations, fit_path)
    previous = compare_country(shared, old, dispersion_key, locations)
    refit = load_pilot_tuning_fit(files, weather_file, fit_path)
    @assert refit.parameters[dispersion_key] == shared.parameters[dispersion_key]
    check_bounds(refit.parameters, refit.fit_record, dispersion_key)
    scored = tuning_score_rows(refit.panel, refit.parameters, refit.fit_record)
    train = plain_csv(read(joinpath(fit_path, "locations.csv"), String))
    results = map(previous.results, scored, train) do baseline, fitted, native
        b = baseline.totals
        @assert b.location == fitted.location_id == native["location_id"]
        @assert b.training_weeks == fitted.training_weeks == parse(Int, native["training_weeks"])
        @assert abs(fitted.training_log_likelihood - parse(Float64, native["log_likelihood"])) < 1e-8
        @assert length(baseline.weeks) == length(fitted.tuning) == 52
        weeks = map(baseline.weeks, fitted.tuning) do (id, start, stop, shared_mass, _, fixed_mass), w
            @assert (id, start, stop) == (w.location_id, w.week_start, w.week_end)
            (id, start, stop, shared_mass, fixed_mass, w.log_score)
        end
        refit_score = sum(w -> w.log_score, fitted.tuning)
        totals = (; location=b.location, training_weeks=b.training_weeks,
                  training_shared=b.training_shared, training_country_fixed=b.training_country_common,
                  training_country_refit=fitted.training_log_likelihood, tuning_weeks=b.tuning_weeks,
                  tuning_shared=b.tuning_shared, tuning_country_fixed=b.tuning_country_common,
                  tuning_country_refit=refit_score, shared_gain_fixed=b.common_gain,
                  shared_gain_refit=b.tuning_shared-refit_score)
        return (; totals, weeks)
    end
    metadata = previous.metadata
    metadata["label"] = basename(fit_path)
    metadata["refit_run_sha256"] = digest(joinpath(fit_path, "run.toml"))
    metadata["refit_parameters_sha256"] = digest(joinpath(fit_path, "parameters.toml"))
    return (; results, metadata)
end

function run_comparison(demography, training, tuning, weather_file, temporal, countries, output)
    started = now(UTC)
    mkpath(dirname(output))
    mkdir(output)
    weather = Geo.read_weather(weather_file)
    config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "linear-temporal.toml"))
    joint_train = training_arm(RetainedObservationFiles(demography, training, nothing), weather, temporal,
                               collect(IDS); expected_config=config)
    exact_joint = sum(joint_train.panel) do row
        dispersion = (; shape=joint_train.parameters["japan_nb2_shape"],
                       concentration=joint_train.parameters["pcr_concentration"])
        exact_training_score(row, joint_train.parameters, joint_train.fit_record, dispersion)
    end
    @assert abs(exact_joint - joint_train.fit_record["selected_fit"]["log_likelihood"]) < 1e-8
    mktempdir() do scratch
        training_exports = map(COUNTRY_FOLDS) do (fold, key, locations)
            began = now(UTC)
            split = mkdir(joinpath(scratch, fold))
            country_training = select_observations(training, joinpath(split, "training.csv"), locations)
            files = RetainedObservationFiles(demography, country_training, nothing)
            country = training_arm(files, weather, joinpath(countries, fold), locations)
            refit_country(joint_train, country, key, locations, joinpath(output, fold), began)
            country_training
        end

        # Read tuning outcomes after both training endpoints have been selected and saved.
        shared = read_comparison_fit(RetainedObservationFiles(demography, training, tuning), weather_file, temporal;
                                     expected_config=config)
        comparisons = map(COUNTRY_FOLDS, training_exports) do (fold, key, locations), country_training
            country_tuning = select_observations(tuning, joinpath(scratch, fold, "tuning.csv"), locations)
            files = RetainedObservationFiles(demography, country_training, country_tuning)
            old = read_comparison_fit(files, weather_file, joinpath(countries, fold))
            score_refit(files, weather_file, old, shared, key, locations, joinpath(output, fold))
        end
        rows = reduce(vcat, [c.results for c in comparisons])
        scores = joinpath(output, "scores.csv")
        weeks = joinpath(output, "weeks.csv")
        open(scores, "w") do io
            csv(io, keys(first(rows).totals)...)
            foreach(row -> csv(io, values(row.totals)...), rows)
        end
        open(weeks, "w") do io
            csv(io, "location", "start", "end", "shared", "country_fixed", "country_refit")
            for row in rows, week in row.weeks
                csv(io, week...)
            end
        end
        run = merge(provenance(@__FILE__, started), Dict(
            "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "shared" => shared.metadata, "country" => [c.metadata for c in comparisons],
            "scores_sha256" => digest(scores), "weeks_sha256" => digest(weeks)))
        open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
        print(read(scores, String))
    end
end

run_comparison(ARGS...)
```

</details>
