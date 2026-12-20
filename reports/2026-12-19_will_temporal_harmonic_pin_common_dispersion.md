# The temporal harmonic fit choice at common observation dispersion

Empirical. Replacing the configured two-pair harmonic fit with the higher-training-likelihood warm start flipped Hokkaido's 2017 ranking at both common dispersions. The linear-minus-harmonic gain moved from −8.13 to +7.00 at the harmonic anchor and from −3.27 to +3.83 at the linear anchor. The choice of harmonic fit therefore affects the Hokkaido interpretation used in the M4 fit-pinning decision. [M4 freeze and fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Optimiser handoff](https://github.com/will-s-hart/rsv-seasonality/pull/443)

All three forecasts kept their trained Japan weekly count means and US PCR positivity probabilities, including the Japan sentinel-site offset and the US reported-test conditioning. The two anchors were set from the configured fits before scoring. The harmonic and linear anchors were NB2 shapes 8.69781 and 3.71884 in Japan and beta-binomial PCR concentrations 175.47405 and 84.04402 in the US. Gains are summed linear minus harmonic log predictive masses on identical complete native weeks. [Configured-pair comparison](2026-12-17_will_temporal_common_dispersion.md)

| Location | 2017 weeks | Harmonic anchor, configured | Harmonic anchor, warm | Linear anchor, configured | Linear anchor, warm |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −8.13 | +7.00 | −3.27 | +3.83 |
| Okinawa | 52 | −1.78 | −1.76 | +1.68 | +1.69 |
| HHS Region 1 | 52 | +13.83 | +13.83 | +15.14 | +15.14 |
| HHS Region 5 | 52 | +16.45 | +16.45 | +14.39 | +14.39 |

In Okinawa, harmonics led at the harmonic anchor and linear weather led at the linear anchor. Switching harmonic fits moved those gains by 0.02 and 0.01 log units. Linear weather led both US regions under both anchors, with shifts smaller than `1.4e-7` log units.

