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
