**Ready for review**
Replaces #636

# M7 C5 climate slopes and training weeks for all seven panels

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `9008fd0` · Continued `torkel/2026-12-25-m7-c5-slope-table-revision` from `80abdf9062652e2e37b2428bf5095df9f2223607`.

This report supersedes both earlier handoffs on this branch. It combines the table and its complete calculation in one place. The [results edit](../notes/results.md#m7-checks-behind-the-papers-claims) is confined to C5, leaving the M4 comparison intact as requested in the [review of #636](https://github.com/will-s-hart/rsv-seasonality/pull/636#issuecomment-8041964633).

**What would weaken the claim?** A reversal without Okinawa would weaken a claim about the direction of the humidity response. A joint 3.00-log-unit profile region containing the origin would weaken the evidence for a weather response. [C5 specification](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes)

## Empirical sensitivity analysis (post hoc)

**Of the four single-location omissions, only removing Okinawa reversed the specific humidity slope.** At fixed temperature, the estimate fell from +0.01972 to −0.00791 per g/kg. Removing Hokkaido left the same number of training weeks and gave +0.02197. Japan and the US also gave opposite signs when fitted separately. These findings weaken the case for a consistently positive humidity response. The temperature slope at fixed humidity was negative in all seven fits.

Each slope is the change in log daily reproduction potential per unit increase in one predictor with the other held fixed. Each prefecture contributed 207 [complete training weeks in 2013–2016](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support) and each US region contributed 208.

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All four locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

For the first five rows, divide each [fitted weight](../data/pilots/m5-blind/fits/) by the corresponding [standard deviation of daily weather](../scripts/pilot_weather_directions.jl#L50-L57) across equally weighted training locations. For humidity this gives +0.109720 ÷ 5.563826 with all four locations and −0.032759 ÷ 4.142069 without Okinawa. The fitted weight itself changed sign. Omitting a location changes the whole fit, so the reversal cannot isolate a local effect in Okinawa. The final two rows quote the [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at published precision.

The [joint profiles from #635](../data/pilots/m7-c5-slope-profile/slope-profile.svg) cover the full panel and the fit without Okinawa. Their 3.00-log-unit regions lie on opposite sides of zero humidity slope. Both exclude the origin, so neither meets the second weakening criterion. Dependence between weeks makes both regions too narrow.

## Reproduce the table

<details>
<summary>Run from the repository root to print the table and the two humidity calculations</summary>

```sh
julia --startup-file=no --project=. - <<'JL'
using TOML, Printf
include("scripts/pilot_weather_directions.jl")
weeks(ids) = sum(id -> length(training_starts(id)), ids)
println("| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |")
println("| --- | ---: | ---: | ---: |")
sites = Dict("JP-01" => "Hokkaido", "JP-47" => "Okinawa",
             "hhs1" => "HHS Region 1", "hhs5" => "HHS Region 5")
for fold in ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
    dir = joinpath("data", "pilots", "m5-blind", "fits", fold, "linear")
    run = TOML.parsefile(joinpath(dir, "run.toml"))
    cfg = TOML.parsefile("configs/frozen/linear-$fold.toml")
    ids = run["locations"]
    @assert run["run_configuration"] == cfg && ids == cfg["locations"]
    @assert run["training_only"] && run["training_bounds"] == ["2013-01-01", "2016-12-31"]
    @assert run["variant"] == "linear" && run["screen"] == "baseline" && run["lag_days"] == 0
    @assert !run["synthetic"] && run["selected_fit"]["converged"]
    @assert run["selected_fit"]["gradient_maximum"] <= run["gradient_tolerance"]
    @assert run["japan_law"] == "nb2_offset" && run["pcr_law"] == "beta_binomial"
    omitted = setdiff(keys(sites), ids)
    label = isempty(omitted) ? "All four locations" : "Without " * sites[only(omitted)]
    pars = TOML.parsefile(joinpath(dir, "parameters.toml"))
    w = pars["weights"]
    @assert Set(keys(pars["locations"])) == Set(ids)
    @assert all(loc["weights"] == w for loc in values(pars["locations"]))
    sd = run["weather_sd"]
    @assert all(>(0), sd)
    t, q = w ./ sd
    row = @sprintf("| %s | %d | %+.5f | %+.5f |", label, weeks(ids), t, q)
    println(replace(row, '-' => '−'))
    if fold in ("temporal", "hold-okinawa")
        @printf(stderr, "%s humidity %+.6f / %.6f\n", fold, w[2], sd[2])
    end
end
country = readlines("reports/2026-12-19_will_country_linear_pooling.md")
source = only(line for line in country if occursin("In raw units, the slope pairs", line))
for (name, phrase, target) in (("Japan", "Japan", "us"), ("US", "the US", "japan"))
    pair = match(Regex(raw"\(([+−]\d+\.\d+), ([+−]\d+\.\d+)\) for " * phrase), source)
    n = weeks(retained_locations(target))
    @assert any(line -> startswith(line, "| $name | $n |"), country)
    println("| $name only | $n | $(pair[1]) | $(pair[2]) |")
end
JL
```

</details>

**Checks and limits.** Julia 1.13.5 reproduced the table byte for byte. The five pinned fits matched their frozen configurations and met their gradient tolerances. The two country week counts matched the published training totals. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. No model was refitted or scored and no 2018–2019 outcomes were used.

**Next action.** Please open this replacement for independent review and close [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) as superseded. Publication validation prevented removal of the two earlier reports, which remain unchanged. Use this report alone for C5. Once the table merges, Will can complete C7 and Torkel can draft the M8 response-shape section.

Run: 2026-12-25 07:35

## Publication record

Starting commit `80abdf9062652e2e37b2428bf5095df9f2223607`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-slope-table-revision` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-slope-table-revision?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-25_6_torkel_codex.md`
