**Ready for review**

# M7 C5 climate slopes for the full panel, four omissions and each country

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `fdce50b` · Source `c9e6824f976b62ccb13141805365aff1b84e46ca` on `torkel/2026-12-24-m7-c5-slope-table`. This revision brings the slope table and its interpretation together for one PR. The [results summary](../notes/results.md#m7-checks-behind-the-papers-claims) now links here.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a sign reversal without Okinawa weakens a claim about the direction of the humidity response. A 3.00-log-unit profile region containing the origin would weaken the case for a weather response. [PR #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) addresses that second question separately.

## Empirical sensitivity analysis (post hoc)

**Only omitting Okinawa reversed the shared humidity slope**, from +0.01972 to −0.00791 per g/kg. Japan and the US also gave opposite signs. These estimates weaken the case for a consistently positive humidity response. The temperature slope stayed negative in all seven fits and came closest to zero without Okinawa.

Each row gives the change in log daily reproduction potential for a unit increase in one variable with the other held fixed. Each fit shared both slopes across the locations retained for training on complete weeks in 2013–2016.

| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: |
| All four locations | −0.01283 | +0.01972 |
| Without Hokkaido | −0.01300 | +0.02197 |
| Without Okinawa | −0.00394 | −0.00791 |
| Without HHS Region 1 | −0.01310 | +0.02036 |
| Without HHS Region 5 | −0.01558 | +0.02270 |
| Japan only | −0.02181 | +0.02766 |
| US only | −0.00529 | −0.00233 |

The first five rows divide [fitted weights](../data/pilots/m5-blind/fits/) by [training standard deviations](../scripts/pilot_weather_directions.jl#L34-L55) for the retained locations. The humidity weight changed from +0.109720 to −0.032759 before division by 5.563826 and 4.142069 g/kg respectively. Both divisors are positive, so rescaling cannot explain the reversal. Omitting Okinawa changes the whole fit and cannot isolate a local effect there.

The last two rows use the [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at their published precision. Each estimated its own dispersion. The [M4 comparison](2026-12-19_will_country_linear_common_dispersion_refit.md#matched-2017-scores) also scored those fixed forecasts at the joint fit’s dispersion.

**Why the sign differs from M6.** Without Okinawa, [M6](../notes/results.md#m6-interpretation) reported a positive US-minus-Japan contrast (+0.02651 in signed daily RMS) for a combined temperature–humidity feature. C5 asks how log reproduction potential changes with humidity at fixed temperature under a single shared response. A positive difference between countries can coexist with a negative shared slope.

## Reproduce the table

Run from the repository root with Julia 1.13.5. Standard output gives the table. Standard error gives the humidity weights and scales for the two panels in the profile analysis. The calculation uses unrounded inputs for the first five rows.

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
    @assert run["selected_fit"]["gradient_maximum"] <= run["gradient_tolerance"]
    @assert run["japan_law"] == "nb2_offset" && run["pcr_law"] == "beta_binomial"
    omitted = setdiff(keys(sites), run["locations"])
    label = isempty(omitted) ? "All four locations" : "Without " * sites[only(omitted)]
    w = TOML.parsefile(joinpath(dir, "parameters.toml"))["weights"]
    sd = run["weather_sd"]
    @assert all(>(0), sd)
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

**Checks and limits.** The command reproduced all seven rows byte for byte. All five pinned fits met their recorded gradient tolerances. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. I ran no refits or scoring and used no 2018–2019 outcomes.

**Next action.** The table is ready for independent review. C5 also needs the separate profile region on `main`. Under the [queue](../notes/analysis-plan.md#queue), model and inference methods await [outline #630](https://github.com/will-s-hart/rsv-seasonality/pull/630). Response shape awaits both the outline and C5.

Run: 2026-12-24 17:21

## Publication record

Starting commit `c9e6824f976b62ccb13141805365aff1b84e46ca`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_17_torkel_codex.md`
