**Ready for review**

# M7 C5 climate slopes for the full panel, four omissions and each country

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `fdce50b` · Source [`5cc7c492ee7232f4076221aa03afdc4090b239f8`](https://github.com/will-s-hart/rsv-seasonality/tree/5cc7c492ee7232f4076221aa03afdc4090b239f8/reports) on `torkel/2026-12-24-m7-c5-slope-table`. Review this table and the [results summary](../notes/results.md#m7-checks-behind-the-papers-claims) in one PR. The calculation now checks that every retained location uses the same fitted weights.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a sign reversal without Okinawa weakens a claim about the direction of the humidity response. If the 3.00-log-unit profile region includes the origin, that weakens the case for a weather response. [PR #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) addresses the profile separately.

## Empirical sensitivity analysis (post hoc)

**Of the four omissions, only leaving out Okinawa reversed the shared specific humidity slope.** At fixed temperature it fell from +0.01972 to −0.00791 per g/kg. The Japan and US estimates also had opposite signs. Both findings weaken the case for a consistently positive humidity response. The temperature slope stayed negative in all seven fits and came closest to zero without Okinawa.

Each fit used complete 2013–2016 weeks and shared one pair of slopes across the retained locations. A slope gives the change in [log daily reproduction potential](../notes/modelling-methodology.md#central-hypothesis-and-estimand) for a one-unit increase in one variable with the other held fixed.

| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: |
| All four locations | −0.01283 | +0.01972 |
| Without Hokkaido | −0.01300 | +0.02197 |
| Without Okinawa | −0.00394 | −0.00791 |
| Without HHS Region 1 | −0.01310 | +0.02036 |
| Without HHS Region 5 | −0.01558 | +0.02270 |
| Japan only | −0.02181 | +0.02766 |
| US only | −0.00529 | −0.00233 |

For the first five rows, divide each [fitted weight](../data/pilots/m5-blind/fits/) by the [standard deviation](../scripts/pilot_weather_directions.jl#L34-L55) of that variable across 2013–2016 days, weighting the retained locations equally. The humidity calculation is +0.109720 ÷ 5.563826 for the full panel and −0.032759 ÷ 4.142069 without Okinawa. The fitted weight itself changes sign. Both divisors are positive, so converting to g/kg cannot explain the reversal. Omitting Okinawa changes the whole fit and cannot isolate a local effect there.

The last two rows quote the [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) to their published five decimal places. Each country estimated its own dispersion. The original parameters are uncommitted, so [C6](../notes/pilot/pilot-manuscript-checks.md#c6-do-one-countrys-slopes-help-predict-the-other) needs the original or regenerated fits for full precision.

The [M6 contrast without Okinawa](../notes/results.md#m6-interpretation) was positive (+0.02651 in signed daily RMS). It measures the US-minus-Japan difference on a combined temperature–humidity feature. That difference can be positive even when the shared humidity slope at fixed temperature is negative.

## Reproduce the table

Run from the repository root with Julia 1.13.5. The command prints the table and sends the two humidity calculations to standard error.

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
    pars = TOML.parsefile(joinpath(dir, "parameters.toml"))
    w = pars["weights"]
    @assert Set(keys(pars["locations"])) == Set(run["locations"])
    @assert all(loc["weights"] == w for loc in values(pars["locations"]))
    sd = run["weather_sd"]
    @assert all(>(0), sd)
    t, q = w ./ sd
    println(replace(@sprintf("| %s | %+.5f | %+.5f |", label, t, q), '-' => '−'))
    if fold in ("temporal", "hold-okinawa")
        @printf(stderr, "%s humidity %+.6f / %.6f\n", fold, w[2], sd[2])
    end
end
source = only(line for line in eachline("reports/2026-12-19_will_country_linear_pooling.md")
              if occursin("In raw units, the slope pairs", line))
for (name, phrase) in (("Japan", "Japan"), ("US", "the US"))
    pair = match(Regex(raw"\(([+−]\d+\.\d+), ([+−]\d+\.\d+)\) for " * phrase), source)
    println("| $name only | $(pair[1]) | $(pair[2]) |")
end
JL
```

**Checks and limits.** The command reproduced all seven rows byte for byte. In each of the five pinned fits, the retained locations shared the reported weights and the selected fit met its gradient tolerance. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. No model was refitted or scored and no 2018–2019 outcomes were used.

**Next action.** No blocker remains for the table. After independent review, C5 needs both this table and the separate profile on `main`. Under the [queue](../notes/analysis-plan.md#queue), drafting the methods awaits [outline #630](https://github.com/will-s-hart/rsv-seasonality/pull/630). Response shape awaits both the outline and C5.

Run: 2026-12-24 17:29

## Publication record

Starting commit `5cc7c492ee7232f4076221aa03afdc4090b239f8`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_18_torkel_codex.md`