The producing records use the same 830 complete 2013–2016 training weeks and 0.02 daily prehistory ceiling. The warm start re-encoded an endpoint first found under the 0.005 ceiling and passed the gradient cutoff at iteration zero. It improved the harmonic training likelihood by 4.72159 log units. All three selected endpoints met the `1e-4` maximum absolute transformed-gradient criterion. [Configured fits and producing command](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Warm-start fit and producing command](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md#reproduction)

| Saved fit | Starts | Training log likelihood | Optimiser objective | Maximum absolute gradient |
| --- | ---: | ---: | ---: | ---: |
| Configured harmonics | 24 seeded | −3054.58557 | 3054.58557 | `5.81e-5` |
| Warm-start harmonics | 1 deterministic | −3049.86398 | 3049.86398 | `3.46e-5` |
| Configured linear weather | 8 seeded | −3333.46851 | 3333.46851 | `2.82e-7` |

This comparison stops at two shared dispersions applied to fixed forecasts from one training origin and one tuning year. The forecast trajectories reflect the observation dispersions each fit estimated during training. Applying each fit's own dispersion reproduced all 624 saved fit-week masses within `2.28e-12` log units. The freeze proposal scores each fit with its training-estimated dispersion, and Will and Torkel own the choice of saved fit pins. [Okinawa model-specific scoring](2026-12-17_will_okinawa_tuning_blocks.md) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.7 from the repository root at `0763311`. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs and `TRAINING_CSV` and `TUNING_CSV` to the separate all-location baseline exports for 2013–2016 and 2017. Set `SAVED_TEMPORAL` to the configured temporal output containing `harmonic/`, `linear/` and `tuning/weeks.csv`. Set `SAVED_WARM` to the warm-start output containing `selected/` and the five-fit `tuning/weeks.csv`. Set `OUTPUT` to a new scratch directory with an existing parent. The command writes `scores.csv` and `run.toml` with the input and fit digests, settings and upstream start records. The score file SHA-256 is `aa43a9fd0f1a4b97604a8485f439182e24b4632dd86a393a0f66bd0e48cea008`. [Configured inputs and recipe](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Warm-start recipe](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md#reproduction)

```sh
recipe="$(mktemp)"
trap 'rm -f "$recipe"' EXIT
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
    reports/2026-12-19_will_temporal_harmonic_pin_common_dispersion.md > "$recipe"
OPENBLAS_NUM_THREADS=1 "${RSV_JULIA:-julia}" --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$recipe" \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$SAVED_TEMPORAL" "$SAVED_WARM" "$OUTPUT"
```

<details>
<summary>Julia scoring recipe</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather, configured, warm, output = ARGS
@assert !ispath(output)
started = now(UTC)
names = ("configured_harmonic", "warm_harmonic", "linear")
directories = (joinpath(configured, "harmonic"), joinpath(warm, "selected"),
               joinpath(configured, "linear"))
configs = map(("harmonic", "linear")) do model
    read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$model-temporal.toml"))
end
saved = map((configs[1], nothing, configs[2]), directories) do expected_config, directory
    read_pilot_tuning_fit(directory; expected_config)
end
harmonic_record, warm_record = saved[1].fit_record, saved[2].fit_record
@assert all(key -> warm_record[key] == harmonic_record[key],
    ("variant", "japan_law", "pcr_law", "lag_days", "locations", "screen", "history_max"))
@assert warm_record["warm_start"]["phase"] == "selected"
@assert warm_record["warm_start"]["source_history_max"] == 0.005
dispersions = map(saved) do fit
    (; shape=fit.parameters["japan_nb2_shape"], concentration=fit.parameters["pcr_concentration"])
end
anchor_names = ("configured_harmonic", "linear")
anchors = (dispersions[1], dispersions[3])

input = RetainedObservationFiles(demography, training, tuning)
fits = map(saved) do fit
    load_pilot_tuning_fit(input, weather, fit.fit_record, fit.parameters)
end
@assert all(fit -> fit.observation_digests == fits[1].observation_digests, fits)
references = map((configured, warm)) do directory
    joinpath(directory, "tuning", "weeks.csv")
end
configured_weeks, warm_weeks = map(path -> plain_csv(read(path, String)), references)
own_weeks = (configured_weeks, warm_weeks, configured_weeks)
own_indices = ("1", "5", "2")

mkdir(output)
score_path = joinpath(output, "scores.csv")
max_weekly_error = Ref(0.0)
open(score_path, "w") do io
    csv(io, "location", "weeks", "anchor", "dispersion", names..., "configured_gain", "warm_gain")
    for location in harmonic_record["locations"]
        japan = Geo.is_japan(location)
        first_week = japan ? Date(2017, 1, 2) : Date(2017, 1, 1)
        keys = [(start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
        totals = map(eachindex(fits)) do index
            fit = fits[index]
            row = only(filter(row -> row.id == location, fit.panel))
            prediction = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
            @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
            weeks = findall(week -> week["strict_period"] == "tune", row.rows)
            week_keys(rows) = [(Date(week["week_start"]), Date(week["week_end"])) for week in rows]
            @assert week_keys(row.rows[weeks]) == keys
            observations, means = row.observations[weeks], prediction.means[weeks]
            masses_at(dispersion) = exact_training_mass.(observations, means, Ref(dispersion))
            reference = filter(week -> week["location_id"] == location &&
                week["fit"] == own_indices[index], own_weeks[index])
            @assert week_keys(reference) == keys
            error = maximum(abs, masses_at(dispersions[index]) .-
                [parse(Float64, week["log_score"]) for week in reference])
            @assert error <= 1e-9
            max_weekly_error[] = max(max_weekly_error[], error)
            masses = map(masses_at, anchors)
            @assert all(isfinite, Iterators.flatten(masses))
            sum.(masses)
        end
        for i in eachindex(anchors)
            configured_total, warm_total, linear_total = map(scores -> scores[i], totals)
            dispersion = japan ? anchors[i].shape : anchors[i].concentration
            csv(io, location, length(keys), anchor_names[i], dispersion,
                configured_total, warm_total, linear_total,
                linear_total - configured_total, linear_total - warm_total)
        end
    end
end
fit_records = map(names, directories, fits) do name, directory, fit
    Dict("model" => name, "training_record" => fit.fit_record,
         "run_sha256" => digest(joinpath(directory, "run.toml")),
         "parameters_sha256" => digest(joinpath(directory, "parameters.toml")))
end
run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
    "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
    "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "observation_sha256" => fits[1].observation_digests,
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "anchors" => Dict(name => Dict("japan_nb2_shape" => dispersion.shape,
                                   "pcr_concentration" => dispersion.concentration)
                      for (name, dispersion) in zip(anchor_names, anchors)),
    "weekly_reference_sha256" => collect(map(digest, references)), "fits" => collect(fit_records),
    "max_own_dispersion_weekly_error" => max_weekly_error[], "scores_sha256" => digest(score_path))
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
```

</details>
