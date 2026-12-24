**Ready for review**

# M7 C5 climate slopes for the full panel, four omissions and each country

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `fdce50b` · Source `c2293138430c85e9b19b385ffcd1f9d87a487a2a` on `torkel/2026-12-24-m7-c5-slope-table`. Review the [slope table](#empirical-sensitivity-analysis-post-hoc) and [results summary](../notes/results.md#m7-checks-behind-the-papers-claims) together in one PR.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a sign reversal without Okinawa weakens a claim about the direction of the humidity response. A 3.00-log-unit profile region containing the origin would weaken the case for a weather response. [Will’s profile analysis](https://github.com/will-s-hart/rsv-seasonality/pull/635) addresses the second question separately.

## Empirical sensitivity analysis (post hoc)

**Only omitting Okinawa reversed the humidity slope**, from +0.01972 to −0.00791 per g/kg. Japan and the US also gave opposite signs. These results weaken the case for a consistently positive humidity response. The temperature slope stayed negative in all seven fits. It moved from −0.01283 to −0.00394 per °C when Okinawa was omitted.

Each slope gives the change in log daily reproduction potential per unit increase in one variable, holding the other fixed. Each fit shared a pair of slopes across the locations retained for training in 2013–2016.

| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: |
| All four locations | −0.01283 | +0.01972 |
| Without Hokkaido | −0.01300 | +0.02197 |
| Without Okinawa | −0.00394 | −0.00791 |
| Without HHS Region 1 | −0.01310 | +0.02036 |
| Without HHS Region 5 | −0.01558 | +0.02270 |
| Japan only | −0.02181 | +0.02766 |
| US only | −0.00529 | −0.00233 |

For the first five rows, divide each [fitted weight](../data/pilots/m5-blind/fits/) by the corresponding [training standard deviation](../scripts/pilot_weather_directions.jl#L34-L55) for the retained locations. Omitting Okinawa changed the fitted humidity weight from +0.109720 to −0.032759. Both scales were positive (5.563826 and 4.142069 g/kg respectively), so rescaling cannot explain the reversal. The comparison changes the whole fit and cannot isolate a local effect in Okinawa.

The [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) estimated their own dispersion. The last two rows retain the five decimal places published there. The [2017 gains in M4](2026-12-19_will_country_linear_common_dispersion_refit.md#matched-2017-scores) use the same forecasts scored at the joint fit’s dispersion.

## Reproduce the table

Run at the repository root with Julia 1.13.5. Standard output gives the Markdown table. Standard error shows the two humidity weights and scales. The calculation uses unrounded values for the five pinned fits.

```sh
julia --startup-file=no --project=. - <<'JL'
using TOML, Printf
println("| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |")
println("| --- | ---: | ---: |")
sites = Dict("JP-01" => "Hokkaido", "JP-47" => "Okinawa",
             "hhs1" => "HHS Region 1", "hhs5" => "HHS Region 5")
for fold in ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
    dir = joinpath("data", "pilots", "m5-blind", "fits", fold, "linear")
    run = TOML.parsefile(joinpath(dir, "run.toml"))
    @assert run["training_only"] && run["training_bounds"] == ["2013-01-01", "2016-12-31"]
    @assert run["variant"] == "linear" && run["screen"] == "baseline" && run["lag_days"] == 0
    @assert !run["synthetic"] && run["selected_fit"]["converged"]
    omitted = setdiff(keys(sites), run["locations"])
    label = isempty(omitted) ? "All four locations" : "Without " * sites[only(omitted)]
    w = TOML.parsefile(joinpath(dir, "parameters.toml"))["weights"]
    sd = run["weather_sd"]
    t, q = w ./ sd
    println(replace(@sprintf("| %s | %+.5f | %+.5f |", label, t, q), '-' => '−'))
    if fold in ("temporal", "hold-okinawa")
        @printf(stderr, "%s humidity %+.6f / %.6f\n", fold, w[2], sd[2])
    end
end
source = read("reports/2026-12-19_will_country_linear_pooling.md", String)
for (name, phrase) in (("Japan", "Japan"), ("US", "the US"))
    pair = match(Regex(raw"\(([+−]\d+\.\d+), ([+−]\d+\.\d+)\) for " * phrase), source)
    println("| $name only | $(pair[1]) | $(pair[2]) |")
end
JL
```

**Checks and limits.** The command reproduced all seven rows byte for byte. It identifies each omission from the retained locations in the fit record. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. I ran no empirical refits or scoring and used no 2018–2019 outcomes.

**Next action.** The table is ready for independent review. C5 also needs the separate profile region on `main`. Under the [queue](../notes/analysis-plan.md#queue), methods drafting awaits [outline #630](https://github.com/will-s-hart/rsv-seasonality/pull/630). Response shape awaits both the outline and C5.

Run: 2026-12-24 17:13

## Publication record

Starting commit `c2293138430c85e9b19b385ffcd1f9d87a487a2a`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_16_torkel_codex.md`
