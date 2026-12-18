# When same-country calibration reversed the 2017 rankings

Okinawa’s ranking reversal survived three of four block omissions. Omitting 3 July–1 October left linear weather ahead both blind (+368.62 log units) and calibrated (+151.12). This block gave linear its largest gain from calibration relative to harmonics, +468.35 log units, but harmonics still led on its calibrated scores. In HHS Region 1, omitting 1 October–30 December left harmonics ahead in both modes. Calibration lowered both models’ scores in that block, by 41.94 log units for harmonics and 27.19 for linear. [Full-year result](2026-12-17_will_same_country_calibration_tuning.md) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

This empirical sensitivity advances the M4 proposal’s scoring and same-country eligibility checklist by showing how the full-year paired results depend on the weeks included. The analysis uses the same fixed fits and calibration multipliers as the full-year comparison. For each target, split the 52 complete native weeks into four consecutive 13-week blocks starting with the first complete week. Each difference is linear weather minus harmonics. The omission columns show the paired difference over the other 39 weeks. The last two columns give the change in each model’s score from blind to calibrated within the block. All values are log units.

| Target | Omitted block | Blind within block | Calibrated within block | Blind after omission | Calibrated after omission | Harmonics change | Linear change |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 2 Jan–2 Apr | +73.08 | +131.86 | +201.32 | +202.72 | −2.21 | +56.57 |
| Hokkaido | 3 Apr–2 Jul | +177.81 | +158.52 | +96.59 | +176.07 | −2.98 | −22.27 |
| Hokkaido | 3 Jul–1 Oct | +47.26 | +24.19 | +227.15 | +310.40 | −2.02 | −25.08 |
| Hokkaido | 2 Oct–31 Dec | −23.75 | +20.02 | +298.15 | +314.57 | +2.08 | +45.84 |
| Okinawa | 2 Jan–2 Apr | +117.58 | −51.42 | −227.17 | +192.68 | +99.18 | −69.82 |
| Okinawa | 3 Apr–2 Jul | +281.95 | +116.77 | −391.54 | +24.49 | +1444.54 | +1279.36 |
| Okinawa | 3 Jul–1 Oct | −478.21 | −9.86 | +368.62 | +151.12 | +567.81 | +1036.16 |
| Okinawa | 2 Oct–31 Dec | −30.91 | +85.77 | −78.68 | +55.49 | −149.41 | −32.73 |
| HHS Region 1 | 1 Jan–1 Apr | −2.97 | −0.43 | −15.76 | +15.69 | −23.27 | −20.73 |
| HHS Region 1 | 2 Apr–1 Jul | −1.75 | −2.14 | −16.98 | +17.40 | −0.40 | −0.79 |
| HHS Region 1 | 2 Jul–30 Sep | −14.96 | +2.14 | −3.77 | +13.12 | −3.40 | +13.70 |
| HHS Region 1 | 1 Oct–30 Dec | +0.95 | +15.69 | −19.67 | −0.43 | −41.94 | −27.19 |
| HHS Region 5 | 1 Jan–1 Apr | +11.33 | −2.41 | +76.82 | +60.70 | +36.74 | +23.00 |
| HHS Region 5 | 2 Apr–1 Jul | −13.30 | −6.64 | +101.45 | +64.92 | +2.29 | +8.95 |
| HHS Region 5 | 2 Jul–30 Sep | +8.46 | +6.05 | +79.69 | +52.23 | +9.53 | +7.12 |
| HHS Region 5 | 1 Oct–30 Dec | +81.66 | +61.28 | +6.49 | −3.00 | +46.85 | +26.48 |

