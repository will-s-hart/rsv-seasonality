# Measured versus seasonal-profile weather in the final 2017 US weeks

Empirical. In the final 13 complete 2017 weeks, the measured-weather linear forecast led the saved two-pair harmonics by 54.46 log units in HHS Region 1 and 36.71 in Region 5 at each fit’s training-estimated PCR dispersion. Substituting the training-average seasonal weather profile left leads of 44.96 and 27.80. Measured weather added 9.50 and 8.91, or 17% and 24% of the respective late-block leads. At the harmonic fit’s training concentration shared across all three forecasts, measured weather added 16.21 of the 21.38 log units in Region 1 and 15.81 of the 30.46 in Region 5. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Seasonal-profile comparison](2026-12-18_will_temporal_weather_anomalies.md) · [Common-dispersion comparison](2026-12-17_will_temporal_common_dispersion.md)

This exploratory split follows the omission comparison, in which removing the same 1 October–30 December block reversed both annual rankings at the fitted dispersions. The first 39 native weeks ran from 1 January to 30 September. Both linear forecasts use the same saved zero-lag fit, with the profile arm feeding in each location’s average 2013–2016 weather by month and day from 1 January 2017 onward. The harmonics follow their saved fit. All three forecasts use the same pinned demography and beta-binomial log predictive masses conditional on the same observed PCR test totals. At fit-specific dispersion the harmonic and linear concentrations are 175.474 and 84.044, respectively. The common comparison holds the forecasts fixed and scores all three at 175.474, the harmonic anchor already used in #451. [Configured fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Training-estimated PCR anchors](https://github.com/will-s-hart/rsv-seasonality/pull/451)

| HHS Region | PCR dispersion | Weeks | Harmonics | Measured | Profile | Measured − profile | Profile − harmonics | Measured − harmonics |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Fit-specific | 39 | −113.97 | −119.67 | −119.10 | −0.57 | −5.13 | −5.70 |
| 1 | Fit-specific | 13 | −150.14 | −95.69 | −105.18 | +9.50 | +44.96 | +54.46 |
| 1 | Fit-specific | 52 | −264.11 | −215.35 | −224.28 | +8.93 | +39.83 | +48.76 |
| 1 | Common harmonic | 39 | −113.97 | −121.52 | −118.20 | −3.31 | −4.24 | −7.55 |
| 1 | Common harmonic | 13 | −150.14 | −128.77 | −144.97 | +16.21 | +5.17 | +21.38 |
| 1 | Common harmonic | 52 | −264.11 | −250.28 | −263.18 | +12.89 | +0.93 | +13.83 |
| 5 | Fit-specific | 39 | −171.63 | −186.43 | −184.69 | −1.74 | −13.06 | −14.80 |
| 5 | Fit-specific | 13 | −119.56 | −82.85 | −91.76 | +8.91 | +27.80 | +36.71 |
| 5 | Fit-specific | 52 | −291.19 | −269.28 | −276.45 | +7.16 | +14.74 | +21.91 |
| 5 | Common harmonic | 39 | −171.63 | −185.64 | −177.80 | −7.84 | −6.17 | −14.01 |
| 5 | Common harmonic | 13 | −119.56 | −89.09 | −104.90 | +15.81 | +14.66 | +30.46 |
| 5 | Common harmonic | 52 | −291.19 | −274.74 | −282.70 | +7.96 | +8.49 | +16.45 |

