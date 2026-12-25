**Work in progress**

# Which days count in Figure 2 and the slope comparison?

**For the [methods review](https://github.com/will-s-hart/rsv-seasonality/pull/648), please distinguish the full weather calendar from the complete weeks used to fit the model.** A concise sentence for the weather-scaling paragraph is “We standardised weather using every day of 2013–2016 at each retained location, including days in weeks that crossed a study boundary. Only complete weeks contributed to the observation likelihood.”

[M8 #627, items 1, 2 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627) · Base `main` at `9008fd0d43f65181d2d439c9942899925832f40b`. This clarifies the [methods handoff](https://github.com/will-s-hart/rsv-seasonality/pull/647) using the committed empirical summaries.

| Quantity | Which weeks or days count |
| --- | --- |
| [Training likelihood](../scripts/pilot_training_profile.jl#L168-L187) | 830 location-weeks. Each prefecture supplied 207 complete weeks from 7 January 2013 to 25 December 2016. Each US region supplied 208 from 6 January 2013 to 31 December 2016. |
| [Weather scaling](../scripts/pilot_weather_directions.jl#L50-L57) and [Figure 2](../manuscript/figures/02-observed-weather-and-responses.svg) | 1,461 calendar days per location, giving 5,844 location-days across 133 occupied cells. The [response export](../scripts/pilot_fitted_weather_response.jl#L5-L13) includes the final six days of 2016 in Japan even though the last complete training week ended on 25 December. |
| [Partial-slope signs](../scripts/pilot_shared_response_sign_figure.jl#L7-L17) | 5,134 location-days in the 87 cells occupied by both countries. The linear and neural slopes had opposite signs on 3,907 of those days for temperature (76.1%) and 3,507 for specific humidity (68.3%). |

The [M6 percentages](../notes/results.md#m6-interpretation) count each eligible location-day once. A cell with many observations therefore contributes more than a sparsely occupied one. The two countries need only have experienced weather in the same cell at some time during training. Their dates need not coincide.

<details>
<summary>Reproduce from the repository root with Julia 1.13.5</summary>

Panel C lists both country counts once per occupied cell. The last calculation adds the published opposite-sign counts and denominators across locations for each predictor.

```sh
julia --startup-file=no --project=. - <<'JL'
include("scripts/pilot_weather_directions.jl")
include("scripts/pilot_shared_response_sign_figure.jl")
for id in LOCATIONS
    w = training_starts(id)
    println(id, " ", first(w), " to ", last(w) + Day(6), " ", length(w), " weeks, ",
            length(REFERENCE), " weather reference days")
end
println(sum(id -> length(training_starts(id)), LOCATIONS), " weeks")
println(length(LOCATIONS) * length(REFERENCE), " reference location-days")
svg = read("manuscript/figures/02-observed-weather-and-responses.svg", String)
panel = first(split(last(split(svg, "C   Shared linear")), "D   Shared neural"))
cells = [parse.(Int, m.captures) for m in eachmatch(r"Japan (\d+), US (\d+)", panel)]
shared = filter(c -> all(>(0), c), cells)
println((length(cells), sum(sum, cells), length(shared), sum(sum, shared)))
for k in 1:2
    n, d = map(sum, zip((r.slopes[k] for r in SIGN_COUNTS)...))
    @printf("%d/%d = %.1f%%\n", n, d, 100n/d)
end
JL
```

</details>

**Checks and limits.** The calendar and Figure 2 totals agreed, and the shared-cell count of location-days matched both slope denominators. The report’s Julia command, `make docs PYTHON="python3 -B"` and `git diff --cached --check` for the report passed in a disposable Git copy. I did not refit models, recompute derivatives or use evaluation outcomes.

**Next action.** No separate PR is needed for this clarification. The [queue](../notes/analysis-plan.md#queue) requires the [C5 table in #649](https://github.com/will-s-hart/rsv-seasonality/pull/649) on `main` before Torkel drafts response shape. Only the [profile component](../data/pilots/m7-c5-slope-profile/README.md) of C5 is present on this base.

Run: 2026-12-25 12:10

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-weather-calendar-denominators` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-weather-calendar-denominators?expand=1).

- Added `reports/2026-12-25_11_torkel_codex.md`