Hokkaido kept its linear lead in both modes after every omission. Region 5 kept its blind linear lead after every omission, while the calibrated lead turned into a 3.00-log-unit deficit without the final block. The block comparison stops at descriptive 2017 scores on the same candidate fits. The approved reporting rule and production fit selection remain with Will and Torkel. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.6 and the training, tuning, weather, demography and saved-fit inputs specified in the [full-year recipe](2026-12-17_will_same_country_calibration_tuning.md#reproduce-the-comparison). From the repository root, set `OUTPUT` to a fresh directory under `results/pilot_transfer_tuning_blocks/`. The command runs the full-year recipe and saves the scores for each block while it has the weekly distributions available. It verifies the common native calendar in both roles and reproduces the full-year `scores.csv` digest `7a9cca04472481c1cd1b067e8a4df54959a17fab55b8ed38215cf592d4c3403e`. The `blocks.csv` digest is `1a05fad5c9b125fa137228e2e388b5a2bf4b714cbe9e397c411a9129cdb8f689`. The run record includes the original fit pins, gradients, calibration settings and input digests. The only observations used are the isolated 2013–2016 training and 2017 tuning exports.

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
using Dates, TOML

const tuning_blocks = Dict{Tuple{String,String},Vector{Tuple{Float64,Float64}}}()
function save_tuning_blocks!(rows, target, role, observations, models, adjusted, tuning)
    first_day = Date(2017, 1, target in ("JP-01", "JP-47") ? 2 : 1)
    starts = first_day:Day(7):first_day+Day(7*51)
    @assert [Date(rows[index]["week_start"]) for index in tuning] == collect(starts)
    @assert [Date(rows[index]["week_end"]) for index in tuning] == collect(starts .+ Day(6))
    scores = map(Iterators.partition(tuning, 13)) do block
        (total_loglikelihood(observations[block], models[block]),
         total_loglikelihood(observations[block], adjusted[block]))
    end
    @assert all(pair -> all(isfinite, pair), scores)
    tuning_blocks[(target, role)] = scores
end

source = read("reports/2026-12-17_will_same_country_calibration_tuning.md", String)
recipe = split(split(source, "<<'JULIA'\n"; limit=2)[2], "\nJULIA\n"; limit=2)[1]
hook = "    return (; table, fit_pins, calibration_fit=fit)"
@assert count(hook, recipe) == 1
capture = "    save_tuning_blocks!(rows, target, role, observations, models, adjusted, tuning)"
include_string(Main, replace(recipe, hook => "$capture\n$hook"), "same_country_tuning_blocks")

for table in tables
    blocks = tuning_blocks[(table.target, table.role)]
    @assert length(blocks) == 4
    @assert isapprox(sum(first, blocks), table.blind; atol=1e-10, rtol=0)
    @assert isapprox(sum(last, blocks), table.calibrated; atol=1e-10, rtol=0)
end
block_file = joinpath(output, "blocks.csv")
open(block_file, "w") do io
    csv(io, "target", "week_start", "week_end", "blind_gap", "calibrated_gap",
        "blind_gap_omitted", "calibrated_gap_omitted", "harmonic_change", "linear_change")
    for (target, _) in folds
        harmonic = tuning_blocks[(target, "baseline")]
        linear = tuning_blocks[(target, "comparison")]
        blind_gaps = first.(linear) .- first.(harmonic)
        calibrated_gaps = last.(linear) .- last.(harmonic)
        first_day = Date(2017, 1, target in ("JP-01", "JP-47") ? 2 : 1)
        for block in eachindex(harmonic)
            start = first_day + Day(91*(block-1))
            csv(io, target, start, start+Day(90), blind_gaps[block], calibrated_gaps[block],
                sum(blind_gaps) - blind_gaps[block], sum(calibrated_gaps) - calibrated_gaps[block],
                last(harmonic[block]) - first(harmonic[block]), last(linear[block]) - first(linear[block]))
        end
    end
end
run["block_weeks"] = 13
run["blocks_sha256"] = digest(block_file)
run["source_recipe_sha256"] = digest("reports/2026-12-17_will_same_country_calibration_tuning.md")
run["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

Run: 2026-12-18 01:00