In the first 39 weeks harmonics led both linear forecasts under either dispersion rule. The measured-minus-profile contrast changes 2017 weather within one fitted linear forecast and can include state differences carried into the final block from earlier in the year. The profile-minus-harmonics contrast includes differences in the fitted renewal and reporting parameters, as well as dispersion in the fit-specific comparison. The split describes predictive scores for this tuning year and profile. It informs interpretation of paired temporal scores for the first M4 checklist item and stops at the existing fixed forecasts. [Pilot freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Sensitivity after training linear weather at common dispersion

The measured-weather increment remained the larger part of the late lead in both regions when we reused the #496 linear fit trained with both observation dispersions fixed at the original two-pair harmonic fit’s values. In the final 13 weeks, switching from the repeated profile to measured weather added 18.04 of 19.95 log units in Region 1 (90%) and 19.20 of 28.07 in Region 5 (68%). The annual measured-weather forecast still led harmonics in both regions, by 13.60 and 14.65. The annual profile forecast trailed harmonics by 2.87 in Region 1 and led by 0.29 in Region 5. [Saved constrained training fit](2026-12-19_will_four_harmonics_common_dispersion.md) · [#496](https://github.com/will-s-hart/rsv-seasonality/pull/496)

| HHS Region | Weeks | Harmonics | Measured | Profile | Measured − profile | Profile − harmonics | Measured − harmonics |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 13 | −150.14 | −130.19 | −148.23 | +18.04 | +1.91 | +19.95 |
| 1 | 52 | −264.11 | −250.51 | −266.98 | +16.47 | −2.87 | +13.60 |
| 5 | 13 | −119.56 | −91.48 | −110.69 | +19.20 | +8.87 | +28.07 |
| 5 | 52 | −291.19 | −276.54 | −290.90 | +14.36 | +0.29 | +14.65 |

Both linear arms use the same constrained fit and measured weather through 2016. The profile arm repeats the #477 substitution from 1 January 2017. The reference remains the original two-pair harmonic forecast. All three arms use the same PCR concentration of 175.474 and the same complete native weeks as above. This check uses one saved constrained fit and the same exploratory block.

## Reproduction

The reported computation used `0763311`, Julia 1.12.7, one Julia thread, one BLAS thread and the pinned pilot-profile environment. Run the command from the repository root containing both reports. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, `REGIONAL_WEATHER` and `SAVED_TEMPORAL` to the #477 inputs and #432 saved fits. Use the separate baseline-screened training and tuning outcome exports. Set `RSV_JULIA` to Julia 1.12.7 and `OUTPUT` to a new scratch directory. This command runs the #477 recipe verbatim before summing the blocks at fit-specific and common PCR dispersion. [Input digests and substitutions](2026-12-18_will_temporal_weather_anomalies.md#reproduction) · [Input and fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Shell command and Julia score aggregation</summary>

```sh
{
    awk '/<<.JULIA./ {recipe=1; next} /^JULIA$/ {exit} recipe' \
        reports/2026-12-18_will_temporal_weather_anomalies.md
    awk '/^```julia$/ {recipe=1; next} recipe && /^```$/ {exit} recipe' \
        reports/2026-12-19_will_late_us_weather_anomalies.md
} | OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_TEMPORAL" "$OUTPUT"
```

```julia
# The #477 recipe above defines the saved fits, the three forecast arms and their scores.
regions = ("hhs1", "hhs5")
blocks = (1:39, 40:52, 1:52)
concentration = harmonic.parameters["pcr_concentration"]
block_path = joinpath(output, "blocks.csv")
open(block_path, "w") do io
    csv(io, "location", "dispersion", "start", "end", "weeks", "harmonics",
        "actual_weather", "repeated_profile", "actual_minus_profile",
        "profile_minus_harmonics", "actual_minus_harmonics")
    for region in regions
        i = findfirst(row -> row.id == region, linear.panel)
        location_scores = map(rows -> rows[i].tuning, scores)
        expected_weeks = [(start, start + Day(6)) for start in Date(2017, 1, 1):Week(1):Date(2017, 12, 24)]
        @assert all(weekly -> [(w.week_start, w.week_end) for w in weekly] == expected_weeks, location_scores)
        own_masses = map(weekly -> [w.log_score for w in weekly], location_scores)
        common_masses = map(panels, arm_fits) do panel, fit
            row = panel[i]
            indices = findall(w -> w["strict_period"] == "tune", row.rows)
            prediction = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
            exact_training_mass.(row.observations[indices], prediction.means[indices], Ref((; concentration)))
        end
        @assert common_masses[1] == own_masses[1]
        @assert all(isfinite, Iterators.flatten(common_masses))
        for (rule, masses) in (("own", own_masses), ("common_harmonic", common_masses)), block in blocks
            h, a, p = map(weekly -> sum(view(weekly, block)), masses)
            csv(io, region, rule, expected_weeks[first(block)][1], expected_weeks[last(block)][2],
                length(block), h, a, p, a - p, p - h, a - h)
        end
    end
end
record = merge(TOML.parsefile(joinpath(output, "run.toml")), Dict(
    "regions" => collect(regions), "native_week_blocks" => [collect(block) for block in blocks],
    "anchor" => "Training concentration of the saved two-pair harmonic fit",
    "common_pcr_concentration" => concentration, "blocks_sha256" => digest(block_path),
    "finished_at_utc" => now(UTC),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "blocks-run.toml"), "w")
print(read(block_path, String))
```

</details>

The replay reproduced #477’s annual `scores.csv` byte for byte (`983407ef15f875c83b8b24f6125d27a4b0d7e8a11feeda4115ad67893a2c4ddb`). Both blocks matched the actual-minus-harmonics gains in the omission comparison within `1e-9` under both dispersion rules. The first 39 and last 13 weeks sum to the annual score in every arm and dispersion rule within `1e-9`. Only the isolated 2013–2016 and 2017 outcome exports entered the scores. The command also writes `blocks.csv` (SHA-256 `87879b2391cd412259d020d5a163f01a1f0e163a5ffe5f0624a99ae6c3181954`) and `blocks-run.toml` with the exact block indices, common concentration, input and output digests, fit settings and saved optimisation diagnostics.

### Constrained linear fit

The constrained replay used `ff7fcb8` and the same Julia environment and isolated exports. Set `CONSTRAINED_TEMPORAL` to the extracted #496 `m4-four-harmonics-common-dispersion-20261219.tar.gz` directory containing `linear/run.toml`, `linear/parameters.toml`, and the comparison `run.toml`, `weeks.csv` and `scores.csv`. Use the same variables as above and a fresh `OUTPUT` directory. The run checks the source record digest and its pins for the constrained fit, harmonic anchor and archived weekly and annual scores. [#496 settings and provenance](2026-12-19_will_four_harmonics_common_dispersion.md#reproduction)

<details>
<summary>Shell command and Julia constrained-fit scoring</summary>

```sh
export CONSTRAINED_TEMPORAL
{
    awk '/<<.JULIA./ {recipe=1; next} /^JULIA$/ {exit} recipe' \
        reports/2026-12-18_will_temporal_weather_anomalies.md
    awk '/^```julia$/ {recipe=1; next} /^```$/ {recipe=0} recipe' \
        reports/2026-12-19_will_late_us_weather_anomalies.md
} | OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_TEMPORAL" "$OUTPUT"
```

```julia
# Continue after the original block replay with the already-constrained #496 fit.
@assert digest(score_path) == "983407ef15f875c83b8b24f6125d27a4b0d7e8a11feeda4115ad67893a2c4ddb"
@assert digest(block_path) == "87879b2391cd412259d020d5a163f01a1f0e163a5ffe5f0624a99ae6c3181954"
source = ENV["CONSTRAINED_TEMPORAL"]
source_run_path = joinpath(source, "run.toml")
@assert digest(source_run_path) == "b4e7a334b42ab52deaeb3c21d9cefb97b492420594d20cd166d6ea5c084bb086"
source_run = TOML.parsefile(source_run_path)
refit_path = joinpath(source, "linear")
@assert digest(joinpath(refit_path, "run.toml")) == source_run["refit_linear"]["run_sha256"]
@assert digest(joinpath(refit_path, "parameters.toml")) == source_run["refit_linear"]["parameters_sha256"]
@assert record["fits"][1]["parameters_sha256"] == source_run["anchor"]["parameters_sha256"]
@assert record["fits"][1]["run_sha256"] == source_run["anchor"]["run_sha256"]
refit = load_pilot_tuning_fit(input, weather, refit_path)
@assert refit.observation_digests == linear.observation_digests
@assert refit.fit_record["variant"] == "linear" && refit.fit_record["lag_days"] == 0
@assert refit.parameters["japan_nb2_shape"] == refit.fit_record["fixed_japan_nb2_shape"] == harmonic.parameters["japan_nb2_shape"]
@assert refit.parameters["pcr_concentration"] == refit.fit_record["fixed_pcr_concentration"] == concentration
selected = refit.fit_record["selected_fit"]
@assert selected["converged"] && selected["gradient_maximum"] <= 1e-4

reference_weeks_path = joinpath(source, "weeks.csv")
reference_scores_path = joinpath(source, "scores.csv")
@assert digest(reference_weeks_path) == source_run["weeks_sha256"]
@assert digest(reference_scores_path) == source_run["scores_sha256"]
reference_weeks = plain_csv(read(reference_weeks_path, String))
reference_scores = plain_csv(read(reference_scores_path, String))
refit_actual = tuning_score_rows(refit.panel, refit.parameters, refit.fit_record)
@assert isapprox(sum(r -> r.training_log_likelihood, refit_actual), selected["log_likelihood"]; atol=1e-6, rtol=0)
region_indices = [findfirst(r -> r.id == region, refit.panel) for region in regions]
refit_profile = tuning_score_rows(map(repeated_profile, refit.panel[region_indices]), refit.parameters, refit.fit_record)
refit_block_path = joinpath(output, "refit-blocks.csv")
open(refit_block_path, "w") do io
    println(io, first(readlines(block_path)))
    for (j, (region, i)) in enumerate(zip(regions, region_indices))
        h = only(r for r in scores[1] if r.location_id == region)
        a, p = refit_actual[i], refit_profile[j]
        @assert a.training_weeks == p.training_weeks && a.training_log_likelihood == p.training_log_likelihood
        weeks = [(w.week_start, w.week_end) for w in h.tuning]
        @assert all(r -> [(w.week_start, w.week_end) for w in r.tuning] == weeks, (a, p))
        published = filter(w -> w["fit"] == "linear_refit" && w["location_id"] == region, reference_weeks)
        @assert [(Date(w["week_start"]), Date(w["week_end"])) for w in published] == weeks
        @assert maximum(abs(w.log_score - parse(Float64, ref["log_score"])) for (w, ref) in zip(a.tuning, published)) <= 1e-9
        published_annual = only(r["linear_refit"] for r in reference_scores if r["location_id"] == region)
        @assert isapprox(sum(w -> w.log_score, a.tuning), parse(Float64, published_annual); atol=1e-9, rtol=0)
        masses = map(r -> [w.log_score for w in r.tuning], (h, a, p))
        @assert all(isfinite, Iterators.flatten(masses))
        for block in blocks
            calendar, actual, repeated = map(weekly -> sum(view(weekly, block)), masses)
            csv(io, region, "common_harmonic_refit", weeks[first(block)][1], weeks[last(block)][2],
                length(block), calendar, actual, repeated, actual - repeated, repeated - calendar, actual - calendar)
        end
    end
end
refit_record = merge(record, Dict(
    "finished_at_utc" => now(UTC), "source_run_sha256" => digest(source_run_path),
    "reference_weeks_sha256" => source_run["weeks_sha256"], "reference_scores_sha256" => source_run["scores_sha256"],
    "refit_linear" => merge(source_run["refit_linear"], Dict("training_record" => refit.fit_record)),
    "refit_blocks_sha256" => digest(refit_block_path),
))
open(io -> TOML.print(io, refit_record; sorted=true), joinpath(output, "refit-blocks-run.toml"), "w")
print(read(refit_block_path, String))
```

</details>

The run reproduced the original annual and block score files byte for byte and matched the #496 measured-weather arm on all 104 US weeks and both annual totals within `1e-9`. Each pair of blocks summed to the annual score within `1e-9`. The original constrained fit’s maximum absolute training gradient was `1.15e-8`. The additional outputs are `refit-blocks.csv` (SHA-256 `8141fd8fa649edc9b51f4fb2f18dbd0678f56cac46475e210f671b996e73f354`) and `refit-blocks-run.toml` with the fit and score pins.
